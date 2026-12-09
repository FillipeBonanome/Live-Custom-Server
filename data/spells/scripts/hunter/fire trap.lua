-- Fire Trap: throws 2 traps to random free tiles within 3 sqm of you (never walls or protection zones). They arm after 1 s, last 10 s and spring when a MONSTER steps on them.
-- Burns the ground (1 sqm) for 4 s, a pulse per second. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide = {radius} bigger area; glyph.long = {pulses} more pulses
function onCastSpell(cid, var)
	Hunter.cast(cid, "fire trap") -- skill tree (data/lib/403-hunter.lua)
	return Hunter.placeTraps(cid, "fire", Hunter.glyph(cid, "fire trap")) == true
end
