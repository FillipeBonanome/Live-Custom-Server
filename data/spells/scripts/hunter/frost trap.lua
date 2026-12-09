-- Frost Trap: throws 2 traps to random free tiles within 3 sqm of you (never walls or protection zones). They arm after 1 s, last 10 s and spring when a MONSTER steps on them.
-- Ice damage in 1 sqm and a 50% slow for 5 s. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.deep = {radius} bigger area; glyph.brittle = {percent} the monsters take percent% more damage for 8 s
function onCastSpell(cid, var)
	Hunter.cast(cid, "frost trap") -- skill tree (data/lib/403-hunter.lua)
	return Hunter.placeTraps(cid, "frost", Hunter.glyph(cid, "frost trap")) == true
end
