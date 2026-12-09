-- Energy Beam: uses the area engine (data/lib/403-wave.lua). The fields of the glyphs (damage, haste) and of the spell tree nodes
-- (data/lib/403-wave-trees.lua) are explained there.
local spell = AreaSpell.new({
	key = "attack/energy beam", element = COMBAT_ENERGYDAMAGE, effect = CONST_ME_ENERGYHIT,
	formula = {minl = 5, maxl = 5, minm = 2.5, maxm = 4},
	areas = {default = {AREA_BEAM5, AREADIAGONAL_BEAM5}, reach = {AREA_BEAM7, AREADIAGONAL_BEAM7}},
	dotField = "dot", dotType = CONDITION_ENERGY, afflicted = CONDITION_ENERGY
})

function onCastSpell(cid, var)
	-- not "return spell.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = spell.cast(cid, var)
	return ret
end
