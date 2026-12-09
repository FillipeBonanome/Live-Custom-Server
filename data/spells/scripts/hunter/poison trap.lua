-- Poison Trap: throws 2 traps to random free tiles within 3 sqm of you (never walls or protection zones). They arm after 1 s, last 10 s and spring when a MONSTER steps on them.
-- A cloud of poison (1 sqm). Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph. a hit and poison for 150% of it over 6 s:thick = {radius} bigger cloud; glyph.corrosive = {percent} the monsters take percent% more damage for 8 s
function onCastSpell(cid, var)
	Hunter.cast(cid, "poison trap") -- skill tree (data/lib/403-hunter.lua)
	return Hunter.placeTraps(cid, "poison", Hunter.glyph(cid, "poison trap")) == true
end
