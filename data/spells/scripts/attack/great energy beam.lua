-- Great Energy Beam: uses the area engine (data/lib/403-wave.lua). Glyph A (long, damage) and glyph B (resist) and the spell tree nodes
-- (data/lib/403-wave-trees.lua) are explained there. The variants: default (7 sqm), long (10 sqm) and the 3-wide version of each.
local AREA_BEAM10 = {
	{1}, {1}, {1}, {1}, {1}, {1}, {1}, {1}, {1}, {1},
	{3}
}

local AREADIAGONAL_BEAM10 = {
	{1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0},
	{0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0},
	{0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0},
	{0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0},
	{0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0},
	{0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0},
	{0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0},
	{0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0},
	{0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0},
	{0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0},
	{0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3}
}

local broad7, broad7Diagonal = AreaSpell.broadBeam(7)
local broad10, broad10Diagonal = AreaSpell.broadBeam(10)

local spell = AreaSpell.new({
	key = "attack/great energy beam", element = COMBAT_ENERGYDAMAGE, effect = CONST_ME_ENERGYHIT,
	formula = {minl = 5, maxl = 5, minm = 4, maxm = 7},
	areas = {
		default = {AREA_BEAM7, AREADIAGONAL_BEAM7}, long = {AREA_BEAM10, AREADIAGONAL_BEAM10},
		["default+broad"] = {broad7, broad7Diagonal}, ["long+broad"] = {broad10, broad10Diagonal}
	},
	dotField = "dot", dotType = CONDITION_ENERGY, afflicted = CONDITION_ENERGY
})

function onCastSpell(cid, var)
	-- not "return spell.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = spell.cast(cid, var)
	return ret
end
