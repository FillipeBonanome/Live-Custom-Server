-- Shock Trap: throws 2 traps to random free tiles within 3 sqm of you (never walls or protection zones). They arm after 1 s, last 10 s and spring when a MONSTER steps on them.
-- An energy hit, paralysis for 1.5 s and the discharge jumps to 2 enemies within 3 sqm. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.web = {ms} longer paralysis; glyph.forked = {jumps} more jumps
function onCastSpell(cid, var)
	Hunter.cast(cid, "shock trap") -- skill tree (data/lib/403-hunter.lua)
	return Hunter.placeTraps(cid, "shock", Hunter.glyph(cid, "shock trap")) == true
end
