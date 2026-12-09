-- Crashing Surge: a wave in a line of 6 sqm in front of you: drown damage level/5 + magic level x 0.5 to 0.8, pushes the enemies 2 sqm away
-- and adds 1 stack of Drowning. Bosses take the damage but are not pushed.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.mighty = {push}   pushes `push` sqm
--   glyph.long = {length}   the line is `length` sqm long
local config = {length = 6, damage = {0.5, 0.8}, push = 2}

function onCastSpell(cid, var)
	local glyph = Hydromancer.glyph(cid, "crashing surge")
	local length = (glyph and glyph.long and glyph.long.length) or config.length
	local push = (glyph and glyph.mighty and glyph.mighty.push) or config.push
	local tiles = Hydromancer.line(cid, length)
	if(#tiles == 0) then
		return Hydromancer.cancel(cid, "There is no room.")
	end

	Hydromancer.cast(cid, "crashing surge") -- skill tree (data/lib/403-hydromancer.lua)
	Hydromancer.effectOn(tiles, CONST_ME_WATERSPLASH)
	local from = getCreaturePosition(cid)
	local enemies = Hydromancer.enemiesOn(cid, tiles, from, length + 1)
	for _, tid in ipairs(enemies) do
		if(Hydromancer.hit(cid, tid, config.damage[1], config.damage[2])) then
			Hydromancer.push(cid, tid, push, from)
		end
	end

	Hydromancer.strike(cid, "crashing surge", enemies)
	return true
end
