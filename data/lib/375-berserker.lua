-- Berserker helpers shared by the Berserker / Warlord spells (data/spells/scripts/berserker/*).
--
-- Passives (applied once a second by the globalevent "berserker", see Berserker.refresh):
--   * life leech: Berserker.leech (8%, Warlord 10%)
--   * Rage: +0.4% physical damage for every 1% of missing health, at most Berserker.maxAmp (30%)
-- Laceration: every spell cuts the Berserker himself (1 stack, 2 for the heavy spells; max 5, 6s): each stack gives +3% life leech,
-- +4% physical damage and +2% critical chance, and the cut takes health every second (never below 10%), which also raises Rage.
-- Critical chance: +5% passive.
-- Brutality: +15% damage against a bleeding target and +20% against a target with 30% health or less (before the nodes of the tree).
-- Fury: every spell gives 1 stack (max 10, 12s, renewed): +2 axe skill per stack.
--
-- (the spells cost health, not mana: healthpercent in spells.xml, handled by the source)
-- Berserker.target(cid, maxDistance)        current target if it is valid and close enough (cancels the spell otherwise)
-- Berserker.power(cid)                      axe skill (with Fury) + attack of the axe(s) in the hands; x1.15 with a two-handed weapon
-- Berserker.values(cid, fmin, fmax)         min/max damage = level/5 + power * factor
-- Berserker.hit(cid, target, fmin, fmax, type, effect [, multiplier])   one damaging hit
-- Berserker.area(cid, pos, area, fmin, fmax, effect [, multiplier])      area hit
-- Berserker.fury(cid [, stacks]) / Berserker.furyStacks(cid)
-- Berserker.addBuff(cid, key)               gives one of the Berserker buffs (Berserker.buffs)
-- Berserker.bleed(cid, target, ticks, perTick)  bleeding (Lua timer, physical damage once a second)
-- Berserker.lacerate(cid) / Berserker.lacerations(cid)   cuts the berserker himself / current stacks of Laceration
-- Berserker.refresh(cid)                    applies the passive condition (leech + Rage) to one player
-- Berserker.rage(cid)                       current Rage bonus (percent)
-- Berserker.glyph(cid, name)                active glyph of a spell; enemiesAround, slowAll, guard and vengeance: helpers of the glyphs (below)

Berserker = {
	maxFury = 10,
	furySkill = 2,
	leech = 8,
	warlordLeech = 10,
	maxAmp = 30,
	baseCrit = 5,          -- passive critical chance (%)
	maxLaceration = 5,
	veinsDuration = 3000,  -- tree (Open Veins): Laceration lasts this much longer
	lacerationHeavy = 10,  -- spells with this health cost (or more) give 2 stacks
	lacerationFloor = 10,  -- the cut never takes the health below this % of the maximum
	cutPerPower = 0.03,    -- health lost per second per stack = power x this + level/40
	bleedBonus = 1.15,     -- damage against a bleeding target
	executeBelow = 30,     -- % of health of the target
	executeBonus = 1.2,    -- damage against a target below that
	lacerationBleed = 0.1, -- the bleeding of the target gets +10% damage per stack of Laceration
	lightBleed = {ticks = 3, perPower = 0.04}, -- Cleave and Savage Leap make the target bleed a little
	ampPerMissing = 0.4, -- percent of physical damage for each 1% of missing health
	twoHandBonus = 1.15,
	conditionSubId = 8450
}

-- Buffs ----------------------------------------------------------------------------------------------------------------------
Berserker.buffs = {
	fury = {
		name = "Fury", subId = 8440, duration = 12000, description = "+2 axe skill per stack.",
		params = {[CONDITION_PARAM_SKILL_AXE] = 2}, stackable = true, maxStacks = 10, silent = true
	},
	blood_pact = {
		name = "Blood Pact", subId = 8441, duration = 12000, description = "+8% life leech (doubles the passive leech).",
		params = {[CONDITION_PARAM_LIFELEECH] = 8}
	},
	warcry = {
		name = "Warcry", subId = 8442, duration = 8000, description = "+5 armor and +3 defense.",
		params = {[CONDITION_PARAM_ARMOR] = 5, [CONDITION_PARAM_DEFENSE] = 3}
	},
	laceration = {
		name = "Laceration", subId = 8459, duration = 6000, description = "+3% life leech, +4% physical damage and +2% critical chance per stack. You bleed.",
		params = {[CONDITION_PARAM_LIFELEECH] = 3, [CONDITION_PARAM_ELEMENTAL_AMP_PHYSICAL] = 4, [CONDITION_PARAM_CRITICALCHANCE] = 2},
		stackable = true, maxStacks = 5, silent = true
	},
	blood_frenzy = {
		name = "Blood Frenzy", subId = 8443, duration = 10000, description = "+10% life leech, +25 fist skill (attack speed) and +1 Fury every second.",
		params = {[CONDITION_PARAM_LIFELEECH] = 10, [CONDITION_PARAM_SKILL_FIST] = 25}
	},
	undying_rage = {
		name = "Undying Rage", subId = 8444, duration = 6000, description = "Damage cannot kill you (you stay at 1 health) and +10% life leech.",
		params = {[CONDITION_PARAM_LIFELEECH] = 10}
	},
	-- glyph version of Blood Pact (same name and subId as blood_pact, so it replaces it instead of stacking)
	blood_pact_flesh = {
		name = "Blood Pact", subId = 8441, duration = 12000, description = "+14% life leech.",
		params = {[CONDITION_PARAM_LIFELEECH] = 14}
	},
	-- keystone of the Pact of Flesh (skill tree)
	blood_pact_heart = {
		name = "Blood Pact", subId = 8441, duration = 12000, description = "+20% life leech.",
		params = {[CONDITION_PARAM_LIFELEECH] = 20}
	}
}

-- glyph (with the nodes of the skill tree) of the last Berserker spell each player cast: Berserker.glyph() stores it, and the helpers below
-- (multiplier, cast, strike, duration) read the generic fields of the tree from it (see data/lib/403-trees-berserker.lua)
local cast = {}

local function current(cid)
	local entry = cast[cid]
	return entry and entry.glyph
end

-- the real duration of a buff of the spell being cast: "lengthen" (tree) makes it longer. Never the Fury.
function Berserker.duration(cid, key)
	local def = Berserker.buffs[key]
	local glyph = (key ~= "fury") and current(cid)
	local duration = def.duration * ((glyph and glyph.lengthen) or 1)
	if(key == "laceration" and glyph and glyph.veins) then
		duration = duration + Berserker.veinsDuration
	end

	return math.floor(duration)
end

function Berserker.addBuff(cid, key)
	local def = Berserker.buffs[key]
	if(not def or not isPlayer(cid)) then
		return false
	end

	local duration = Berserker.duration(cid, key)
	return addCreatureBuff(cid, {
		name = def.name, category = def.name, duration = duration, description = def.description,
		stackable = def.stackable, maxStacks = def.maxStacks,
		onActivate = function(id, stacks)
			local condition = createConditionObject(CONDITION_ATTRIBUTES, duration, true, def.subId)
			for param, value in pairs(def.params) do
				setConditionParam(condition, param, value * stacks)
			end

			doAddCondition(id, condition)
			if(not def.silent) then
				doSendMagicEffect(getCreaturePosition(id), CONST_ME_MAGIC_RED)
				doPlayerSendTextMessage(id, MESSAGE_STATUS_CONSOLE_BLUE, def.name .. " activated for " .. Buffs.formatTime(def.duration / 1000) .. ".")
			end
		end,
		onRemove = function(id)
			if(isCreature(id)) then
				doRemoveCondition(id, CONDITION_ATTRIBUTES, def.subId)
			end
		end
	})
end

-- Fury (passive) -------------------------------------------------------------------------------------------------------------------

function Berserker.furyStacks(cid)
	return getCreatureBuffStacks(cid, "Fury")
end

-- No vocation check: only the Berserker spells give it, and a GM (or anyone allowed to cast them) must get it too.
function Berserker.fury(cid, stacks)
	if(not isPlayer(cid)) then
		return
	end

	for i = 1, (stacks or 1) do
		Berserker.addBuff(cid, "fury")
	end
end

-- Laceration (self-inflicted bleeding) ------------------------------------------------------------------------------------------------

function Berserker.lacerations(cid)
	return getCreatureBuffStacks(cid, "Laceration")
end

local cutting = {}

local function cut(cid)
	local stacks = isCreature(cid) and Berserker.lacerations(cid) or 0
	if(stacks <= 0) then
		cutting[cid] = nil
		return
	end

	local health = getCreatureHealth(cid)
	local floor = math.floor(getCreatureMaxHealth(cid) * Berserker.lacerationFloor / 100)
	local damage = math.min(math.floor((Berserker.power(cid) * Berserker.cutPerPower + getPlayerLevel(cid) / 40) * stacks), health - floor)
	if(damage > 0) then
		doCreatureAddHealth(cid, -damage)
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_DRAWBLOOD)
	end

	addEvent(cut, 1000, cid)
end

-- one cast: the berserker cuts himself (heavy spells cut deeper)
function Berserker.lacerate(cid)
	if(not isPlayer(cid)) then
		return
	end

	local entry = cast[cid]
	local heavy = entry and (Berserker.costs[entry.name] or 0) >= Berserker.lacerationHeavy
	local veins = entry and entry.glyph and entry.glyph.veins
	for i = 1, (heavy and 2 or 1) + (veins and 1 or 0) do
		if(Berserker.lacerations(cid) < Berserker.maxLaceration) then
			Berserker.addBuff(cid, "laceration")
		end
	end

	if(not cutting[cid]) then
		cutting[cid] = true
		addEvent(cut, 1000, cid)
	end
end

-- Passive: leech and Rage ----------------------------------------------------------------------------------------------------------

function Berserker.rage(cid)
	local maxHealth = getCreatureMaxHealth(cid)
	if(maxHealth <= 0) then
		return 0
	end

	local missing = (1 - getCreatureHealth(cid) / maxHealth) * 100
	return math.max(0, math.min(Berserker.maxAmp, math.floor(missing * Berserker.ampPerMissing)))
end

-- One condition (sub id Berserker.conditionSubId) with the leech and the Rage bonus. It lasts a few seconds and the globalevent
-- renews it every second, so it disappears by itself if the player stops being a Berserker.
function Berserker.refresh(cid)
	local leech = (getPlayerVocation(cid) == 16) and Berserker.warlordLeech or Berserker.leech
	local condition = createConditionObject(CONDITION_ATTRIBUTES, 3000, false, Berserker.conditionSubId)
	setConditionParam(condition, CONDITION_PARAM_LIFELEECH, leech)
	setConditionParam(condition, CONDITION_PARAM_ELEMENTAL_AMP_PHYSICAL, Berserker.rage(cid))
	setConditionParam(condition, CONDITION_PARAM_CRITICALCHANCE, Berserker.baseCrit)
	doAddCondition(cid, condition)
end

-- Target checks ---------------------------------------------------------------------------------------------------------------------

local function cancel(cid, text)
	doPlayerSendCancel(cid, text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return false
end

-- Damage ---------------------------------------------------------------------------------------------------------------------------

local function axeInfo(cid, slot)
	local item = getPlayerSlotItem(cid, slot)
	if(not item or item.uid == 0 or item.itemid == 0) then
		return nil
	end

	local info = getItemInfo(item.itemid)
	if(not info or info.weaponType ~= WEAPON_AXE) then
		return nil
	end

	-- slotPosition has the two-handed flag in bit 11 (2048)
	local twoHanded = math.floor((info.slotPosition or 0) / 2048) % 2 == 1
	return (info.attack or 0) + (info.extraAttack or 0), twoHanded
end

function Berserker.power(cid)
	local attack, twoHanded = axeInfo(cid, CONST_SLOT_LEFT)
	if(not attack) then
		attack, twoHanded = axeInfo(cid, CONST_SLOT_RIGHT)
	end

	local skill = getPlayerSkillLevel(cid, SKILL_AXE) + Berserker.furySkill * Berserker.furyStacks(cid)
	return (skill + (attack or 0)) * (twoHanded and Berserker.twoHandBonus or 1)
end

function Berserker.values(cid, fmin, fmax)
	local power, base = Berserker.power(cid), getPlayerLevel(cid) / 5
	local mult = (SpellBalance and SpellBalance.classDamage(cid)) or 1 -- balance of the class (data/lib/402-spell-balance.lua)
	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

function Berserker.target(cid, maxDistance)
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

-- damage multiplier of the nodes of the tree for the spell being cast (1 without nodes). Spells that go through doCombat (Cleave, Ground
-- Slam) multiply their callback by it; hit and area do it by themselves. Fields: edge, lastStand, surrounded, risk, hemorrhage, cull.
function Berserker.multiplier(cid, target)
	local glyph = current(cid) or {}

	-- Brutality (base): bleeding and dying targets take more damage
	local multiplier = glyph.edge or 1
	if(target and isCreature(target)) then
		if(Berserker.isBleeding(target)) then
			multiplier = multiplier * Berserker.bleedBonus
		end

		local targetMax = getCreatureMaxHealth(target)
		if(targetMax > 0 and getCreatureHealth(target) * 100 <= targetMax * Berserker.executeBelow) then
			multiplier = multiplier * Berserker.executeBonus
		end
	end

	local maxHealth = getCreatureMaxHealth(cid)
	if(glyph.lastStand and maxHealth > 0 and getCreatureHealth(cid) * 100 <= maxHealth * glyph.lastStand.below) then
		multiplier = multiplier * glyph.lastStand.damage
	end

	if(glyph.surrounded) then
		local around = #Berserker.enemiesAround(cid, getCreaturePosition(cid), 2)
		multiplier = multiplier * (1 + glyph.surrounded.percent / 100 * math.min(around, glyph.surrounded.max))
	end

	if(glyph.risk) then
		multiplier = multiplier * glyph.risk.damage
	end

	if(target and isCreature(target)) then
		if(glyph.hemorrhage and Berserker.isBleeding(target)) then
			multiplier = multiplier * glyph.hemorrhage
		end

		local targetMax = getCreatureMaxHealth(target)
		if(glyph.cull and targetMax > 0 and getCreatureHealth(target) * 100 <= targetMax * glyph.cull.below) then
			multiplier = multiplier * glyph.cull.damage
		end
	end

	return multiplier
end

function Berserker.hit(cid, target, fmin, fmax, combatType, effect, multiplier)
	if(not isCreature(cid) or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return false
	end

	local min, max = Berserker.values(cid, fmin, fmax)
	multiplier = (multiplier or 1) * Berserker.multiplier(cid, target)
	doTargetCombatHealth(cid, target, combatType or COMBAT_PHYSICALDAMAGE, -math.floor(min * multiplier), -math.floor(max * multiplier), effect or CONST_ME_NONE)
	return true
end

function Berserker.area(cid, pos, area, fmin, fmax, effect, multiplier)
	if(not isCreature(cid)) then
		return false
	end

	local min, max = Berserker.values(cid, fmin, fmax)
	multiplier = (multiplier or 1) * Berserker.multiplier(cid)
	doAreaCombatHealth(cid, COMBAT_PHYSICALDAMAGE, pos, area, -math.floor(min * multiplier), -math.floor(max * multiplier), effect or CONST_ME_NONE)
	return true
end

-- Glyphs (data/lib/403-glyphs.lua, keys "berserker/<script name>") -----------------------------------------------------------------
-- The Berserker spells do not go through the SpellBalance: every script reads the fields of its glyph by itself.
-- SubIds of the glyph buffs: 8451 Stonehide, 8452 Iron Cry, 8453 Unbroken Frenzy, 8454 Pact of Vengeance, 8455 Vengeful Rage.

-- the active glyph of the player for a Berserker spell ("cleave", "savage leap"...), nil if none
function Berserker.glyph(cid, name)
	local glyph = Glyphs.get(cid, "berserker/" .. name)
	cast[cid] = {name = name, glyph = glyph}
	return glyph
end

-- enemies of the caster within `radius` sqm of `pos` (no npcs, party members, own summons or protection zones)
function Berserker.enemiesAround(cid, pos, radius, except)
	local list = {}
	for _, tid in ipairs(getSpectators(pos, radius, radius, false) or {}) do
		if(tid ~= except and Glyphs.isEnemy(cid, tid)) then
			table.insert(list, tid)
		end
	end

	return list
end

-- slows (percent 0.4 = 40%, 0.95 = stunned) every enemy of the list for `ms`
function Berserker.slowAll(cid, list, percent, ms)
	for _, tid in ipairs(list) do
		if(Glyphs.paralyze(cid, tid, percent, ms)) then
			doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
		end
	end
end

-- `percent`% less damage from every element for `ms` (buff `name` in !buffs)
function Berserker.guard(cid, name, subId, percent, ms)
	return Glyphs.statBuff(cid, {
		name = name, duration = ms, subId = subId, effect = CONST_ME_MAGIC_RED,
		description = percent .. "% less damage from every element.",
		params = Glyphs.absorbAll(percent)
	})
end

-- +`amp`% physical damage and +`critical`% critical chance for `ms` (buff `name` in !buffs)
function Berserker.vengeance(cid, name, subId, amp, critical, ms)
	return Glyphs.statBuff(cid, {
		name = name, duration = ms, subId = subId, effect = CONST_ME_MAGIC_RED,
		description = "+" .. amp .. "% physical damage and +" .. critical .. "% critical chance.",
		params = {[CONDITION_PARAM_ELEMENTAL_AMP_PHYSICAL] = amp, [CONDITION_PARAM_CRITICALCHANCE] = critical}
	})
end

-- target -> os.mtime() when its bleeding ends (for the nodes that hit bleeding targets harder)
Berserker.bleeding = {}

function Berserker.bleed(cid, target, ticks, perTick)
	perTick = math.max(1, math.floor(perTick * (1 + Berserker.lacerationBleed * Berserker.lacerations(cid))))
	Berserker.bleeding[target] = os.mtime() + ticks * 1000
	doTargetBleed(cid, target, perTick, ticks, 1000)
end

function Berserker.isBleeding(target)
	local untilMs = Berserker.bleeding[target]
	if(untilMs and untilMs > os.mtime()) then
		return true
	end

	Berserker.bleeding[target] = nil
	return false
end

-- Mortal Wound (anti-heal) and heal lock ---------------------------------------------------------------------------------------------
-- The Berserker is the class that stops the healing of the enemy:
--   * Mortal Wound: the target receives `percent`% less healing (spells, potions, monster heals) for `ms`. Works on players and monsters.
--     The creaturescript "MortalWound" (data/creaturescripts/scripts/mortalwound.lua) reads Berserker.wounds; the event is registered on
--     the target when it is wounded, so nobody needs it at login.
--   * Heal lock: a player cannot cast healing spells (group "healing") for `ms`. Monsters have no spell groups: nothing happens to them.
-- Rending Blow wounds by itself and Skullsplitter locks the heal; the tree makes both stronger and puts them on other spells.
Berserker.wounds = {}
Berserker.woundEvent = {}
Berserker.maxWound = 90

function Berserker.wound(cid, target, percent, ms)
	if(not isCreature(target) or getCreatureHealth(target) <= 0 or not Glyphs.isEnemy(cid, target)) then
		return false
	end

	local now = os.mtime()
	local old = Berserker.wounds[target]
	if(old and old.untilMs > now) then
		percent = math.max(percent, old.percent)
		ms = math.max(ms, old.untilMs - now)
	end

	Berserker.wounds[target] = {percent = math.min(percent, Berserker.maxWound), untilMs = now + ms}
	if(not Berserker.woundEvent[target]) then
		Berserker.woundEvent[target] = true
		registerCreatureEvent(target, "MortalWound")
	end

	doSendMagicEffect(getCreaturePosition(target), CONST_ME_DRAWBLOOD)
	if(isPlayer(target)) then
		doPlayerSendTextMessage(target, MESSAGE_STATUS_CONSOLE_BLUE, "Mortal Wound: you receive " .. math.min(percent, Berserker.maxWound) .. "% less healing for " .. math.ceil(ms / 1000) .. " seconds.")
	end

	return true
end

-- percent of the healing the creature loses now (0 without a wound); expired wounds are forgotten here
function Berserker.woundPercent(target)
	local wound = Berserker.wounds[target]
	if(not wound) then
		return 0
	end

	if(wound.untilMs <= os.mtime()) then
		Berserker.wounds[target] = nil
		return 0
	end

	return wound.percent
end

function Berserker.healLock(cid, target, ms)
	if(not isPlayer(target) or not Glyphs.isEnemy(cid, target)) then
		return false
	end

	doAddCondition(target, createConditionObject(CONDITION_SPELLGROUPCOOLDOWN, ms, false, (Hydromancer and Hydromancer.groups and Hydromancer.groups.healing) or 1))
	doSendMagicEffect(getCreaturePosition(target), CONST_ME_DRAWBLOOD)
	doPlayerSendTextMessage(target, MESSAGE_STATUS_CONSOLE_BLUE, "You cannot cast healing spells for " .. math.ceil(ms / 1000) .. " seconds.")
	return true
end

-- Tree: effects of the generic fields -------------------------------------------------------------------------------------------------
-- Health the spell gives back or takes AFTER the cost: the cost (healthpercent) is taken after the script, so everything is settled
-- 400 ms later in one go (a heal while the health is full would be wasted otherwise).
local settling = {}

local function settle(cid)
	local pending = settling[cid]
	settling[cid] = nil
	if(not pending or not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	local amount = math.floor(getCreatureMaxHealth(cid) * (pending.heal - pending.cost) / 100)
	if(amount > 0) then
		doCreatureAddHealth(cid, amount)
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_RED)
	elseif(amount < 0) then
		local lose = math.min(-amount, getCreatureHealth(cid) - 1) -- the extra cost of a risk node never kills
		if(lose > 0) then
			doCreatureAddHealth(cid, -lose)
			doSendMagicEffect(getCreaturePosition(cid), CONST_ME_DRAWBLOOD)
		end
	end
end

-- heal and cost in percent of the maximum health
function Berserker.settle(cid, heal, cost)
	local pending = settling[cid]
	if(not pending) then
		pending = {heal = 0, cost = 0}
		settling[cid] = pending
		addEvent(settle, 400, cid)
	end

	pending.heal = pending.heal + heal
	pending.cost = pending.cost + cost
end

-- healthpercent of each spell in spells.xml (the tree needs it to give part of the cost back)
Berserker.costs = {
	["cleave"] = 3, ["savage leap"] = 4, ["rending blow"] = 5, ["warcry"] = 6, ["whirlwind"] = 7, ["ground slam"] = 8,
	["blood pact"] = 10, ["rampage"] = 8, ["skullsplitter"] = 15, ["roar of fury"] = 10, ["earthshatter"] = 18,
	["blood frenzy"] = 15, ["titans wrath"] = 20, ["undying rage"] = 12
}

-- Once per cast, in every Berserker spell (right before Berserker.fury): effects on the caster.
--   refund = % of the health cost given back   mend = % of the maximum health healed   risk = {cost, damage} (the damage is in multiplier)
--   furyGain = extra stacks of Fury            bloodlust = {amp, critical, duration}    bulwark = {percent, duration}
function Berserker.cast(cid)
	Berserker.lacerate(cid)
	local entry = cast[cid]
	local glyph = entry and entry.glyph
	if(not glyph) then
		return
	end

	local heal, cost = 0, 0
	if(glyph.refund) then
		heal = heal + (Berserker.costs[entry.name] or 0) * math.min(100, glyph.refund) / 100
	end

	if(glyph.mend) then
		heal = heal + glyph.mend
	end

	if(glyph.risk) then
		cost = cost + glyph.risk.cost
	end

	if(heal ~= 0 or cost ~= 0) then
		Berserker.settle(cid, heal, cost)
	end

	if(glyph.furyGain) then
		Berserker.fury(cid, glyph.furyGain)
	end

	if(glyph.bloodlust) then
		Berserker.vengeance(cid, "Bloodlust", 8456, glyph.bloodlust.amp, glyph.bloodlust.critical, glyph.bloodlust.duration)
	end

	if(glyph.bulwark) then
		Berserker.guard(cid, "Bulwark", 8457, glyph.bulwark.percent, glyph.bulwark.duration)
	end
end

-- After the damage, with the enemies the spell hit (list taken BEFORE the damage: a creature that died is not a creature anymore):
--   wound = {percent, duration}   healLock = {ms}   slowAll = {percent, duration}   stunAll = {chance, ms}
--   sede = {percent, targets}     heals `percent`% of the maximum health per enemy hit
--   slain = {fury, haste, heal}   for each kill: stacks of Fury, haste (ms) and % of the maximum health
function Berserker.strike(cid, targets, extra)
	if(not isCreature(cid)) then
		return
	end

	-- base: Cleave and Savage Leap make the targets bleed a little
	local entry = cast[cid]
	if(entry and (entry.name == "cleave" or entry.name == "savage leap")) then
		local perTick = math.max(1, math.floor(Berserker.power(cid) * Berserker.lightBleed.perPower + getPlayerLevel(cid) / 40))
		for _, tid in ipairs(targets or {}) do
			if(isCreature(tid) and getCreatureHealth(tid) > 0) then
				Berserker.bleed(cid, tid, Berserker.lightBleed.ticks, perTick)
			end
		end
	end

	local glyph = current(cid)
	if(not glyph) then
		return
	end

	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		else
			if(glyph.wound) then
				Berserker.wound(cid, tid, glyph.wound.percent, glyph.wound.duration)
			end

			if(glyph.healLock) then
				Berserker.healLock(cid, tid, glyph.healLock.ms)
			end

			if(glyph.slowAll and Glyphs.paralyze(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Glyphs.paralyze(cid, tid, 0.95, glyph.stunAll.ms)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end
		end
	end

	if(hits > 0 and glyph.sede) then
		Berserker.settle(cid, glyph.sede.percent * math.min(hits, glyph.sede.targets), 0)
	end

	if(killed > 0 and glyph.slain) then
		if(glyph.slain.fury) then
			Berserker.fury(cid, math.min(killed * glyph.slain.fury, Berserker.maxFury))
		end

		if(glyph.slain.haste) then
			Glyphs.haste(cid, glyph.slain.haste)
		end

		if(glyph.slain.heal) then
			Berserker.settle(cid, glyph.slain.heal * math.min(killed, 3), 0)
		end
	end
end

-- VFX profiles ---------------------------------------------------------------------------------------------------------------------
-- Palette: red (blood/fury), stone (earth), fire and spinning axes. The area spells use CONST_ME_NONE in the damage and draw
-- these profiles instead, so each one looks different (and different from the Assassin: knives, smoke, purple/black).
-- Registered with VFX.register (data/lib/360-vfx.lua); played with Berserker.fx so a bad option never breaks a spell.

function Berserker.fx(name, target, options)
	local ok = pcall(VFX.play, name, target, options)
	return ok
end

-- swing at the sides: a quick half-turn of axes and blood on the tiles beside the berserker
VFX.register("berserker_cleave", function(target, o)
	VFX.Circle(target, CONST_ANI_WHIRLWINDAXE, {radius = 1, points = 6, spin = true, duration = 250})
	return VFX.Ring(target, CONST_ME_DRAWBLOOD, {radius = 1, times = 1})
end)

-- spin: a funnel of axes rising around the berserker and a red ring
VFX.register("berserker_whirlwind", function(target, o)
	local radius = o.wide and 2 or 1
	VFX.Tornado(target, CONST_ANI_WHIRLWINDAXE, {radius = radius, height = 2, turns = 2, points = 16, duration = 600, strands = 2})
	return VFX.Ring(target, CONST_ME_BLOCKHIT, {radius = radius, times = 2, interval = 250})
end)

-- shock wave: rocks bursting along the wave, direction = where the berserker looks
VFX.register("berserker_slam", function(target, o)
	VFX.Line(target, CONST_ME_STONES, {direction = o.direction, length = o.long and 5 or 4, interval = 70})
	return VFX.Line(target, CONST_ME_GROUNDSHAKER, {direction = o.direction, length = o.long and 5 or 4, interval = 70, delay = 60})
end)

-- landing: rocks thrown up and falling, and a small shock wave
VFX.register("berserker_leap", function(target, o)
	VFX.Fountain(target, CONST_ANI_SMALLSTONE, {radius = 1, height = 3, count = 6})
	return VFX.Wave(target, CONST_ME_GROUNDSHAKER, {radius = 1, interval = 120})
end)

-- earthquake: boulders falling over the whole area and rings of shock waves
VFX.register("berserker_earthshatter", function(target, o)
	VFX.Rain(target, CONST_ANI_LARGEROCK, {radius = 3, duration = 700, drops = 14, effect = CONST_ME_STONES})
	return VFX.Wave(target, CONST_ME_GROUNDSHAKER, {radius = 3, interval = 130})
end)

-- titan's blows: fire coming in and exploding; the last one is a meteor
VFX.register("berserker_titan", function(target, o)
	if(o.last) then
		VFX.Meteor(target, {element = "fire"})
		return VFX.Wave(target, CONST_ME_GROUNDSHAKER, {radius = o.wide and 2 or 1, interval = 120, delay = 250})
	end

	VFX.Implosion(target, CONST_ANI_FIRE, {radius = 2, points = 8, flightTime = 250, effect = CONST_ME_FIREAREA})
	return VFX.Ring(target, CONST_ME_EXPLOSIONHIT, {radius = 1, times = 1, delay = 250})
end)
