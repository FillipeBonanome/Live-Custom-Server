-- Snare Trap: throws 2 traps to random free tiles within 3 sqm of you (never walls or protection zones). They arm after 1 s, last 10 s and spring when a MONSTER steps on them.
-- Holds the monster that steps on it for 3 s (bosses are only slowed) with a small hit. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide = {radius} snares everybody within radius; glyph.barbs = {percent} bleeds for percent% of the hit
function onCastSpell(cid, var)
	Hunter.cast(cid, "snare trap") -- skill tree (data/lib/403-hunter.lua)
	return Hunter.placeTraps(cid, "snare", Hunter.glyph(cid, "snare trap")) == true
end
