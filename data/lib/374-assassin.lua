-- Assassin helpers shared by the Assassin / Nightblade spells (data/spells/scripts/assassin/*).
--
-- Assassin.power(cid)                       sword skill + attack of the sword(s) in the hands (average of both when dual wielding)
-- Assassin.values(cid, fmin, fmax)          min/max damage = level/5 + power * factor (same shape as the Knight melee formulas)
-- Assassin.target(cid, maxDistance)         current target if it is a valid creature within maxDistance (cancels the spell otherwise)
-- Assassin.hit(cid, target, fmin, fmax, type, effect [, multiplier])   one damaging hit, returns false if the target is gone
-- Assassin.isDual(cid)                      true when both hands hold swords
-- Assassin.momentum(cid [, amount])         passive Momentum: +1 stack (max 5, 6s) per offensive spell, renewed on every cast
-- Assassin.isBehind(cid, target)            true when the player is behind the target (opposite to where it looks) or just used Shadow Step on it
-- Assassin.stacks(cid) / Assassin.consume(cid)   current Momentum stacks / removes them and returns how many there were
-- Assassin.addBuff(cid, key)                gives one of the Assassin buffs (Assassin.buffs) with addCreatureBuff
-- Assassin.poison(cid, ticks, mult, fmin, fmax)   poison condition (12% of the damage of the hit, factors fmin to fmax, per tick)
-- Assassin.bleed(cid, target, ticks, perTick)   bleeding: physical damage once a second (Lua timer, no condition in this source)
-- Assassin.invisible(cid, ms)               invisibility
-- Assassin.fx(name, target [, options])     plays a VFX profile (assassin_*), never raises an error
-- Assassin.clones(cid [, count, duration, challenge])   Phantom Clones (Nightblade)
-- Assassin.glyph(cid, name)                 active glyph of the player for the assassin spell `name` (data/lib/403-glyphs.lua), nil without one
-- Assassin.enemiesAround(cid, pos, radius [, except])   enemies (Glyphs.isEnemy) within radius sqm of pos
-- Assassin.average(cid, fmin, fmax)         average damage of a formula (used by the glyphs that are a % of the damage)
-- Assassin.lethal[cid]                      Vanish glyph B: {expires, multiplier} for the first spell hit after the Vanish

Assassin = {
	maxMomentum = 5,
	cloneMonster = "Assassin Clone",
	cloneCount = 2,
	cloneDuration = 12000
}

-- Buffs ----------------------------------------------------------------------------------------------------------------------
-- Each one is a condition (CONDITION_ATTRIBUTES) with the same duration as the buff, with a unique sub id.
Assassin.buffs = {
	-- passive: stackable, value multiplied by the stacks. The fist skill is what speeds up the attacks (fistSkillToDoubleAttackSpeed).
	momentum = {
		name = "Momentum", subId = 8400, duration = 6000, description = "+2% critical chance and +2 fist skill (attack speed) per stack.",
		params = {[CONDITION_PARAM_CRITICALCHANCE] = 2, [CONDITION_PARAM_SKILL_FIST] = 2}, stackable = true, maxStacks = 5, silent = true
	},
	shadow_dodge = {
		name = "Shadow Dodge", subId = 8401, duration = 1500, description = "+25% dodge.",
		params = {[CONDITION_PARAM_DODGE] = 25}, silent = true
	},
	venom_blade = {
		name = "Venom Blade", subId = 8402, duration = 8000, description = "Basic attacks deal +12% of the damage as poison.",
		params = {[CONDITION_PARAM_ONHIT_EARTH] = 12}
	},
	bloodthirst = {
		name = "Bloodthirst", subId = 8403, duration = 12000, description = "+12% life leech and +5% critical chance.",
		params = {[CONDITION_PARAM_LIFELEECH] = 12, [CONDITION_PARAM_CRITICALCHANCE] = 5}
	},
	vanish = {
		name = "Vanish", subId = 8404, duration = 4000, description = "Guaranteed critical hits.",
		params = {[CONDITION_PARAM_CRITICALCHANCE] = 100}
	},
	shadow_sprint = {
		name = "Shadow Sprint", subId = 8408, duration = 22000, description = "Strong haste, +2% dodge and +2 fist skill.",
		params = {[CONDITION_PARAM_DODGE] = 2, [CONDITION_PARAM_SKILL_FIST] = 2}
	},
	night_veil = {
		name = "Night Veil", subId = 8405, duration = 12000, description = "+25% dodge, +6 armor and +4 defense.",
		params = {[CONDITION_PARAM_DODGE] = 25, [CONDITION_PARAM_ARMOR] = 6, [CONDITION_PARAM_DEFENSE] = 4}
	},

	-- glyph versions (same name and subId as the original, so they replace it instead of stacking)
	shadow_dodge_long = {
		name = "Shadow Dodge", subId = 8401, duration = 3000, description = "+40% dodge.",
		params = {[CONDITION_PARAM_DODGE] = 40}, silent = true
	},
	bloodthirst_crimson = {
		name = "Bloodthirst", subId = 8403, duration = 12000, description = "+20% life leech and +5% critical chance.",
		params = {[CONDITION_PARAM_LIFELEECH] = 20, [CONDITION_PARAM_CRITICALCHANCE] = 5}
	},
	bloodthirst_predator = {
		name = "Bloodthirst", subId = 8403, duration = 15000, description = "+12% life leech, +15% critical chance and +10% physical damage.",
		params = {[CONDITION_PARAM_LIFELEECH] = 12, [CONDITION_PARAM_CRITICALCHANCE] = 15, [CONDITION_PARAM_ELEMENTAL_AMP_PHYSICAL] = 10}
	},
	night_veil_swift = {
		name = "Night Veil", subId = 8405, duration = 15000, description = "+25% dodge, +6 armor and +4 defense.",
		params = {[CONDITION_PARAM_DODGE] = 25, [CONDITION_PARAM_ARMOR] = 6, [CONDITION_PARAM_DEFENSE] = 4}
	},
	-- Backstab glyph A
	assassins_prey = {
		name = "Assassin's Prey", subId = 8406, duration = 6000, description = "+15% critical chance.",
		params = {[CONDITION_PARAM_CRITICALCHANCE] = 15}
	}
}

-- glyph (with the nodes of the skill tree) of the last Assassin spell each player cast, and the Momentum stacks he had when casting it.
-- Assassin.glyph() stores it; Assassin.multiplier / cast / strike / duration read the generic fields of the tree from it
-- (data/lib/403-trees-assassin.lua)
local cast = {}

function Assassin.glyph(cid, name)
	local glyph = Glyphs.get(cid, "assassin/" .. name)
	cast[cid] = {name = name, glyph = glyph, stacks = Assassin.stacks(cid)}
	return glyph
end

local function current(cid)
	local entry = cast[cid]
	return entry and entry.glyph
end

-- real duration of a buff of the spell being cast: "lengthen" (tree) makes it longer. Never the Momentum.
function Assassin.duration(cid, key)
	local def = Assassin.buffs[key]
	local glyph = (key ~= "momentum") and current(cid)
	return math.floor(def.duration * ((glyph and glyph.lengthen) or 1))
end

-- Vanish glyph B (Lethal Shadow): the first spell hit after the Vanish deals more damage
Assassin.lethal = {}

function Assassin.addBuff(cid, key)
	local def = Assassin.buffs[key]
	if(not def or not isPlayer(cid)) then
		return false
	end

	local duration = Assassin.duration(cid, key)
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

-- Damage ---------------------------------------------------------------------------------------------------------------------

local function swordAttack(cid, slot)
	local item = getPlayerSlotItem(cid, slot)
	if(not item or item.uid == 0 or item.itemid == 0) then
		return nil
	end

	local info = getItemInfo(item.itemid)
	if(not info or info.weaponType ~= WEAPON_SWORD) then
		return nil
	end

	return (info.attack or 0) + (info.extraAttack or 0)
end

function Assassin.isDual(cid)
	return swordAttack(cid, CONST_SLOT_LEFT) ~= nil and swordAttack(cid, CONST_SLOT_RIGHT) ~= nil
end

function Assassin.power(cid)
	local left, right = swordAttack(cid, CONST_SLOT_LEFT), swordAttack(cid, CONST_SLOT_RIGHT)
	local attack = 0
	if(left and right) then
		attack = (left + right) / 2
	else
		attack = left or right or 0
	end

	return getPlayerSkillLevel(cid, SKILL_SWORD) + attack
end

function Assassin.values(cid, fmin, fmax)
	local power, base = Assassin.power(cid), getPlayerLevel(cid) / 5
	local mult = (SpellBalance and SpellBalance.classDamage(cid)) or 1 -- balance of the class (data/lib/402-spell-balance.lua)
	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

local function cancel(cid, text)
	doPlayerSendCancel(cid, text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return nil
end

function Assassin.target(cid, maxDistance)
	local target = getCreatureTarget(cid)
	if(target == 0 or target == cid or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return cancel(cid, "You need a target.")
	end

	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	if(from.z ~= to.z or getDistanceBetween(from, to) > maxDistance) then
		return cancel(cid, "Your target is too far away.")
	end

	return target
end

function Assassin.average(cid, fmin, fmax)
	local min, max = Assassin.values(cid, fmin, fmax)
	return (min + max) / 2
end

function Assassin.enemiesAround(cid, pos, radius, except)
	local list = {}
	for _, tid in ipairs(getSpectators(pos, radius, radius, false) or {}) do
		if(tid ~= except and Glyphs.isEnemy(cid, tid)) then
			table.insert(list, tid)
		end
	end

	return list
end

function Assassin.hit(cid, target, fmin, fmax, combatType, effect, multiplier)
	if(not isCreature(cid) or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return false
	end

	local min, max = Assassin.values(cid, fmin, fmax)
	multiplier = (multiplier or 1) * Assassin.multiplier(cid, target)
	local lethal = Assassin.lethal[cid]
	if(lethal) then
		Assassin.lethal[cid] = nil
		if(os.time() <= lethal.expires) then
			multiplier = multiplier * lethal.multiplier
		end
	end

	min, max = math.floor(min * multiplier), math.floor(max * multiplier)
	doTargetCombatHealth(cid, target, combatType or COMBAT_PHYSICALDAMAGE, -min, -max, effect or CONST_ME_NONE)
	return true
end

-- Backstab: behind = the player is on the opposite side of the direction the target looks to. Shadow Step registers the target in
-- Assassin.stepped, so for 3 seconds after it the player counts as behind it even if the target already turned.
Assassin.stepped = {}
Assassin.stepWindow = 3

local lookVectors = {
	[NORTH] = {0, -1}, [EAST] = {1, 0}, [SOUTH] = {0, 1}, [WEST] = {-1, 0},
	[SOUTHWEST] = {-1, 1}, [SOUTHEAST] = {1, 1}, [NORTHWEST] = {-1, -1}, [NORTHEAST] = {1, -1}
}

-- sideOk (Backstab glyph B): the sides count too, only the front of the target is refused
function Assassin.isBehind(cid, target, sideOk)
	local stepped = Assassin.stepped[cid]
	if(stepped and stepped.target == target and os.time() - stepped.time <= Assassin.stepWindow) then
		return true
	end

	local look = lookVectors[getCreatureLookDirection(target)]
	if(not look) then
		return false
	end

	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	local dot = (from.x - to.x) * look[1] + (from.y - to.y) * look[2]
	return dot < 0 or (sideOk and dot == 0)
end

-- Momentum (passive) -------------------------------------------------------------------------------------------------------------

function Assassin.stacks(cid)
	return getCreatureBuffStacks(cid, "Momentum")
end

-- No vocation check: only the Assassin spells give it, and a GM (or anyone allowed to cast them) must get it too.
function Assassin.momentum(cid, amount)
	if(not isPlayer(cid)) then
		return
	end

	for i = 1, (amount or 1) do
		Assassin.addBuff(cid, "momentum")
	end

	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_BLOCKHIT)
end

function Assassin.consume(cid)
	local stacks = Assassin.stacks(cid)
	if(stacks > 0) then
		removeCreatureBuff(cid, "Momentum")
		-- tree (keep): the finisher gives back part of the stacks it spent (the damage still counts all of them)
		local glyph = current(cid)
		if(glyph and glyph.keep) then
			Assassin.momentum(cid, math.floor(stacks * glyph.keep))
		end
	end

	return stacks
end

-- Damage over time -----------------------------------------------------------------------------------------------------------------

-- Every tick of the poison / bleeding deals Assassin.dotPercent % of the damage of the hit that started it (average of the factors fmin to fmax)
Assassin.dotPercent = 12

function Assassin.dotTick(cid, fmin, fmax, multiplier)
	return math.max(1, math.floor(Assassin.average(cid, fmin, fmax) * Assassin.dotPercent / 100 * (multiplier or 1)))
end

function Assassin.poison(cid, ticks, multiplier, fmin, fmax)
	local tick = Assassin.dotTick(cid, fmin, fmax, multiplier)
	local condition = createConditionObject(CONDITION_POISON)
	setConditionParam(condition, CONDITION_PARAM_DELAYED, 1)
	addDamageCondition(condition, ticks or 8, 1000, -tick)
	return condition
end

-- target -> os.mtime() when its bleeding ends (for the nodes that hit afflicted targets harder)
Assassin.bleeding = {}

function Assassin.bleed(cid, target, ticks, perTick)
	Assassin.bleeding[target] = os.mtime() + ticks * 1000
	doTargetBleed(cid, target, perTick, ticks, 1000)
end

-- bleeding or poisoned
function Assassin.isAfflicted(target)
	local untilMs = Assassin.bleeding[target]
	if(untilMs and untilMs > os.mtime()) then
		return true
	end

	Assassin.bleeding[target] = nil
	return getCreatureCondition(target, CONDITION_POISON) and true or false
end

function Assassin.invisible(cid, ms)
	doAddCondition(cid, createConditionObject(CONDITION_INVISIBLE, ms))
end

-- Tree: generic fields -------------------------------------------------------------------------------------------------------------
-- The nodes of the skill trees (data/lib/403-trees-assassin.lua) write these fields into the glyph; every spell calls
-- Assassin.cast(cid) once per cast and Assassin.strike(cid, enemies, {fmin, fmax}) after the damage, and Assassin.hit uses the multiplier.
--   damage:  edge (x), perStack (% per Momentum stack had when casting), dual (x with two swords), ambush (x from behind), opener (x against
--            a target with 90%+ health), cull = {below, damage}, rot (x against a bleeding / poisoned target), surrounded = {percent, max}
--   marks:   mark = {percent, duration}   MARK: the target takes +percent% from YOUR hits for `duration` ms
--   on hit:  bleedOn = {percent, ticks}   poisonOn = {percent, ticks}   (% of the average damage of the spell)   slowAll   stunAll
--   mana:    refund (% of the mana cost back)   manaHit = {percent, targets} (% of the max mana per enemy hit)   sede = {percent, targets}
--   cast:    momentumGain, mend (% of the max health), dodgeBuff = {percent, duration}, edgeBuff = {critical, amp, duration},
--            cloakCast (ms invisible), hasteCast (ms), lengthen (x duration of the buffs), keep (% of the stacks a finisher gives back)
--   kills:   slain = {momentum, haste, mana, invisible}
Assassin.marks = {}

function Assassin.multiplier(cid, target)
	local multiplier = 1
	local entry = cast[cid]
	local glyph = entry and entry.glyph
	if(glyph) then
		multiplier = glyph.edge or 1
		if(glyph.dual and Assassin.isDual(cid)) then
			multiplier = multiplier * glyph.dual
		end

		if(glyph.perStack and entry.stacks > 0) then
			multiplier = multiplier * (1 + glyph.perStack / 100 * entry.stacks)
		end

		if(glyph.surrounded) then
			local around = #Assassin.enemiesAround(cid, getCreaturePosition(cid), 2)
			multiplier = multiplier * (1 + glyph.surrounded.percent / 100 * math.min(around, glyph.surrounded.max))
		end

		if(target and isCreature(target)) then
			local maxHealth = getCreatureMaxHealth(target)
			if(glyph.ambush and Assassin.isBehind(cid, target, true)) then
				multiplier = multiplier * glyph.ambush
			end

			if(glyph.opener and maxHealth > 0 and getCreatureHealth(target) * 100 >= maxHealth * 90) then
				multiplier = multiplier * glyph.opener
			end

			if(glyph.cull and maxHealth > 0 and getCreatureHealth(target) * 100 <= maxHealth * glyph.cull.below) then
				multiplier = multiplier * glyph.cull.damage
			end

			if(glyph.rot and Assassin.isAfflicted(target)) then
				multiplier = multiplier * glyph.rot
			end
		end
	end

	-- the mark does not depend on the spell: it is on the target
	local mark = target and Assassin.marks[target]
	if(mark) then
		if(mark.owner == cid and mark.untilMs > os.mtime()) then
			multiplier = multiplier * (1 + mark.percent / 100)
		elseif(mark.untilMs <= os.mtime()) then
			Assassin.marks[target] = nil
		end
	end

	return multiplier
end

-- mana costs of the spells (mana in spells.xml): the tree gives part back
Assassin.costs = {
	["quick slash"] = 14, ["shadow step"] = 30, ["twin fang"] = 40, ["venom edge"] = 35, ["bleeding cut"] = 45, ["backstab"] = 90,
	["smoke bomb"] = 60, ["blade dance"] = 70, ["bloodthirst"] = 80, ["execute"] = 120, ["deathblow"] = 130, ["vanish"] = 150,
	["thousand cuts"] = 300, ["death mark"] = 280, ["phantom clones"] = 400, ["night veil"] = 200
}

-- The mana (and the health) the tree gives back come 400 ms after the cast: the cost of the spell is taken after the script.
local settling = {}

local function settle(cid)
	local pending = settling[cid]
	settling[cid] = nil
	if(not pending or not isPlayer(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	local mana = math.floor(pending.mana + getCreatureMaxMana(cid) * pending.manaPercent / 100)
	if(mana > 0) then
		doPlayerAddMana(cid, mana)
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
	end

	local heal = math.floor(getCreatureMaxHealth(cid) * pending.heal / 100)
	if(heal > 0) then
		doCreatureAddHealth(cid, heal)
	end
end

-- mana: flat; manaPercent / heal: % of the maximum
function Assassin.settle(cid, mana, manaPercent, heal)
	local pending = settling[cid]
	if(not pending) then
		pending = {mana = 0, manaPercent = 0, heal = 0}
		settling[cid] = pending
		addEvent(settle, 400, cid)
	end

	pending.mana = pending.mana + (mana or 0)
	pending.manaPercent = pending.manaPercent + (manaPercent or 0)
	pending.heal = pending.heal + (heal or 0)
end

-- Once per cast, before Assassin.momentum: effects on the caster.
function Assassin.cast(cid)
	local entry = cast[cid]
	local glyph = entry and entry.glyph
	if(not glyph) then
		return
	end

	if(glyph.refund or glyph.mend) then
		Assassin.settle(cid, (Assassin.costs[entry.name] or 0) * math.min(100, glyph.refund or 0) / 100, 0, glyph.mend or 0)
	end

	if(glyph.momentumGain) then
		Assassin.momentum(cid, glyph.momentumGain)
	end

	if(glyph.dodgeBuff) then
		Glyphs.statBuff(cid, {
			name = "Evasion", duration = glyph.dodgeBuff.duration, subId = 8409, effect = CONST_ME_MAGIC_BLUE,
			description = "+" .. glyph.dodgeBuff.percent .. "% dodge.", params = {[CONDITION_PARAM_DODGE] = glyph.dodgeBuff.percent}
		})
	end

	if(glyph.edgeBuff) then
		local params = {[CONDITION_PARAM_CRITICALCHANCE] = glyph.edgeBuff.critical}
		if(glyph.edgeBuff.amp > 0) then
			params[CONDITION_PARAM_ELEMENTAL_AMP_PHYSICAL] = glyph.edgeBuff.amp
		end

		Glyphs.statBuff(cid, {
			name = "Killer's Edge", duration = glyph.edgeBuff.duration, subId = 8410, effect = CONST_ME_MAGIC_RED,
			description = "+" .. glyph.edgeBuff.critical .. "% critical chance and +" .. glyph.edgeBuff.amp .. "% physical damage.", params = params
		})
	end

	if(glyph.cloakCast) then
		Assassin.invisible(cid, glyph.cloakCast)
	end

	if(glyph.hasteCast) then
		Glyphs.haste(cid, glyph.hasteCast)
	end
end

-- After the damage, with the enemies hit (list taken BEFORE the damage: a creature that died is not a creature anymore).
-- `factors` = {fmin, fmax} of the spell (the damage-based nodes: bleedOn, poisonOn).
function Assassin.strike(cid, targets, factors)
	local glyph = current(cid)
	if(not glyph or not isCreature(cid)) then
		return
	end

	local average = factors and Assassin.average(cid, factors[1], factors[2]) or 0
	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		else
			if(glyph.mark) then
				Assassin.marks[tid] = {owner = cid, percent = glyph.mark.percent, untilMs = os.mtime() + glyph.mark.duration}
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MORTAREA)
			end

			if(glyph.bleedOn and average > 0) then
				Assassin.bleed(cid, tid, glyph.bleedOn.ticks, math.max(1, math.floor(average * glyph.bleedOn.percent / 100)))
			end

			if(glyph.poisonOn and average > 0) then
				Glyphs.poison(cid, tid, average * glyph.poisonOn.percent / 100, glyph.poisonOn.ticks, 1000)
			end

			if(glyph.slowAll and Glyphs.paralyze(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Glyphs.paralyze(cid, tid, 0.95, glyph.stunAll.ms)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end
		end
	end

	if(hits > 0 and glyph.manaHit) then
		Assassin.settle(cid, 0, glyph.manaHit.percent * math.min(hits, glyph.manaHit.targets), 0)
	end

	if(hits > 0 and glyph.sede) then
		Assassin.settle(cid, 0, 0, glyph.sede.percent * math.min(hits, glyph.sede.targets))
	end

	if(killed > 0 and glyph.slain) then
		if(glyph.slain.momentum) then
			Assassin.momentum(cid, math.min(killed * glyph.slain.momentum, Assassin.maxMomentum))
		end

		if(glyph.slain.haste) then
			Glyphs.haste(cid, glyph.slain.haste)
		end

		if(glyph.slain.invisible) then
			Assassin.invisible(cid, glyph.slain.invisible)
		end

		if(glyph.slain.mana) then
			Assassin.settle(cid, 0, glyph.slain.mana * math.min(killed, 3), 0)
		end
	end
end

-- Phantom Clones -------------------------------------------------------------------------------------------------------------------

function Assassin.expire(clone)
	if(isCreature(clone)) then
		doSendMagicEffect(getCreaturePosition(clone), CONST_ME_SMOKE)
		doRemoveCreature(clone)
	end
end

-- Raises Assassin.cloneCount clones next to the player (own outfit, no summon slot) for Assassin.cloneDuration ms.
-- The glyphs change the count and the duration; challenge = radius: the clones challenge the monsters within that many sqm.
function Assassin.clones(cid, count, duration, challenge)
	local from = getCreaturePosition(cid)
	local raised = {}
	for i = 1, (count or Assassin.cloneCount) do
		local pos = getClosestFreeTile(cid, from, false, true)
		local clone = pos and doCreateMonster(Assassin.cloneMonster, pos, true, true)
		if(clone) then
			table.insert(raised, clone)
		end
	end

	if(#raised == 0) then
		cancel(cid, "There is no room for the clones.")
		return false
	end

	local level = getPlayerLevel(cid)
	local speed = getCreatureSpeed(cid)
	for _, clone in ipairs(raised) do
		doConvinceCreature(cid, clone)
		local hp = 150 + level * 3
		setCreatureMaxHealth(clone, hp)
		doCreatureAddHealth(clone, hp)
		doCreatureChangeOutfit(clone, getCreatureOutfit(cid))

		local delta = speed - getCreatureSpeed(clone)
		if(delta ~= 0) then
			doChangeSpeed(clone, delta)
		end

		Assassin.fx("assassin_clone", clone)
		addEvent(Assassin.expire, duration or Assassin.cloneDuration, clone)
	end

	if(challenge) then
		for index, tid in ipairs(Assassin.enemiesAround(cid, from, challenge)) do
			doChallengeCreature(raised[(index - 1) % #raised + 1], tid)
		end
	end

	return true
end

-- damage of a clone: same formula as the owner, credited to the clone (its damage is credited to the owner by the source)
function Assassin.cloneHit(clone, target, fmin, fmax, effect)
	local owner = getCreatureMaster(clone)
	if(not owner or owner == 0 or not isPlayer(owner) or not isCreature(target)) then
		return false
	end

	local min, max = Assassin.values(owner, fmin, fmax)
	doTargetCombatHealth(clone, target, COMBAT_PHYSICALDAMAGE, -min, -max, effect or CONST_ME_NONE)
	return true
end

-- VFX profiles ---------------------------------------------------------------------------------------------------------------------
-- Palette: black/purple (shadow), red (blood), green (poison). Short and small effects: the Assassin acts fast.
-- Registered with VFX.register (data/lib/360-vfx.lua); played with Assassin.fx so a bad option never breaks a spell.

function Assassin.fx(name, target, options)
	local ok = pcall(VFX.play, name, target, options)
	return ok
end

-- quick cut: blood hit and a short line of block hits in the direction of the blow
VFX.register("assassin_slash", function(target, o)
	local pos = VFX.resolvePosition(target)
	if(not pos) then
		return false
	end

	doSendMagicEffect(pos, CONST_ME_HITAREA)
	return VFX.Line(target, CONST_ME_BLOCKHIT, {to = o.to, direction = o.direction, length = 2, interval = 60})
end)

-- backstab: two stabs at the same time, from both sides of the assassin into the back of the target (o.from = attacker).
-- At the same moment blood splatters on random sqm around the target; each one leaves a puddle on that same sqm
-- (BloodMage.makePuddle, so it vanishes by itself; sprites 2016 and 2025 are not used)
Assassin.backstabFx = {radius = 2, splatters = 9, puddleItems = {2019, 2028}}

local function sign(n)
	return n > 0 and 1 or (n < 0 and -1 or 0)
end

local function splat(at, items)
	doSendMagicEffect(at, CONST_ME_DRAWBLOOD)
	if(BloodMage and BloodMage.makePuddle) then
		pcall(BloodMage.makePuddle, at, "pool", items)
	end
end

VFX.register("assassin_backstab", function(target, o)
	local pos = VFX.resolvePosition(target)
	if(not pos) then
		return false
	end

	local cfg = Assassin.backstabFx
	local from = o.from or pos
	local dx, dy = sign(pos.x - from.x), sign(pos.y - from.y)
	if(dx == 0 and dy == 0) then
		dy = 1
	end

	-- both knives start in the sqm at each side of the assassin (perpendicular to the direction of the blow) and hit the back at once
	for _, side in ipairs({{-dy, dx}, {dy, -dx}}) do
		local start = {x = from.x + side[1], y = from.y + side[2], z = from.z}
		doSendDistanceShoot(start, pos, CONST_ANI_THROWINGKNIFE)
	end
	doSendMagicEffect(pos, CONST_ME_BLOODYSTEPS)

	-- blood: every splatter (and puddle) appears at once, at the moment of the damage
	for i = 1, cfg.splatters do
		local at = {x = pos.x + math.random(-cfg.radius, cfg.radius), y = pos.y + math.random(-cfg.radius, cfg.radius), z = pos.z}
		if(not (at.x == pos.x and at.y == pos.y) and getTileInfo(at) ~= false) then
			splat(at, cfg.puddleItems)
		end
	end

	return true
end)

-- shadow step: o.from = where the assassin was, target = destination
VFX.register("assassin_step", function(target, o)
	return VFX.Teleport(o.from, target, {ani = CONST_ANI_DEATH, height = 2, travel = 200, outEffect = CONST_ME_SMOKE, inEffect = CONST_ME_SMOKE})
end)

-- twin fang: two knives crossing the target (o.from = attacker)
VFX.register("assassin_twin", function(target, o)
	local to = VFX.resolvePosition(target)
	if(not to or not o.from) then
		return false
	end

	VFX.Beam(o.from, to, CONST_ANI_THROWINGKNIFE, {mode = "bolt", effect = CONST_ME_DRAWBLOOD})
	return VFX.Beam(o.from, to, CONST_ANI_THROWINGKNIFE, {mode = "bolt", effect = CONST_ME_DRAWBLOOD, delay = 120})
end)

VFX.register("assassin_poison", function(target, o)
	VFX.Pulse(target, CONST_ME_HITBYPOISON, {times = 4, interval = 500})
	return VFX.Helix(target, CONST_ANI_POISON, {radius = 1, height = 2, turns = 1, points = 8, duration = 800, strands = 1})
end)

-- one pulse per tick of the bleeding
VFX.register("assassin_blood", function(target, o)
	return VFX.Pulse(target, CONST_ME_DRAWBLOOD, {times = o.times or 6, interval = 1000, follow = true})
end)

VFX.register("assassin_smoke", function(target, o)
	VFX.Explosion(target, CONST_ANI_SMALLSTONE, {radius = 2, points = 8})
	VFX.Wave(target, CONST_ME_SMOKE, {radius = 2, interval = 120})
	doSendMagicEffect(VFX.resolvePosition(target), CONST_ME_BIGCLOUDS)
	return true
end)

VFX.register("assassin_dance", function(target, o)
	VFX.Circle(target, CONST_ANI_THROWINGKNIFE, {radius = 1, points = 8, spin = true, duration = 350})
	return VFX.Star(target, CONST_ME_BLOCKHIT, {size = 1})
end)

VFX.register("assassin_bloodthirst", function(target, o)
	VFX.Buff(target, {type = "attack", radius = 1, height = 2, duration = 1000})
	return VFX.Ring(target, CONST_ME_DRAWBLOOD, {radius = 1, times = 1})
end)

-- execute: o.from = attacker. A short warning on the target and a knife that falls on it
VFX.register("assassin_execute", function(target, o)
	VFX.Warning(target, {radius = 0, warnTime = 400, blink = 200, impact = "none"})
	return VFX.Comet(target, CONST_ANI_THROWINGKNIFE, {span = 5, rise = 3, flightTime = 350, effect = CONST_ME_EXPLOSIONHIT, delay = 400})
end)

VFX.register("assassin_vanish", function(target, o)
	return VFX.Implosion(target, CONST_ANI_DEATH, {radius = 3, points = 8, flightTime = 250, effect = CONST_ME_SMOKE})
end)

-- thousand cuts: o.from = attacker
VFX.register("assassin_cuts", function(target, o)
	local to = VFX.resolvePosition(target)
	if(not to) then
		return false
	end

	VFX.Barrage(target, CONST_ANI_THROWINGKNIFE, {rays = 9, spread = 120, range = 2, waves = 4, interval = 90, to = o.from})
	return VFX.Pulse(target, CONST_ME_DRAWBLOOD, {times = 8, interval = 300, follow = true})
end)

VFX.register("assassin_mark", function(target, o)
	return VFX.Orbit(target, CONST_ANI_DEATH, {radius = 1, points = 6, duration = o.duration or 6000, step = 200})
end)

VFX.register("assassin_mark_blast", function(target, o)
	return VFX.Death(target, {radius = 2})
end)

VFX.register("assassin_clone", function(target, o)
	return VFX.Summon(target, {ani = CONST_ANI_DEATH, radius = 2, points = 8, flightTime = 250, effect = CONST_ME_PURPLEENERGY, waveEffect = false})
end)

VFX.register("assassin_veil", function(target, o)
	VFX.Buff(target, {type = "defense", radius = 1, height = 2, duration = 1000})
	return VFX.Ring(target, CONST_ME_SMOKE, {radius = 1, times = 3, interval = 400, follow = true})
end)

-- Venom Ring: green poison spiral and ring around the assassin
VFX.register("assassin_venom_ring", function(target, o)
	VFX.Spiral(target, CONST_ANI_POISON, {radius = 1, turns = 1, points = 12, duration = 400})
	return VFX.Ring(target, CONST_ME_HITBYPOISON, {radius = 1, times = 1, delay = 200})
end)

-- Umbral Sweep: dark burst spreading around the assassin (same area as exori mas)
VFX.register("assassin_umbra", function(target, o)
	VFX.Ring(target, CONST_ME_MORTAREA, {radius = 3, follow = false})
	return VFX.Ring(target, CONST_ME_SMOKE, {radius = 2, follow = false, delay = 80})
end)
