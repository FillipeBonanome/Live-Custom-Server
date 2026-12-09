-- Undertow Wave: a cone of 4 sqm in front of you, drown damage level/5 + magic level x 0.5 to 0.8, 1 stack of Drowning on each enemy.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.deep = {length}    the cone reaches `length` sqm
--   glyph.double = {stacks}  each enemy gets `stacks` stacks
local config = {length = 4, damage = {0.5, 0.8}}

function onCastSpell(cid, var)
	local glyph = Hydromancer.glyph(cid, "undertow wave")
	local length = (glyph and glyph.deep and glyph.deep.length) or config.length
	local tiles = Hydromancer.cone(cid, length)
	if(#tiles == 0) then
		return Hydromancer.cancel(cid, "There is no room.")
	end

	Hydromancer.cast(cid, "undertow wave") -- skill tree (data/lib/403-hydromancer.lua)
	Hydromancer.effectOn(tiles, CONST_ME_WATERSPLASH)
	local enemies = Hydromancer.enemiesOn(cid, tiles, getCreaturePosition(cid), length + 1)
	Hydromancer.areaHit(cid, enemies, config.damage[1], config.damage[2], {stacks = (glyph and glyph.double and glyph.double.stacks) or 1})
	Hydromancer.strike(cid, "undertow wave", enemies)
	return true
end
