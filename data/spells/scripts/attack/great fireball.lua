-- Great Fireball: uses the area engine (data/lib/403-wave.lua). Glyph A (small, damage) and glyph B (burnBonus) and the spell tree nodes
-- (data/lib/403-wave-trees.lua) are explained there.
local spell = AreaSpell.new({
	key = "attack/great fireball", element = COMBAT_FIREDAMAGE, effect = CONST_ME_HITBYFIRE, animation = CONST_ANI_FIRE,
	formula = {minl = 5, maxl = 5, minm = 1.4, maxm = 2.8, minc = 40, maxc = 70},
	areas = {default = {AREA_CIRCLE3X3}, small = {AREA_CIRCLE2X2}},
	dotField = "burn", dotType = CONDITION_FIRE, afflicted = CONDITION_FIRE
})

function onCastSpell(cid, var)
	-- not "return spell.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = spell.cast(cid, var)
	return ret
end
