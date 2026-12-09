-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.push   = {chance, range}   every enemy within `range` sqm of the caster is pushed 1 sqm away (data/lib/404-push.lua)
--   glyph.longer = {duration}        the speed lasts `duration` ms instead of 5000
local KEY = "support/charge"

local function build(duration)
	local combat = createCombatObject()
	setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_MAGIC_BLUE)
	setCombatParam(combat, COMBAT_PARAM_AGGRESSIVE, false)

	local condition = createConditionObject(CONDITION_HASTE)
	setConditionParam(condition, CONDITION_PARAM_TICKS, duration)
	setConditionFormula(condition, 0.9, -81, 0.9, -81)
	setCombatCondition(combat, condition)
	return combat
end

local combat = build(5000)
-- the speed of glyph B (the nodes of the tree make it longer): one combat for each duration
local combats = {}
local function combatFor(duration)
	if(not combats[duration]) then
		combats[duration] = build(duration)
	end

	return combats[duration]
end

function onCastSpell(cid, var)
	local glyph = Glyphs.get(cid, KEY)
	if(not glyph) then
		return doCombat(cid, combat, var)
	end

	Knight.cast(cid, KEY)

	-- the enemies are pushed first, so the way is clear when the speed starts
	local from, range = getCreaturePosition(cid), glyph.push and glyph.push.range or 1
	local list = Knight.enemiesAround(cid, from, range)
	if(glyph.push) then
		Glyphs.pushAll(cid, list, glyph.push.chance)
	end

	-- the nodes of the tree that hit the enemies next to you
	Knight.strike(cid, KEY, list)

	return doCombat(cid, glyph.longer and combatFor(glyph.longer.duration) or combat, var)
end
