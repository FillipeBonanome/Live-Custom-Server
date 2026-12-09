-- Hells Core: uses the area engine (data/lib/403-wave.lua). Glyph A (infernal legion: summon), glyph B (rain of meteors) and the spell tree
-- nodes (data/lib/403-wave-trees.lua) are explained there.
local spell = AreaSpell.new({
	key = "attack/hells core", element = COMBAT_FIREDAMAGE, effect = CONST_ME_FIREAREA,
	formula = {minl = 7, maxl = 9, minm = 11, maxm = 13},
	areas = {default = {AREA_CROSS5X5}},
	dotField = "burn", dotType = CONDITION_FIRE, afflicted = CONDITION_FIRE
})

function onCastSpell(cid, var)
	-- not "return spell.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = spell.cast(cid, var)
	return ret
end
