-- Swift Shot: a quick shot at your target (range 7, +2 with Eagle Eye), power x 0.9 to 1.3. Hitting a marked prey builds Focus. The spell you spam.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.twin = {mult}      a second shot 0.25 s later for `mult` of the damage
--   glyph.mark = {seconds}   a prey that is not marked gets marked for `seconds`
local config = {range = 7, damage = {0.9, 1.3}}

function onCastSpell(cid, var)
	local target = Hunter.target(cid, config.range)
	if(not target) then
		return false
	end

	Hunter.cast(cid, "swift shot") -- skill tree (data/lib/403-hunter.lua)
	local glyph = Hunter.glyph(cid, "swift shot")
	local snapshot = Hunter.current
	if(glyph and glyph.mark and not Hunter.isMarked(cid, target)) then
		Hunter.mark(cid, target, glyph.mark.seconds)
	end

	Hunter.hit(cid, target, config.damage[1], config.damage[2], {ani = CONST_ANI_ARROW, focus = true})
	if(glyph and glyph.twin) then
		addEvent(function()
			if(isPlayer(cid) and isCreature(target) and Archer.valid(cid, target)) then
				Hunter.restore(snapshot) -- skill tree: the second shot runs in an addEvent
				Hunter.hit(cid, target, config.damage[1], config.damage[2], {ani = CONST_ANI_ARROW, mult = glyph.twin.mult})
			end
		end, 250)
	end

	Hunter.strike(cid, "swift shot", {target})
	return true
end
