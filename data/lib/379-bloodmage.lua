-- Blood Mage helpers shared by the Blood Mage / Sanguinarch spells (data/spells/scripts/bloodmage/*). Design: doc/sistemas/50-blood-mage.md
--
-- A physical caster at range that pays with HEALTH (healthpercent in spells.xml: the spell never kills the caster). Core systems:
--   * Bleeding: physical damage over time (BloodMage.bleedTicks seconds), up to 3 stacks (Sanguinarch: 5). Spells mark and then use it.
--   * Blood puddles: items created by Blood Rain, Sanguine Burst and Blood Wave. They last BloodMage.puddleLife ms and are drunk by Blood Feast.
--   * Satiety (0 to 100): grows when puddles are drunk, drops 1 point every 3 s. Its tier gives bonus damage and bonus leech to the spells.
--   * Frenzy: below 40% health, +15% damage and +5% leech.
--
-- BloodMage.power(cid)                       level / 5 + magic level * 1.4
-- BloodMage.values(cid, fmin, fmax [, mult [, skipGlyph]]) min/max damage = power * factor * (1 + bonus)   (bonus = satiety tier + frenzy)
-- BloodMage.target(cid, maxDistance)         current target if valid and close (cancels the spell otherwise)
-- BloodMage.hit(cid, target, fmin, fmax, effect [, mult])   one physical hit, returns the average damage dealt or false
-- BloodMage.leech(cid, damage, percent)      heals `percent` + the leech bonus (satiety, frenzy, Crimson Pact) of `damage`
-- BloodMage.satiety(cid) / addSatiety(cid, amount) / tier(cid) / showSatiety(cid)
-- BloodMage.frenzy(cid)                      true below 40% health
-- BloodMage.bleedStacks(target) / addBleed(cid, target, stacks) / consumeBleed(target)
-- BloodMage.makePuddle(pos, kind) / puddlesAround(pos, radius) / drink(cid, radius)    kind = "rain" (worth more satiety) or "pool". drink also takes the blood of BloodMage.drinkable (2019, 2020, 2021)
-- BloodMage.enemiesAround(cid, pos, radius [, except])   enemies (Glyphs.isEnemy) within `radius` sqm of pos
-- BloodMage.disc(radius)                     combat area id of a filled disc. createCombatArea only works WHILE THE SCRIPT LOADS: call it in the top level of the spell script, never inside onCastSpell or a timer
-- BloodMage.glyph(cid, name)                 active glyph of a Blood Mage spell
-- Skill tree (data/lib/403-bloodmage.lua = engine, 403-trees-bloodmage.lua = trees): BloodMage.cast(cid, name) at the start of each spell (after the target is valid), BloodMage.strike(cid, name, enemies)
-- after the damage. BloodMage.current / BloodMage.field(cid, name) give the fields of the nodes to the helpers below (values, hit, leech, heal, addBleed, frenzy).
-- SubIds of the buffs: 8950 Crimson Pact, 8951 Sanguine Shield, 8952 Blood Feast.
-- Storages: 52230 satiety, 52231 time of the last change of the satiety.

BloodMage = {
	frenzyBelow = 40, -- percent of health
	frenzyDamage = 15, -- percent
	frenzyLeech = 5,
	maxSatiety = 100,
	satietySeconds = 3, -- seconds to lose 1 point
	satietyStorage = 52230,
	satietyTimeStorage = 52231,
	puddleItems = {2016, 2019, 2025, 2028}, -- sprites of pools: each puddle gets a random one (all with the blood fluid, 2)
	puddleFluid = 2,
	drinkable = {2019, 2020, 2021}, -- blood already on the ground (monsters, other spells) that Blood Feast also drinks (only with the blood fluid)
	puddleLife = 20000, -- ms
	puddleLimit = 120, -- puddles alive at once (server wide)
	bleedTicks = 5,
	bleedPercent = 0.12, -- of the power, every second, for each stack
	maxStacks = 3,
	sanguinarchStacks = 5,
	sanguinarchVocation = 22,
	pactSubId = 8950,
	shieldSubId = 8951,
	feastSubId = 8952,
	powerPerMagicLevel = 1.4,
	puddles = {}, -- "x:y:z" -> {pos, kind, token}
	bleeds = {}, -- creature id -> {stacks, expires}
	areas = {}, -- radius -> combat area id
	current = nil, -- {cid, key, name, glyph} of the spell being cast (glyph + nodes of the skill tree), set by BloodMage.select (data/lib/403-bloodmage.lua); nil outside a cast
	pactBonus = {} -- caster -> {leech, expires}: extra leech of Crimson Pact (nodes of the tree)
}

-- satiety tiers, from the highest: minimum satiety, name, bonus damage (%), bonus leech (%), extra radius of Blood Feast
BloodMage.tiers = {
	{min = 75, name = "Ecstasy", damage = 20, leech = 8, radius = 2},
	{min = 50, name = "Saturated", damage = 10, leech = 5, radius = 0},
	{min = 25, name = "Satiated", damage = 5, leech = 0, radius = 0},
	{min = 0, name = "Starving", damage = 0, leech = 0, radius = 0}
}

local function cancel(cid, text)
	doPlayerSendCancel(cid, text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return false
end

BloodMage.cancel = cancel

function BloodMage.glyph(cid, name)
	return (Glyphs.get(cid, "bloodmage/" .. name))
end

-- field of the glyph (with the nodes of the tree) of the spell this caster is casting right now; nil outside a cast
local function field(cid, name)
	local current = BloodMage.current
	if(current and current.cid == cid and current.glyph) then
		return current.glyph[name]
	end

	return nil
end

BloodMage.field = field

-- Power and damage ------------------------------------------------------------------------------------------------------------

function BloodMage.power(cid)
	return getPlayerLevel(cid) / 5 + getPlayerMagLevel(cid) * BloodMage.powerPerMagicLevel
end

function BloodMage.frenzy(cid)
	local maxHealth = getCreatureMaxHealth(cid)
	return maxHealth > 0 and getCreatureHealth(cid) * 100 < maxHealth * (BloodMage.frenzyBelow + (field(cid, "frenzyEdge") or 0))
end

-- percent of extra damage of the spells: tier of the satiety + frenzy
function BloodMage.bonusDamage(cid)
	return BloodMage.tier(cid).damage + (BloodMage.frenzy(cid) and BloodMage.frenzyDamage + (field(cid, "frenzyBoost") or 0) or 0)
end

-- percent of extra leech of the spells: tier + frenzy + Crimson Pact
function BloodMage.bonusLeech(cid)
	local bonus = BloodMage.tier(cid).leech
	if(BloodMage.frenzy(cid)) then
		bonus = bonus + BloodMage.frenzyLeech
	end

	if(hasCreatureBuff(cid, "Crimson Pact")) then
		bonus = bonus + 5
		local extra = BloodMage.pactBonus[cid]
		if(extra and extra.expires > os.time()) then
			bonus = bonus + extra.leech
		end
	end

	return bonus
end

function BloodMage.values(cid, fmin, fmax, multiplier, skipGlyph)
	local power = BloodMage.power(cid) * (1 + BloodMage.bonusDamage(cid) / 100) * (multiplier or 1)
	local current = BloodMage.current
	if(current and current.cid == cid and not skipGlyph) then
		-- skipGlyph: the combat callbacks of Blood Lance and Blood Wave already go through SpellBalance.multiplier, which applies Glyphs.multiplier by itself
		power = power * Glyphs.multiplier(cid, current.key, "damage") -- glyph + nodes: damage, gorge, desperation (data/lib/403-trees-bloodmage.lua)
	end

	power = power * ((SpellBalance and SpellBalance.classDamage(cid)) or 1) -- balance of the class (data/lib/402-spell-balance.lua)
	return math.floor(power * fmin), math.floor(power * fmax)
end

-- current target if it is valid and close enough (cancels the spell otherwise)
function BloodMage.target(cid, maxDistance)
	local target = getCreatureTarget(cid)
	if(target == 0 or target == cid or not isCreature(target) or getCreatureHealth(target) <= 0) then
		cancel(cid, "You need a target.")
		return nil
	end

	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	if(from.z ~= to.z or getDistanceBetween(from, to) > maxDistance) then
		cancel(cid, "Your target is too far away.")
		return nil
	end

	return target
end

-- one physical hit; returns the average damage dealt (for the leech) or false
function BloodMage.hit(cid, target, fmin, fmax, effect, multiplier)
	if(not isCreature(cid) or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return false
	end

	-- nodes: rending (+% per stack of Bleeding the target has) and scent (more damage against a target that is low on health)
	local rending, scent = field(cid, "rending"), field(cid, "scent")
	if(rending) then
		multiplier = (multiplier or 1) * (1 + rending.percent / 100 * math.min(BloodMage.bleedStacks(target), rending.max or 5))
	end

	if(scent and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * scent.below) then
		multiplier = (multiplier or 1) * scent.damage
	end

	local min, max = BloodMage.values(cid, fmin, fmax, multiplier)
	doTargetCombatHealth(cid, target, COMBAT_PHYSICALDAMAGE, -min, -max, effect or CONST_ME_DRAWBLOOD)
	return (min + max) / 2
end

function BloodMage.leech(cid, damage, percent)
	if(not isCreature(cid) or damage <= 0) then
		return 0
	end

	local amount = math.floor(damage * ((percent or 0) + BloodMage.bonusLeech(cid)) / 100 * BloodMage.healing(cid))
	if(amount > 0) then
		doCreatureAddHealth(cid, amount)
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_RED)
	end

	return amount
end

-- multiplier of the healing of the spell being cast (glyph + nodes: healing)
function BloodMage.healing(cid)
	local current = BloodMage.current
	if(current and current.cid == cid) then
		return Glyphs.multiplier(cid, current.key, "healing")
	end

	return 1
end

function BloodMage.heal(cid, percentOfMaxHealth)
	local amount = math.max(1, math.floor(getCreatureMaxHealth(cid) * percentOfMaxHealth / 100 * BloodMage.healing(cid)))
	doCreatureAddHealth(cid, amount)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_RED)
	return amount
end

-- Satiety ---------------------------------------------------------------------------------------------------------------------

function BloodMage.satiety(cid)
	local stored = tonumber(getPlayerStorageValue(cid, BloodMage.satietyStorage)) or 0
	if(stored <= 0) then
		return 0
	end

	local since = tonumber(getPlayerStorageValue(cid, BloodMage.satietyTimeStorage)) or 0
	local lost = math.floor(math.max(0, os.time() - since) / BloodMage.satietySeconds)
	return math.max(0, stored - lost)
end

function BloodMage.tier(cid)
	local satiety = BloodMage.satiety(cid)
	for _, tier in ipairs(BloodMage.tiers) do
		if(satiety >= tier.min) then
			return tier
		end
	end

	return BloodMage.tiers[#BloodMage.tiers]
end

function BloodMage.addSatiety(cid, amount)
	local value = math.max(0, math.min(BloodMage.maxSatiety, BloodMage.satiety(cid) + math.floor(amount)))
	doCreatureSetStorage(cid, BloodMage.satietyStorage, value)
	doCreatureSetStorage(cid, BloodMage.satietyTimeStorage, os.time())
	return value
end

-- message and buff (!buffs) with the satiety; the buff lasts as long as the satiety takes to drain
function BloodMage.showSatiety(cid)
	local satiety, tier = BloodMage.satiety(cid), BloodMage.tier(cid)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Satiety: " .. satiety .. "/" .. BloodMage.maxSatiety .. " (" .. tier.name .. ").")
	if(satiety <= 0) then
		return
	end

	addCreatureBuff(cid, {
		name = "Satiety: " .. tier.name, category = "Satiety", duration = satiety * BloodMage.satietySeconds * 1000,
		description = "Satiety " .. satiety .. "/" .. BloodMage.maxSatiety .. ": +" .. tier.damage .. "% spell damage, +" .. tier.leech .. "% spell leech. It drops 1 point every " .. BloodMage.satietySeconds .. " seconds."
	})
end

-- Bleeding --------------------------------------------------------------------------------------------------------------------

local function maxStacks(cid)
	return (getPlayerVocation(cid) == BloodMage.sanguinarchVocation and BloodMage.sanguinarchStacks or BloodMage.maxStacks) + (field(cid, "bleedMax") or 0)
end

function BloodMage.bleedStacks(target)
	local entry = BloodMage.bleeds[target]
	if(not entry or entry.expires <= os.time() or not isCreature(target)) then
		BloodMage.bleeds[target] = nil
		return 0
	end

	return entry.stacks
end

-- adds `stacks` (bleeding with the damage of all the stacks, renewed for bleedTicks seconds). Returns the stacks now
function BloodMage.addBleed(cid, target, stacks)
	if(not isCreature(cid) or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return 0
	end

	local now = math.min(maxStacks(cid), BloodMage.bleedStacks(target) + (stacks or 1))
	local ticks = BloodMage.bleedTicks + (field(cid, "bleedLong") or 0)
	local perTick = math.max(1, math.floor(BloodMage.power(cid) * BloodMage.bleedPercent * now * (1 + (field(cid, "bleedPower") or 0) / 100)))
	if(getCreatureCondition(target, CONDITION_PHYSICAL)) then
		doRemoveCondition(target, CONDITION_PHYSICAL)
	end

	doTargetBleed(cid, target, perTick, ticks, 1000)
	BloodMage.bleeds[target] = {stacks = now, expires = os.time() + ticks}
	return now
end

-- removes the bleeding of the target and returns how many stacks it had
function BloodMage.consumeBleed(target)
	local stacks = BloodMage.bleedStacks(target)
	if(stacks > 0) then
		if(getCreatureCondition(target, CONDITION_PHYSICAL)) then
			doRemoveCondition(target, CONDITION_PHYSICAL)
		end

		BloodMage.bleeds[target] = nil
	end

	return stacks
end

-- Targets and areas -----------------------------------------------------------------------------------------------------------

function BloodMage.enemiesAround(cid, pos, radius, except)
	local list = {}
	for _, tid in ipairs(getSpectators(pos, radius, radius, false) or {}) do
		if(tid ~= except and Glyphs.isEnemy(cid, tid)) then
			table.insert(list, tid)
		end
	end

	return list
end

-- filled disc of `radius` sqm; the center is the position the area is cast on
function BloodMage.disc(radius)
	local area = BloodMage.areas[radius]
	if(area) then
		return area
	end

	local matrix = {}
	for y = -radius, radius do
		local row = {}
		for x = -radius, radius do
			if(x == 0 and y == 0) then
				table.insert(row, 3)
			elseif(x * x + y * y <= (radius + 0.5) * (radius + 0.5)) then
				table.insert(row, 1)
			else
				table.insert(row, 0)
			end
		end

		table.insert(matrix, row)
	end

	area = createCombatArea(matrix)
	BloodMage.areas[radius] = area
	return area
end

-- Puddles ---------------------------------------------------------------------------------------------------------------------

local function key(pos)
	return pos.x .. ":" .. pos.y .. ":" .. pos.z
end

function BloodMage.removePuddle(puddleKey)
	local entry = BloodMage.puddles[puddleKey]
	if(not entry) then
		return
	end

	BloodMage.puddles[puddleKey] = nil
	local item = getTileItemById(entry.pos, entry.itemId)
	if(item and item.uid and item.uid > 0) then
		doRemoveItem(item.uid)
	end
end

local function expire(puddleKey, token)
	local entry = BloodMage.puddles[puddleKey]
	if(entry and entry.token == token) then
		BloodMage.removePuddle(puddleKey)
	end
end

local puddleCount, tokens = 0, 0

-- puddle on the tile (protection zones and missing tiles excluded). A tile that already has one only renews its life
function BloodMage.makePuddle(pos, kind, items)
	local info = getTileInfo(pos)
	if(type(info) ~= "table" or info.protection) then
		return false
	end

	local tile = {x = pos.x, y = pos.y, z = pos.z}
	local puddleKey = key(tile)
	tokens = tokens + 1
	local entry = BloodMage.puddles[puddleKey]
	if(entry) then
		entry.token = tokens
		if(kind == "rain") then
			entry.kind = "rain"
		end
	else
		puddleCount = 0
		for _ in pairs(BloodMage.puddles) do
			puddleCount = puddleCount + 1
		end

		if(puddleCount >= BloodMage.puddleLimit) then
			return false
		end

		items = items or BloodMage.puddleItems
		local itemId = items[math.random(#items)]
		doCreateItem(itemId, BloodMage.puddleFluid, tile)
		BloodMage.puddles[puddleKey] = {pos = tile, kind = kind or "pool", token = tokens, itemId = itemId}
	end

	addEvent(expire, BloodMage.puddleLife, puddleKey, tokens)
	return true
end

-- up to `count` puddles on random tiles of the list of positions
function BloodMage.makePuddles(positions, count, kind)
	local made = 0
	local pool = {}
	for _, pos in ipairs(positions) do
		table.insert(pool, pos)
	end

	while(made < count and #pool > 0) do
		local pos = table.remove(pool, math.random(#pool))
		if(BloodMage.makePuddle(pos, kind)) then
			made = made + 1
		end
	end

	return made
end

-- puddles within `radius` sqm (square) of the position: list of {key, entry}
function BloodMage.puddlesAround(pos, radius)
	local list = {}
	for puddleKey, entry in pairs(BloodMage.puddles) do
		local p = entry.pos
		if(p.z == pos.z and math.abs(p.x - pos.x) <= radius and math.abs(p.y - pos.y) <= radius) then
			table.insert(list, {key = puddleKey, entry = entry})
		end
	end

	return list
end

-- drinks every puddle within `radius` (a square around the caster): the puddles of the Blood Mage spells (rain ones are worth 3 points of satiety, the others 1)
-- and any blood on the ground with one of the ids of BloodMage.drinkable (1 point each). Returns the number of puddles and the satiety they are worth
function BloodMage.drink(cid, radius)
	local from = getCreaturePosition(cid)
	local count, worth, shots = 0, 0, 0
	local function absorbed(pos)
		if(shots < 14) then
			shots = shots + 1
			doSendDistanceShoot(pos, from, CONST_ANI_EXPLOSION)
		end

		doSendMagicEffect(pos, CONST_ME_DRAWBLOOD)
	end

	for _, item in ipairs(BloodMage.puddlesAround(from, radius)) do
		count = count + 1
		worth = worth + (item.entry.kind == "rain" and 3 or 1)
		absorbed(item.entry.pos)
		BloodMage.removePuddle(item.key)
	end

	for dx = -radius, radius do
		for dy = -radius, radius do
			local pos = {x = from.x + dx, y = from.y + dy, z = from.z}
			if(type(getTileInfo(pos)) == "table") then
				for _, id in ipairs(BloodMage.drinkable) do
					local item = getTileItemById(pos, id)
					if(item and item.uid and item.uid > 0 and item.type == BloodMage.puddleFluid) then
						doRemoveItem(item.uid)
						count = count + 1
						worth = worth + 1
						absorbed(pos)
					end
				end
			end
		end
	end

	return count, worth
end

-- Buffs -----------------------------------------------------------------------------------------------------------------------

-- buff (!buffs) made of a CONDITION_ATTRIBUTES: config = {name, description, duration, subId, params, effect}
function BloodMage.statBuff(cid, config)
	return Glyphs.statBuff(cid, config)
end

-- speed of the Haste spell scaled by `factor` (0.3 = +30%) for `ms`; a haste that is already running is never replaced
function BloodMage.haste(cid, factor, ms)
	if(not isCreature(cid) or getCreatureCondition(cid, CONDITION_HASTE)) then
		return false
	end

	local condition = createConditionObject(CONDITION_HASTE)
	setConditionParam(condition, CONDITION_PARAM_TICKS, ms)
	setConditionFormula(condition, factor, -24, factor, -24)
	return doAddCondition(cid, condition)
end

-- slows the creature (percent 0.3 = 30% slower) for `ms`; used on the caster too (the source keeps only the strongest paralyze)
function BloodMage.slow(target, percent, ms)
	local condition = createConditionObject(CONDITION_PARALYZE)
	setConditionParam(condition, CONDITION_PARAM_TICKS, ms)
	setConditionFormula(condition, -percent, 0, -percent, 0)
	return doAddCondition(target, condition)
end

-- VFX profiles ----------------------------------------------------------------------------------------------------------------

function BloodMage.fx(name, target, options)
	return (pcall(VFX.play, name, target, options))
end

-- explosion of blood: drops going out and a ring on the ground
VFX.register("bloodmage_burst", function(target, o)
	VFX.Explosion(target, CONST_ANI_EXPLOSION, {radius = o.wide and 2 or 1, points = 8})
	return VFX.Ring(target, CONST_ME_DRAWBLOOD, {radius = o.wide and 2 or 1, times = 1, delay = 150})
end)

-- the mist/feast: a spiral of blood going into the caster
VFX.register("bloodmage_feast", function(target, o)
	VFX.Implosion(target, CONST_ANI_EXPLOSION, {radius = o.radius or 3, points = 10, flightTime = 300, effect = CONST_ME_DRAWBLOOD})
	return VFX.Ring(target, CONST_ME_MAGIC_RED, {radius = 1, times = 1, delay = 300})
end)
