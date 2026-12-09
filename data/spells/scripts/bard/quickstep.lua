-- Quickstep: a light tune that gives you and the party members within 5 sqm a burst of speed (haste, 4 seconds). A haste that is already running is not replaced.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long = {duration}   the haste lasts `duration` ms
--   glyph.gust = true         it also removes the paralysis of you and the allies
local config = {duration = 4000}

function onCastSpell(cid, var)
	Bard.cast(cid, "quickstep") -- skill tree (data/lib/403-bard.lua)
	local glyph = Bard.glyph(cid, "quickstep")
	local duration = Bard.duration(cid, (glyph and glyph.long) and glyph.long.duration or config.duration) -- lengthen
	for _, tid in ipairs(Glyphs.allies(cid, Bard.radius(cid))) do
		if(glyph and glyph.gust and getCreatureCondition(tid, CONDITION_PARALYZE)) then
			doRemoveCondition(tid, CONDITION_PARALYZE)
		end

		Glyphs.haste(tid, duration)
		doSendMagicEffect(getCreaturePosition(tid), CONST_ME_SOUND_GREEN)
	end

	return true
end
