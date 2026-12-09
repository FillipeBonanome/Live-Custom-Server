-- Dragon Knight helpers shared by the Dragon Knight / Dragon Sovereign spells (data/spells/scripts/dragonknight/*).
-- Design: doc/sistemas/51-dragon-knight.md
--
-- A sword and shield bruiser. Without a bond every spell is PHYSICAL (no status, no bonus). From level 20 he binds himself to an elemental
-- dragon (fire = Dragon Lord, ice = Frost Dragon, poison = Ghastly Dragon, death = Undead Dragon) and every spell changes its element,
-- its status and its shape. All his heals are heals OVER TIME. Hitting builds FURY (0 to 100); with 100 fury (level 50) he turns into
-- the dragon of the bond (Dragon Form).
--
-- DragonKnight.bond(cid)                     key of the active bond ("fire", "ice", "poison", "death"), "physical" without one
-- DragonKnight.setBond(cid, key) / toggle    changes the bond (saved in a storage) and renews the bond buff; lancing the same bond again removes it
-- DragonKnight.refresh(cid)                  keeps the bond buff in place (globalevent dragonknight.lua, once a second)
-- DragonKnight.power(cid)                    sword skill + attack of the sword in the hands
-- DragonKnight.shield(cid)                   defense of the shield in the hands (0 without one)
-- DragonKnight.values(cid, fmin, fmax [, p]) min/max damage = level/5 + power * factor
-- DragonKnight.hit(cid, target, fmin, fmax, options)   one hit with status and fury, returns the damage or false
-- DragonKnight.areaHit(cid, enemies, fmin, fmax, options)   hit(...) on every creature of the list
-- DragonKnight.zone{...}                     repeating damage on tiles (clouds, craters)
-- DragonKnight.arc / cone / disc(...)        tiles in front of the caster (3 sqm arc, cone) or around a position
-- DragonKnight.heal(cid, name, total, ticks, interval, onTick)   heal over time (the same name renews; at most 2 different at once)
-- DragonKnight.fury(cid) / addFury(cid, n) / spendFury(cid, n)
-- DragonKnight.inForm(cid) / transform(cid) / endForm(cid)
-- DragonKnight.glyph(cid, name)              active glyph of a Dragon Knight spell (spells have glyphs once they are registered in 403-glyphs.lua)
-- Skill tree (data/lib/403-dragonknight.lua = engine, 403-trees-dragonknight.lua = trees): DragonKnight.cast(cid, name) at the start of each spell (after the target is valid),
-- DragonKnight.strike(cid, name, enemies) after the damage. DragonKnight.current / DragonKnight.field(cid, name) give the fields of the nodes to values, hit, applyStatus, the
-- statuses (burn, poison, decay), heal and zone.
-- SubIds of the buffs: 9100 Draconic Bond, 9101 Dragon Form, 9102 Draconic Exhaustion, 9103 Dragon Scales, 9104 Dragonrage, 9105 Dragon Hide.
-- Storage: 54310 bond.

DragonKnight = {
	storageBond = 54310,
	bondLevel = 20,
	formLevel = 50,
	maxFury = 100,
	furyDecay = 5, -- per second out of combat
	furyDrain = 5, -- per second in form (100 fury = 20 s)
	combatSeconds = 6, -- seconds without hitting before the fury starts to decay
	formExhaustion = 10, -- seconds
	maxChill = 3,
	maxPoison = 5,
	healBonusForm = 1.5,
	data = {}, -- per player: fury, last (os.mtime of the last combat), form, exhaustUntil, hots
	state = {}, -- per target: burn, poison, decay, owner
	hotLimit = 2,
	current = nil -- {cid, key, name, glyph} of the spell being cast (glyph + nodes of the skill tree), set by DragonKnight.select (data/lib/403-dragonknight.lua); nil outside a cast
}

local BOND_PARAMS = 25 -- % of the damage of basic attacks as the element of the bond

DragonKnight.order = {"fire", "ice", "poison", "death"}

DragonKnight.bonds = {
	fire = {
		name = "Dragon Lord", index = 1, combat = COMBAT_FIREDAMAGE, effect = CONST_ME_HITBYFIRE, area = CONST_ME_FIREAREA, big = CONST_ME_FIREATTACK,
		ani = CONST_ANI_FIRE, outfit = 39, onhit = CONDITION_PARAM_ONHIT_FIRE, absorb = CONDITION_PARAM_ABSORB_FIRE, amp = CONDITION_PARAM_ELEMENTAL_AMP_FIRE,
		weak = CONDITION_PARAM_ABSORB_ICE, words = "utito draco ignis"
	},
	ice = {
		name = "Frost Dragon", index = 2, combat = COMBAT_ICEDAMAGE, effect = CONST_ME_ICEATTACK, area = CONST_ME_ICEAREA, big = CONST_ME_ICETORNADO,
		ani = CONST_ANI_ICE, outfit = 248, onhit = CONDITION_PARAM_ONHIT_ICE, absorb = CONDITION_PARAM_ABSORB_ICE, amp = CONDITION_PARAM_ELEMENTAL_AMP_ICE,
		weak = CONDITION_PARAM_ABSORB_FIRE, words = "utito draco glacies"
	},
	poison = {
		name = "Ghastly Dragon", index = 3, combat = COMBAT_EARTHDAMAGE, effect = CONST_ME_HITBYPOISON, area = CONST_ME_POISONAREA, big = CONST_ME_GREEN_RINGS,
		ani = CONST_ANI_POISON, outfit = 351, onhit = CONDITION_PARAM_ONHIT_EARTH, absorb = CONDITION_PARAM_ABSORB_EARTH, amp = CONDITION_PARAM_ELEMENTAL_AMP_EARTH,
		weak = CONDITION_PARAM_ABSORB_FIRE, words = "utito draco toxi"
	},
	death = {
		name = "Undead Dragon", index = 4, combat = COMBAT_DEATHDAMAGE, effect = CONST_ME_MORTAREA, area = CONST_ME_MORTAREA, big = CONST_ME_SMALLCLOUDS,
		ani = CONST_ANI_DEATH, outfit = 231, onhit = CONDITION_PARAM_ONHIT_DEATH, absorb = CONDITION_PARAM_ABSORB_DEATH, amp = CONDITION_PARAM_ELEMENTAL_AMP_DEATH,
		weak = CONDITION_PARAM_ABSORB_HOLY, words = "utito draco mortis"
	},
	physical = {
		name = "Physical", index = 0, combat = COMBAT_PHYSICALDAMAGE, effect = CONST_ME_HITAREA, area = CONST_ME_BLOCKHIT, big = CONST_ME_HITAREA,
		ani = CONST_ANI_WHIRLWINDSWORD, outfit = 0
	}
}

local function now()
	return os.mtime() / 1000
end

-- field of the glyph (with the nodes of the tree) of the spell this caster is casting right now; nil outside a cast
local function field(cid, name)
	local current = DragonKnight.current
	if(current and current.cid == cid and current.glyph) then
		return current.glyph[name]
	end

	return nil
end

DragonKnight.field = field

local function player(cid)
	local d = DragonKnight.data[cid]
	if(not d) then
		d = {fury = 0, last = 0, form = false, exhaustUntil = 0, hots = {}, gain = 0}
		DragonKnight.data[cid] = d
	end

	return d
end

function DragonKnight.cancel(cid, text)
	doPlayerSendCancel(cid, text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return false
end

function DragonKnight.bond(cid)
	local index = getPlayerStorageValue(cid, DragonKnight.storageBond)
	return DragonKnight.order[index] or "physical"
end

function DragonKnight.def(cid, bond)
	return DragonKnight.bonds[bond or DragonKnight.bond(cid)] or DragonKnight.bonds.physical
end

function DragonKnight.glyph(cid, name)
	return Glyphs and Glyphs.get and (Glyphs.get(cid, "dragonknight/" .. name)) or nil
end

-- Buffs ------------------------------------------------------------------------------------------------------------------------

local function statBuff(cid, config)
	return Glyphs.statBuff(cid, config)
end

-- the bond buff is permanent (duration 0) and renewed by DragonKnight.refresh
function DragonKnight.bondBuff(cid)
	local bond = DragonKnight.bond(cid)
	local def = DragonKnight.bonds[bond]
	if(bond == "physical") then
		removeCreatureBuff(cid, "Draconic Bond")
		return
	end

	local params = {[def.onhit] = BOND_PARAMS, [def.absorb] = 10}
	addCreatureBuff(cid, {
		name = "Draconic Bond: " .. def.name, category = "Draconic Bond", duration = 0,
		description = "+" .. BOND_PARAMS .. "% of the damage of basic attacks as " .. bond .. ", +10% resistance. Spells use " .. bond .. ".",
		onActivate = function(id)
			local condition = createConditionObject(CONDITION_ATTRIBUTES, -1, true, 9100)
			for param, value in pairs(params) do
				setConditionParam(condition, param, value)
			end

			doAddCondition(id, condition)
		end,
		onRemove = function(id)
			if(isCreature(id)) then
				doRemoveCondition(id, CONDITION_ATTRIBUTES, 9100)
			end
		end
	})
end

function DragonKnight.setBond(cid, bond)
	local def = DragonKnight.bonds[bond]
	if(not def) then
		return false
	end

	if(DragonKnight.inForm(cid)) then
		return false, "You cannot change the bond while you are a dragon."
	end

	doCreatureSetStorage(cid, DragonKnight.storageBond, def.index)
	DragonKnight.bondBuff(cid)
	return true
end

-- the same bond twice goes back to physical. Returns the new bond.
function DragonKnight.toggle(cid, bond)
	local new = DragonKnight.bond(cid) == bond and "physical" or bond
	local ok, reason = DragonKnight.setBond(cid, new)
	if(not ok) then
		return nil, reason
	end

	return new
end

function DragonKnight.refresh(cid)
	local bond = DragonKnight.bond(cid)
	if(bond == "physical") then
		if(hasCreatureBuff(cid, "Draconic Bond")) then
			removeCreatureBuff(cid, "Draconic Bond")
		end

		return
	end

	-- the buff list is saved with the player but the condition is not: check both
	if(not hasCreatureBuff(cid, "Draconic Bond") or not getCreatureCondition(cid, CONDITION_ATTRIBUTES, 9100)) then
		DragonKnight.bondBuff(cid)
	end
end

-- Equipment and power ---------------------------------------------------------------------------------------------------------

local function handItem(cid, weaponType)
	for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
		local item = getPlayerSlotItem(cid, slot)
		if(item and item.uid ~= 0 and item.itemid ~= 0) then
			local info = getItemInfo(item.itemid)
			if(info and info.weaponType == weaponType) then
				return info
			end
		end
	end

	return nil
end

function DragonKnight.power(cid)
	local sword = handItem(cid, WEAPON_SWORD)
	local attack = sword and ((sword.attack or 0) + (sword.extraAttack or 0)) or 0
	return getPlayerSkillLevel(cid, SKILL_SWORD) + attack
end

function DragonKnight.shield(cid)
	local shield = handItem(cid, WEAPON_SHIELD)
	return shield and ((shield.defense or 0) + (shield.extraDefense or 0)) or 0
end

function DragonKnight.hasShield(cid)
	return handItem(cid, WEAPON_SHIELD) ~= nil
end

function DragonKnight.values(cid, fmin, fmax, power)
	power = power or DragonKnight.power(cid)
	local base = getPlayerLevel(cid) / 5
	local mult = (SpellBalance and SpellBalance.classDamage(cid)) or 1 -- balance of the class (data/lib/402-spell-balance.lua)
	local current = DragonKnight.current
	if(current and current.cid == cid) then
		mult = mult * Glyphs.multiplier(cid, current.key, "damage") -- glyph + nodes: damage, furor, dominion, formMight (data/lib/403-trees-dragonknight.lua)
	end
	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

-- Fury --------------------------------------------------------------------------------------------------------------------------

function DragonKnight.fury(cid)
	return player(cid).fury
end

function DragonKnight.addFury(cid, amount)
	local d = player(cid)
	d.last = now()
	if(d.form or d.exhaustUntil > now()) then
		return d.fury
	end

	local factor = 1
	if(hasCreatureBuff(cid, "Dragonrage")) then
		local glyph = DragonKnight.glyph(cid, "dragonrage")
		factor = (glyph and glyph.burning and glyph.burning.fury) or 1.5
	end

	d.fury = math.max(0, math.min(DragonKnight.maxFury, d.fury + amount * factor))
	return d.fury
end

function DragonKnight.spendFury(cid, amount)
	local d = player(cid)
	if(d.fury < amount) then
		return false
	end

	d.fury = d.fury - amount
	return true
end

function DragonKnight.showFury(cid)
	local d = player(cid)
	local shown = math.floor(d.fury)
	if(d.shown == shown) then
		return
	end

	d.shown = shown
	if(shown <= 0) then
		removeCreatureBuff(cid, "Draconic Fury")
		return
	end

	addCreatureBuff(cid, {
		name = "Draconic Fury", category = "Draconic Fury", duration = 0,
		description = "Fury: " .. shown .. "/" .. DragonKnight.maxFury .. ". At 100 (level 50) Dragon Form is ready.",
		onActivate = function() end, onRemove = function() end
	})
end

-- Dragon Form --------------------------------------------------------------------------------------------------------------------

function DragonKnight.inForm(cid)
	local d = DragonKnight.data[cid]
	return d ~= nil and d.form == true
end

function DragonKnight.formBonus(cid)
	return DragonKnight.inForm(cid) and 1.25 or 1
end

function DragonKnight.transform(cid)
	local bond = DragonKnight.bond(cid)
	local def = DragonKnight.bonds[bond]
	local d = player(cid)
	if(bond == "physical") then
		return DragonKnight.cancel(cid, "You need a draconic bond.")
	elseif(d.form) then
		return DragonKnight.cancel(cid, "You are already a dragon.")
	elseif(d.exhaustUntil > now()) then
		return DragonKnight.cancel(cid, "You are exhausted after the last transformation.")
	elseif(d.fury < DragonKnight.maxFury and getPlayerAccess(cid) < 4) then -- staff (access 4+, the god char) can test the form without fury
		return DragonKnight.cancel(cid, "You need 100 fury.")
	end

	d.form = true
	d.formStart = now()
	d.fury = DragonKnight.maxFury
	doSetCreatureOutfit(cid, {lookType = def.outfit, lookHead = 0, lookBody = 0, lookLegs = 0, lookFeet = 0, lookAddons = 0}, 60000)
	statBuff(cid, {
		name = "Dragon Form", duration = 60000, subId = 9101, effect = CONST_ME_FIREAREA,
		description = "You are a " .. def.name .. ": +25% " .. bond .. " damage, +60% resistance to " .. bond .. ", more damage from the opposite element, stronger spells and heals. It lasts while the fury lasts.",
		params = {[def.onhit] = 25 + BOND_PARAMS, [def.absorb] = 60, [def.weak] = -20, [def.amp] = 25}
	})
	doSendMagicEffect(getCreaturePosition(cid), def.big)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_DRAGONHEAD)
	return true
end

function DragonKnight.endForm(cid, silent)
	local d = DragonKnight.data[cid]
	if(not d or not d.form) then
		return false
	end

	d.form = false
	d.fury = 0
	d.exhaustUntil = now() + DragonKnight.formExhaustion
	if(isCreature(cid)) then
		removeCreatureBuff(cid, "Dragon Form")
		doRemoveCondition(cid, CONDITION_OUTFIT)
		if(getCreatureHealth(cid) > 0) then
			local condition = createConditionObject(CONDITION_PARALYZE)
			setConditionParam(condition, CONDITION_PARAM_TICKS, DragonKnight.formExhaustion * 1000)
			setConditionFormula(condition, -0.15, 0, -0.15, 0)
			doAddCondition(cid, condition)
			if(not silent) then
				doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "You turn back into a human and the exhaustion falls on you.")
			end
		end
	end

	return true
end

-- Targets -----------------------------------------------------------------------------------------------------------------------

function DragonKnight.target(cid, maxDistance)
	return Archer.target(cid, maxDistance)
end

function DragonKnight.valid(cid, tid)
	return Archer.valid(cid, tid)
end

local function inProtectionZone(pos)
	local info = getTileInfo(pos)
	return type(info) == "table" and info.protection == true
end

-- valid enemies within `radius` (a square) of pos, in sight of pos
function DragonKnight.enemies(cid, pos, radius, extra)
	return Archer.enemies(cid, pos, radius, extra)
end

function DragonKnight.enemiesOn(cid, tiles, center, radius)
	return Archer.enemiesOn(cid, tiles, center, radius or 6)
end

local function tileOk(from, pos)
	return type(getTileInfo(pos)) == "table" and isSightClear(from, pos, true)
end

-- 3 tiles in front of the caster (a half circle of radius 1)
function DragonKnight.arc(cid, radius)
	radius = radius or 1
	local from = getCreaturePosition(cid)
	local v = Archer.vector(getCreatureLookDirection(cid))
	local tiles = {}
	for dx = -radius, radius do
		for dy = -radius, radius do
			if(dx * v[1] + dy * v[2] > 0) then
				local pos = {x = from.x + dx, y = from.y + dy, z = from.z}
				if(tileOk(from, pos)) then
					table.insert(tiles, pos)
				end
			end
		end
	end

	return tiles
end

-- cone in front of the caster (`length` tiles long, one tile wider on each side every 2 tiles)
function DragonKnight.cone(cid, length)
	local from = getCreaturePosition(cid)
	local v = Archer.vector(getCreatureLookDirection(cid))
	local tiles = {}
	local diagonal = v[1] ~= 0 and v[2] ~= 0
	for dx = -length, length do
		for dy = -length, length do
			local forward, side
			if(diagonal) then
				forward = dx * v[1] + dy * v[2]
				side = math.abs(dx * v[2] - dy * v[1])
				forward = forward / 2
				side = side / 2
			else
				forward = dx * v[1] + dy * v[2]
				side = math.abs(dx * v[2] - dy * v[1])
			end

			if(forward >= 1 and forward <= length and side <= math.floor(forward / 2) + (diagonal and 0 or 0)) then
				local pos = {x = from.x + dx, y = from.y + dy, z = from.z}
				if(tileOk(from, pos)) then
					table.insert(tiles, pos)
				end
			end
		end
	end

	return tiles
end

-- every tile within `radius` of pos (a square)
function DragonKnight.disc(pos, radius, from)
	local tiles = {}
	for dx = -radius, radius do
		for dy = -radius, radius do
			local p = {x = pos.x + dx, y = pos.y + dy, z = pos.z}
			if(type(getTileInfo(p)) == "table" and (not from or isSightClear(from, p, true) or (dx == 0 and dy == 0))) then
				table.insert(tiles, p)
			end
		end
	end

	return tiles
end

function DragonKnight.effectOn(tiles, effect)
	for _, pos in ipairs(tiles) do
		doSendMagicEffect(pos, effect)
	end
end

-- Statuses ----------------------------------------------------------------------------------------------------------------------
-- Damage over time with one Lua timer per status and target; the owner and the strength are read every tick.
-- Chill and freeze are the ones of the Archer (Archer.chill, Archer.freeze): the freeze immunity is shared.

local function state(target)
	local s = DragonKnight.state[target]
	if(not s) then
		DragonKnight.stateCount = (DragonKnight.stateCount or 0) + 1
		if(DragonKnight.stateCount % 200 == 0) then
			for id in pairs(DragonKnight.state) do
				if(not isCreature(id)) then
					DragonKnight.state[id] = nil
				end
			end
		end

		s = {poison = 0}
		DragonKnight.state[target] = s
	end

	return s
end

DragonKnight.stateOf = state

local function tickDamage(owner, target, bond, amount)
	if(not isCreature(owner) or not isCreature(target) or getCreatureHealth(target) <= 0 or inProtectionZone(getCreaturePosition(target))) then
		return false
	end

	local def = DragonKnight.bonds[bond]
	doTargetCombatHealth(owner, target, def.combat, -amount, -amount, def.effect)
	return true
end

local function loop(target, field, bond, amountOf)
	local s = DragonKnight.state[target]
	if(not s or not isCreature(target) or getCreatureHealth(target) <= 0 or now() >= s[field .. "End"]) then
		if(s) then
			s[field .. "Active"] = false
			if(field == "poison") then
				s.poison = 0
			end
		end

		return
	end

	if(not tickDamage(s.owner, target, bond, amountOf(s))) then
		s[field .. "Active"] = false
		return
	end

	addEvent(loop, 1000, target, field, bond, amountOf)
end

local function startLoop(target, field, bond, amountOf)
	local s = state(target)
	if(not s[field .. "Active"]) then
		s[field .. "Active"] = true
		addEvent(loop, 1000, target, field, bond, amountOf)
	end
end

local function dotBase(cid, divider, factor)
	return math.max(1, math.floor((getPlayerLevel(cid) / divider + DragonKnight.power(cid) * factor) * (1 + (field(cid, "dotPower") or 0) / 100))) -- dotPower: node
end

-- Burn: fire damage once a second for 4s, renewed by every fire hit.
function DragonKnight.burn(cid, target)
	local s = state(target)
	s.owner = cid
	s.burnEnd = now() + 4 + (field(cid, "dotLong") or 0)
	s.burnTick = dotBase(cid, 25, 0.10)
	startLoop(target, "burn", "fire", function(st) return st.burnTick end)
end

-- Venom: stacks up to 5, 6s, every stack adds damage; the stacks go when the time runs out.
function DragonKnight.poison(cid, target, stacks)
	local s = state(target)
	s.owner = cid
	s.poison = math.min(DragonKnight.maxPoison + (field(cid, "poisonMax") or 0), s.poison + (stacks or 1))
	s.poisonEnd = now() + 6 + (field(cid, "dotLong") or 0)
	s.poisonTick = dotBase(cid, 30, 0.05)
	startLoop(target, "poison", "poison", function(st) return st.poisonTick * math.max(1, st.poison) end)
end

-- Decay (death): death damage once a second for 4s; a decaying target takes +10% damage from the Dragon Knight and gives 10% more leech.
function DragonKnight.decay(cid, target)
	local s = state(target)
	s.owner = cid
	s.decayEnd = now() + 4 + (field(cid, "dotLong") or 0)
	s.decayTick = dotBase(cid, 30, 0.08)
	startLoop(target, "decay", "death", function(st) return st.decayTick end)
end

function DragonKnight.isDecaying(target)
	local s = DragonKnight.state[target]
	return s ~= nil and s.decayEnd ~= nil and s.decayEnd > now()
end

-- the target takes `percent`% more damage of every element for `ms` (the source cannot lower the damage of a monster)
function DragonKnight.weaken(target, percent, ms)
	Archer.weaken(target, percent, ms)
end

-- number of different statuses on the target (for Wyrmfang Finisher)
function DragonKnight.statusCount(target)
	local s = DragonKnight.state[target]
	local count, t = 0, now()
	if(s) then
		if(s.burnEnd and s.burnEnd > t) then count = count + 1 end
		if(s.poison > 0) then count = count + 1 end
		if(s.decayEnd and s.decayEnd > t) then count = count + 1 end
	end

	local a = Archer.state[target]
	if(a and ((a.chill or 0) > 0 or (a.chillEnd and a.chillEnd > t))) then
		count = count + 1
	end

	return count
end

function DragonKnight.applyStatus(cid, target, bond, intensity)
	intensity = intensity == nil and 1 or intensity
	if(intensity <= 0 or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return
	end

	if(DragonKnight.inForm(cid)) then
		intensity = intensity + 1
	end

	if(bond == "fire") then
		DragonKnight.burn(cid, target)
	elseif(bond == "ice") then
		Archer.chill(cid, target, intensity)
	elseif(bond == "poison") then
		DragonKnight.poison(cid, target, intensity)
	elseif(bond == "death") then
		DragonKnight.decay(cid, target)
	end
end

-- Hits --------------------------------------------------------------------------------------------------------------------------
-- options: bond (override of the element, e.g. "fire" for a fixed one), plain (no status), intensity (stacks of the status, 0 = none),
--          mult (damage multiplier), effect (hit effect), power (override of the power, e.g. shield), leech (extra % of the damage that heals),
--          noFury (do not give fury)

function DragonKnight.leech(cid, damage, percent)
	if(percent and percent > 0 and isCreature(cid) and getCreatureHealth(cid) > 0) then
		doCreatureAddHealth(cid, math.max(1, math.floor(damage * percent / 100)))
	end
end

function DragonKnight.hit(cid, target, fmin, fmax, options)
	options = options or {}
	local bond = options.bond or DragonKnight.bond(cid)
	local def = DragonKnight.bonds[bond]
	if(not def or not isCreature(cid) or not Archer.valid(cid, target)) then
		return false
	end

	local min, max = DragonKnight.values(cid, fmin, fmax, options.power)
	local damage = math.random(math.min(min, max), math.max(min, max)) * (options.mult or 1)
	if(bond ~= "physical") then
		damage = damage * DragonKnight.formBonus(cid)
	end

	local decaying = DragonKnight.isDecaying(target)
	if(decaying) then
		damage = damage * 1.10
	end

	-- nodes: exploit (+% per status on the target) and hunger (more damage against a target that is low on health)
	local exploit, hunger = field(cid, "exploit"), field(cid, "hunger")
	if(exploit) then
		damage = damage * (1 + exploit.percent / 100 * math.min(exploit.max or 3, DragonKnight.statusCount(target)))
	end

	if(hunger and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * hunger.below) then
		damage = damage * hunger.damage
	end

	damage = math.max(1, math.floor(damage))
	if(not doTargetCombatHealth(cid, target, def.combat, -damage, -damage, options.effect or def.effect)) then
		return false
	end

	-- fury: +5 for the first hit of a cast, +1 for each extra target
	local d = player(cid)
	if(not options.noFury) then
		local stamp = os.mtime()
		DragonKnight.addFury(cid, (stamp - (d.gain or 0) > 150) and 5 or 1)
		d.gain = stamp
	end

	-- leech: Undead Dragon bond 10% (+10% on a decaying target), plus the one of the spell
	local leech = options.leech or 0
	if(bond == "death") then
		leech = leech + 10 + (decaying and 10 or 0)
	end

	DragonKnight.leech(cid, damage, leech)

	if(bond ~= "physical" and not options.plain and isCreature(target) and getCreatureHealth(target) > 0) then
		local intensity = options.intensity
		if(intensity ~= 0) then
			intensity = (intensity or 1) + (field(cid, "statusAll") or 0) -- statusAll: node, extra stacks of the status of the bond
		end

		DragonKnight.applyStatus(cid, target, bond, intensity)
	end

	return damage
end

function DragonKnight.areaHit(cid, enemies, fmin, fmax, options)
	local hit = 0
	for _, tid in ipairs(enemies) do
		if(DragonKnight.hit(cid, tid, fmin, fmax, options)) then
			hit = hit + 1
		end
	end

	return hit
end

-- Zones (clouds, craters, frozen ground) ------------------------------------------------------------------------------------------
-- DragonKnight.zone{cid, tiles, center, radius, bond, ticks, interval, damage = {fmin, fmax}, options, onTick = function(tid) end, effect}

function DragonKnight.zone(o)
	local def = DragonKnight.bonds[o.bond or "physical"]
	local snapshot = DragonKnight.current and DragonKnight.current.cid == o.cid and DragonKnight.current or nil -- the spell of the nodes, for the next pulses
	local function tick(left)
		if(not isCreature(o.cid)) then
			return
		end

		if(snapshot) then
			DragonKnight.restore(snapshot)
		end

		if(o.effect ~= false) then
			for _, pos in ipairs(o.tiles) do
				doSendMagicEffect(pos, o.effect or def.area)
			end
		end

		for _, tid in ipairs(DragonKnight.enemiesOn(o.cid, o.tiles, o.center, o.radius)) do
			if(o.onTick) then
				o.onTick(tid)
			end

			if(o.damage) then
				local options = {bond = o.bond, noFury = true}
				for k, v in pairs(o.options or {}) do
					options[k] = v
				end

				DragonKnight.hit(o.cid, tid, o.damage[1], o.damage[2], options)
			end
		end

		if(left > 1) then
			addEvent(tick, o.interval, left - 1)
		end
	end

	tick(o.ticks)
end

-- Heals over time ------------------------------------------------------------------------------------------------------------
-- The same heal renews (it does not stack); at most DragonKnight.hotLimit different ones at once (the oldest is cancelled).
-- onTick(cid, tickNumber, ticks) runs after every tick (rider of the bond).

local function hotTick(cid, name, token, amount, tickNumber, ticks, interval, onTick)
	local d = DragonKnight.data[cid]
	local hot = d and d.hots[name]
	if(not hot or hot.token ~= token or not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	doCreatureAddHealth(cid, amount)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	if(onTick) then
		onTick(cid, tickNumber, ticks)
	end

	if(tickNumber >= ticks) then
		d.hots[name] = nil
		return
	end

	addEvent(hotTick, interval, cid, name, token, amount, tickNumber + 1, ticks, interval, onTick)
end

function DragonKnight.heal(cid, name, total, ticks, interval, onTick)
	local d = player(cid)
	total = total * DragonKnight.healing(cid) -- nodes: healing
	if(DragonKnight.inForm(cid)) then
		total = total * DragonKnight.healBonusForm
	end

	local t = now()
	local count, oldest, oldestEnd = 0, nil, nil
	for key, hot in pairs(d.hots) do
		if(hot.ends <= t) then
			d.hots[key] = nil
		else
			count = count + 1
			if(not oldestEnd or hot.ends < oldestEnd) then
				oldest, oldestEnd = key, hot.ends
			end
		end
	end

	if(count >= DragonKnight.hotLimit and not d.hots[name] and oldest) then
		d.hots[oldest] = nil
	end

	d.tokens = (d.tokens or 0) + 1
	local token = d.tokens
	d.hots[name] = {token = token, ends = t + ticks * interval / 1000 + 0.2}
	local amount = math.max(1, math.floor(total / ticks))
	addEvent(hotTick, interval, cid, name, token, amount, 1, ticks, interval, onTick)
	return amount * ticks
end

-- the heal over time of the spells: level/3 + power * factor
function DragonKnight.healTotal(cid, fmin, fmax)
	local power = DragonKnight.power(cid)
	local base = getPlayerLevel(cid) / 3
	return math.random(math.floor(base + power * fmin), math.floor(base + power * fmax))
end

-- Think (called once a second by globalevents/dragonknight.lua) ------------------------------------------------------------------------

function DragonKnight.think(cid)
	DragonKnight.refresh(cid)
	local d = player(cid)
	local t = now()

	if(d.form) then
		-- the outfit of the form was lost (death, another outfit): the form ends
		if(t - (d.formStart or t) > 1.5 and not getCreatureCondition(cid, CONDITION_OUTFIT)) then
			DragonKnight.endForm(cid)
			return
		end

		d.fury = d.fury - DragonKnight.furyDrain
		if(d.fury <= 0) then
			DragonKnight.endForm(cid)
			return
		end

		-- the presence of the dragon: every second the enemies next to you take damage of the element
		local pos = getCreaturePosition(cid)
		local bond = DragonKnight.bond(cid)
		for _, tid in ipairs(DragonKnight.enemies(cid, pos, 1)) do
			DragonKnight.hit(cid, tid, 0.25, 0.4, {bond = bond, noFury = true, intensity = 0, effect = DragonKnight.bonds[bond].area})
		end
	else
		-- fighting in melee builds fury (the basic attacks are done by the source: this is the stand-in)
		local target = getCreatureTarget(cid)
		if(target and target ~= 0 and isCreature(target) and getCreatureHealth(target) > 0
			and getDistanceBetween(getCreaturePosition(cid), getCreaturePosition(target)) <= 1 and Archer.valid(cid, target)) then
			DragonKnight.addFury(cid, 2)
		elseif(d.fury > 0 and t - d.last > DragonKnight.combatSeconds) then
			d.fury = math.max(0, d.fury - DragonKnight.furyDecay)
		end
	end

	DragonKnight.showFury(cid)
end

function DragonKnight.clear(cid)
	DragonKnight.data[cid] = nil
end
