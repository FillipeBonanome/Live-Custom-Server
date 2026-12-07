-- Fire Trap: puts a trap 2 sqm in front of you (1 sqm if the far tile is not free). It is armed after 1 s, lasts 60 s and springs when a MONSTER steps on it.
-- Burns the ground (1 sqm) for 4 s, a pulse per second. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide = {radius} bigger area; glyph.long = {pulses} more pulses
function onCastSpell(cid, var)
	local trap = Hunter.placeTrap(cid, "fire", Hunter.trapPosition(cid), Hunter.glyph(cid, "fire trap"))
	return trap ~= false and trap ~= nil
end
