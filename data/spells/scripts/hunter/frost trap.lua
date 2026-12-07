-- Frost Trap: puts a trap 2 sqm in front of you (1 sqm if the far tile is not free). It is armed after 1 s, lasts 60 s and springs when a MONSTER steps on it.
-- Ice damage in 1 sqm and a 50% slow for 5 s. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.deep = {radius} bigger area; glyph.brittle = {percent} the monsters take percent% more damage for 8 s
function onCastSpell(cid, var)
	local trap = Hunter.placeTrap(cid, "frost", Hunter.trapPosition(cid), Hunter.glyph(cid, "frost trap"))
	return trap ~= false and trap ~= nil
end
