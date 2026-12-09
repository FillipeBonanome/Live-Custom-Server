-- Glyphs (data/lib/403-glyphs.lua) and spell tree (data/lib/403-spelltree.lua): Glyphs.get returns the glyph fields plus the fields of the nodes.
--   glyph.damage is applied by SpellBalance, glyph.push = {chance = %} pushes the target 1 sqm away from the caster (data/lib/404-push.lua)
--   glyph.area = "plus" hits the target and its 4 neighbours
--   glyph.ember = {percent, ticks, interval}   the target burns for `percent`% of the hit
--   glyph.resist = {percent, duration}         lowers the fire resistance of the monster (before the hit)
--   glyph.onKill = {haste}                     haste (ms) when the hit kills the target
--   glyph.execute = {below, damage}            `damage` times more against a target with `below`% of its health or less
--   glyph.burnBonus = {percent}                +percent% damage against a target that is burning
--   glyph.pushBurn = {percent}                 +percent% damage when the target is burning and gets pushed
--   glyph.spread = true                        with ember, every creature hit by the cross burns too
--   glyph.wide = true                          the arms of the cross reach 2 sqm (Wide Cross)
--   glyph.firestorm = {percent, pulses, interval}   the cross stays on fire: `pulses` hits of `percent`% of the damage, `interval` ms apart
--   glyph.pyre = {percent, max, duration}      Pyre Mark: each cast on the same target within `duration` s adds `percent`% damage, up to `max` stacks
local KEY = "attack/flame strike"

local AREAS = {
	plus = createCombatArea({
		{0, 1, 0},
		{1, 3, 1},
		{0, 1, 0}
	}),
	wide = createCombatArea({
		{0, 0, 1, 0, 0},
		{0, 0, 1, 0, 0},
		{1, 1, 3, 1, 1},
		{0, 0, 1, 0, 0},
		{0, 0, 1, 0, 0}
	})
}

-- the damage the !spell window shows (the formula is not written in this script)
if(SpellInfo and SpellInfo.register) then
	SpellInfo.register(KEY, COMBAT_FIREDAMAGE, function(cid)
		local level, magic = getPlayerLevel(cid), getPlayerMagLevel(cid)
		return level / 5 + magic * 1.4 + 10, level / 5 + magic * 2.1 + 20
	end)
end

local rolls = {} -- caster -> damage rolled by the callback (already multiplied by the scale of the cast)
local marks = {} -- caster -> {target, stacks, expires} of Pyre Mark
local combats = {}

-- same formula as before (setCombatFormula(-1, -10, -1, -20, 5, 5, 1.4, 2.1)); it is rolled here only when a node needs to know the hit
local function build(area, scale)
	local combat = createCombatObject()
	setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_FIREDAMAGE)
	setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_FIREATTACK)
	setCombatParam(combat, COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_FIRE)
	Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, function(cid, level, maglevel)
		local min = -(level / 5 + maglevel * 1.4) - 10
		local max = -(level / 5 + maglevel * 2.1) - 20

		local glyph = Glyphs.get(cid, KEY)
		if(glyph and (glyph.ember or glyph.firestorm)) then
			local value = math.random(math.floor(math.min(min, max)), math.floor(math.max(min, max))) * scale
			rolls[cid] = value
			return value, value
		end

		return min * scale, max * scale
	end)

	if(AREAS[area]) then
		setCombatArea(combat, AREAS[area])
	end

	return combat
end

-- one combat per area and damage scale (the scales come from a few combinations of nodes, so there are only a handful)
local function getCombat(area, scale)
	local name = area .. ":" .. string.format("%.4f", scale)
	if(not combats[name]) then
		combats[name] = build(area, scale)
	end

	return combats[name]
end

local function burn(cid, target, dealt, ember)
	if(isCreature(target) and getCreatureHealth(target) > 0 and Glyphs.isEnemy(cid, target)) then
		Glyphs.dot(cid, target, CONDITION_FIRE, math.max(1, math.floor(dealt * ember.percent / 100)), ember.ticks, ember.interval)
	end
end

-- Firestorm: the tiles of the cross keep burning (pulse after pulse, always on the same tiles)
local function pulse(cid, pos, area, damage, left, interval)
	if(left <= 0 or not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	doAreaCombatHealth(cid, COMBAT_FIREDAMAGE, pos, AREAS[area], -damage, -damage, CONST_ME_HITBYFIRE)
	addEvent(pulse, interval, cid, pos, area, damage, left - 1, interval)
end

-- Pyre Mark: stacks of the current mark on this target (0 when it is a new target or the mark expired)
local function pyreStacks(cid, target, pyre)
	local mark = marks[cid]
	if(mark and mark.target == target and os.time() < mark.expires) then
		return mark.stacks
	end

	return 0
end

function onCastSpell(cid, var)
	local glyph = Glyphs.get(cid, KEY)
	local plus = glyph and glyph.area == "plus"
	local area = plus and (glyph.wide and "wide" or "plus") or "single"
	if(not glyph) then
		return doCombat(cid, getCombat("single", 1), var)
	end

	local target = Glyphs.aimed(var)
	local scale, willPush, stacks = 1, false, 0
	if(target > 0 and isCreature(target)) then
		local burning = getCreatureCondition(target, CONDITION_FIRE)
		if(glyph.resist) then
			Glyphs.reduceResistance(target, COMBAT_FIREDAMAGE, glyph.resist.percent, glyph.resist.duration)
		end

		if(glyph.execute and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * glyph.execute.below) then
			scale = scale * glyph.execute.damage
		end

		if(burning and glyph.burnBonus) then
			scale = scale * (1 + glyph.burnBonus.percent / 100)
		end

		if(glyph.pyre) then
			stacks = pyreStacks(cid, target, glyph.pyre)
			scale = scale * (1 + glyph.pyre.percent * stacks / 100)
		end

		-- the push is decided before the hit, so the node that rewards a pushed burning target can raise the damage
		if(glyph.push and math.random(100) <= glyph.push.chance) then
			willPush = true
			if(burning and glyph.pushBurn) then
				scale = scale * (1 + glyph.pushBurn.percent / 100)
			end
		end
	end

	local targetPos = target > 0 and isCreature(target) and getCreaturePosition(target) -- taken now: a target that dies stops existing

	rolls[cid] = nil
	local ret = doCombat(cid, getCombat(area, scale), var)
	local value = rolls[cid]
	rolls[cid] = nil

	if(not ret or not targetPos) then
		return ret
	end
	local dealt = value and math.abs(SpellBalance and SpellBalance.scale(cid, KEY, value) or value)

	if(glyph.pyre) then
		marks[cid] = {target = target, stacks = math.min(glyph.pyre.max, stacks + 1), expires = os.time() + glyph.pyre.duration}
		if(marks[cid].stacks > 1 and isCreature(target)) then
			doSendAnimatedText(targetPos, "x" .. marks[cid].stacks, TEXTCOLOR_ORANGE)
		end
	end

	if(glyph.ember and dealt) then
		burn(cid, target, dealt, glyph.ember)

		if(glyph.spread and plus) then
			local arm = glyph.wide and 2 or 1
			for _, tid in ipairs(getSpectators(targetPos, arm, arm, false) or {}) do
				local pos = getCreaturePosition(tid)
				local dx, dy = math.abs(pos.x - targetPos.x), math.abs(pos.y - targetPos.y)
				if(tid ~= target and (dx == 0 or dy == 0) and dx + dy <= arm) then
					burn(cid, tid, dealt, glyph.ember)
				end
			end
		end
	end

	if(glyph.firestorm and plus and dealt) then
		local fs = glyph.firestorm
		local fixed = {x = targetPos.x, y = targetPos.y, z = targetPos.z}
		addEvent(pulse, fs.interval, cid, fixed, area, math.max(1, math.floor(dealt * fs.percent / 100)), fs.pulses, fs.interval)
	end

	-- a target that was killed no longer exists (or is at 0 health)
	if(glyph.onKill and (not isCreature(target) or getCreatureHealth(target) <= 0)) then
		Glyphs.haste(cid, glyph.onKill.haste)
	end

	if(willPush and isCreature(target) and getCreatureHealth(target) > 0) then
		Push.away(cid, target, 100)
	end

	return ret
end
