-- Poison Trap: puts a trap 2 sqm in front of you (1 sqm if the far tile is not free). It is armed after 1 s, lasts 60 s and springs when a MONSTER steps on it.
-- A cloud of poison (1 sqm). Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph. a hit and poison for 150% of it over 6 s:thick = {radius} bigger cloud; glyph.corrosive = {percent} the monsters take percent% more damage for 8 s
function onCastSpell(cid, var)
	local trap = Hunter.placeTrap(cid, "poison", Hunter.trapPosition(cid), Hunter.glyph(cid, "poison trap"))
	return trap ~= false and trap ~= nil
end
