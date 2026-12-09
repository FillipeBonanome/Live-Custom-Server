-- Eagle Eye: for 20 s the Hunter spells reach 2 sqm farther (Swift Shot, Mark Prey, Impaling Shot, Hail of Bolts, Kill Shot, Tame) and you get +5% damage
-- and +8% critical chance (buff "Eagle Eye", subId 9600).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.far  = {range}      +`range` sqm instead of +2
--   glyph.keen = {critical}   +`critical`% critical chance instead of 8%
local config = {duration = 20000, amp = 5, critical = 8}

function onCastSpell(cid, var)
	Hunter.cast(cid, "eagle eye") -- skill tree (data/lib/403-hunter.lua)
	local glyph = Hunter.glyph(cid, "eagle eye")
	local st = Hunter.state(cid)
	local duration = Hunter.duration(cid, config.duration) -- lengthen
	st.eagleUntil = os.time() + duration / 1000
	st.eagleRange = glyph and glyph.far and glyph.far.range or Hunter.eagleRange
	Archer.empower(cid, "Eagle Eye", 9600, config.amp + ((glyph and glyph.eagleAmp) or 0), glyph and glyph.keen and glyph.keen.critical or config.critical, duration)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	return true
end
