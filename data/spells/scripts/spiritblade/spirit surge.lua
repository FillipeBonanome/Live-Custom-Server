-- Spirit Surge: your spirit surges for 8 seconds: +20% damage on everything you do and your blades strike twice as fast.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long    = {duration}   it lasts `duration` seconds
--   glyph.frenzy  = {rate}       the blades strike `rate` times as fast (instead of 2)
local config = {seconds = 8, rate = 2}

function onCastSpell(cid, var)
	local glyph = Spiritblade.glyph(cid, "spirit surge")
	local seconds = (glyph and glyph.long) and glyph.long.duration or config.seconds
	local st = Spiritblade.state(cid)
	st.surgeUntil = os.time() + seconds
	st.surgeRate = (glyph and glyph.frenzy) and glyph.frenzy.rate or config.rate
	Spiritblade.timed(cid, "Spirit Surge", seconds, "+20% damage and your blades strike faster.")
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_RED)
	return true
end
