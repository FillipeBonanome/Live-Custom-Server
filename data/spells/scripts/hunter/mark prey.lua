-- Mark Prey: marks the target for 15 s (range 7): it takes +10% damage of every element (from you, your pet and the party), your hits on it build
-- Focus and, when it dies, you recover mana. One mark at a time (Wildmaster two).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long = {seconds}   the mark lasts `seconds`
--   glyph.deep = {percent}   the prey takes `percent`% more damage instead of 10%
local config = {range = 7}

function onCastSpell(cid, var)
	local target = Hunter.target(cid, config.range)
	if(not target) then
		return false
	end

	Hunter.cast(cid, "mark prey") -- skill tree (data/lib/403-hunter.lua)
	local glyph = Hunter.glyph(cid, "mark prey")
	Hunter.mark(cid, target, glyph and glyph.long and glyph.long.seconds or Hunter.markSeconds, glyph and glyph.deep and glyph.deep.percent or Hunter.markPercent)
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_REDSTAR)
	return true
end
