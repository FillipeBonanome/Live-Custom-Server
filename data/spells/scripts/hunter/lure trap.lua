-- Lure Trap: puts a trap 2 sqm in front of you (1 sqm if the far tile is not free). It is armed after 1 s, lasts 60 s and springs when a MONSTER steps on it.
-- Every monster within 5 sqm is forced to attack your pet (or you, without a pet). Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long = {radius} bigger radius; glyph.armor = {percent} the pet takes percent% less damage for 6 s
function onCastSpell(cid, var)
	local trap = Hunter.placeTrap(cid, "lure", Hunter.trapPosition(cid), Hunter.glyph(cid, "lure trap"))
	return trap ~= false and trap ~= nil
end
