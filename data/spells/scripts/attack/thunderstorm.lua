-- Thunderstorm: uses the area engine (data/lib/403-wave.lua). Glyph A (small + chain) and glyph B (zone) and the spell tree nodes
-- (data/lib/403-wave-trees.lua) are explained there.
local spell = AreaSpell.new({
	key = "attack/thunderstorm", element = COMBAT_ENERGYDAMAGE, effect = CONST_ME_ENERGYHIT, animation = CONST_ANI_ENERGYBALL,
	formula = {minl = 5, maxl = 5, minm = 1.4, maxm = 2.8, minc = 40, maxc = 70},
	areas = {default = {AREA_CIRCLE3X3}, small = {AREA_CIRCLE2X2}},
	dotField = "dot", dotType = CONDITION_ENERGY, afflicted = CONDITION_ENERGY
})

function onCastSpell(cid, var)
	-- not "return spell.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = spell.cast(cid, var)
	return ret
end
