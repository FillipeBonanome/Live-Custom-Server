-- Energy Wave: uses the area engine (data/lib/403-wave.lua). Glyph A (push) and glyph B (siphon) and the spell tree nodes
-- (data/lib/403-wave-trees.lua) are explained there.
local spell = AreaSpell.new({
	key = "attack/energy wave", element = COMBAT_ENERGYDAMAGE, effect = CONST_ME_ENERGYAREA, animation = CONST_ANI_ENERGY,
	formula = {minl = 5, maxl = 5, minm = 4.5, maxm = 9},
	areas = {default = {AREA_SQUAREWAVE5, AREADIAGONAL_SQUAREWAVE5}},
	dotField = "dot", dotType = CONDITION_ENERGY, afflicted = CONDITION_ENERGY
})

function onCastSpell(cid, var)
	-- not "return spell.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = spell.cast(cid, var)
	return ret
end
