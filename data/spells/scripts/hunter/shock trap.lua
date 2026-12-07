-- Shock Trap: puts a trap 2 sqm in front of you (1 sqm if the far tile is not free). It is armed after 1 s, lasts 60 s and springs when a MONSTER steps on it.
-- An energy hit, paralysis for 1.5 s and the discharge jumps to 2 enemies within 3 sqm. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.web = {ms} longer paralysis; glyph.forked = {jumps} more jumps
function onCastSpell(cid, var)
	local trap = Hunter.placeTrap(cid, "shock", Hunter.trapPosition(cid), Hunter.glyph(cid, "shock trap"))
	return trap ~= false and trap ~= nil
end
