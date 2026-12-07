-- Snare Trap: puts a trap 2 sqm in front of you (1 sqm if the far tile is not free). It is armed after 1 s, lasts 60 s and springs when a MONSTER steps on it.
-- Holds the monster that steps on it for 3 s (bosses are only slowed) with a small hit. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide = {radius} snares everybody within radius; glyph.barbs = {percent} bleeds for percent% of the hit
function onCastSpell(cid, var)
	local trap = Hunter.placeTrap(cid, "snare", Hunter.trapPosition(cid), Hunter.glyph(cid, "snare trap"))
	return trap ~= false and trap ~= nil
end
