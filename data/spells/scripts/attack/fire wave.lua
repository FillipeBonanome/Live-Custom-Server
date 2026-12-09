-- Fire Wave: uses the area engine (data/lib/403-wave.lua). The fields of the glyphs and of the spell tree nodes
-- (data/lib/403-wave-trees.lua) are explained there. Glyph A (wide) is the "wide" area below, glyph B (burn) is the dot of the engine.

-- wave with one more row and a wider end than AREA_WAVE4 / AREADIAGONAL_WAVE4 (data/spells/lib/spells.lua)
local AREA_WAVE_WIDE = {
	{1, 1, 1, 1, 1, 1, 1},
	{0, 1, 1, 1, 1, 1, 0},
	{0, 1, 1, 1, 1, 1, 0},
	{0, 0, 1, 1, 1, 0, 0},
	{0, 0, 0, 3, 0, 0, 0}
}

local AREADIAGONAL_WAVE_WIDE = {
	{0, 0, 0, 0, 0, 1, 0},
	{0, 0, 0, 0, 1, 1, 0},
	{0, 0, 0, 1, 1, 1, 0},
	{0, 0, 1, 1, 1, 1, 0},
	{0, 1, 1, 1, 1, 1, 0},
	{1, 1, 1, 1, 1, 1, 0},
	{0, 0, 0, 0, 0, 0, 3}
}

local spell = AreaSpell.new({
	key = "attack/fire wave", element = COMBAT_FIREDAMAGE, effect = CONST_ME_HITBYFIRE, animation = CONST_ANI_FIRE,
	formula = {minl = 5, maxl = 5, minm = 1.2, maxm = 2},
	areas = {default = {AREA_WAVE4, AREADIAGONAL_WAVE4}, wide = {AREA_WAVE_WIDE, AREADIAGONAL_WAVE_WIDE}},
	dotField = "burn", dotType = CONDITION_FIRE, afflicted = CONDITION_FIRE
})

function onCastSpell(cid, var)
	-- not "return spell.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = spell.cast(cid, var)
	return ret
end
