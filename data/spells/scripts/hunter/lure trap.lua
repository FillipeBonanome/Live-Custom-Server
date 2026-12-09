-- Lure Trap: throws 2 traps to random free tiles within 3 sqm of you (never walls or protection zones). They arm after 1 s, last 10 s and spring when a MONSTER steps on them.
-- Every monster within 5 sqm is forced to attack your pet (or you, without a pet). Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long = {radius} bigger radius; glyph.armor = {percent} the pet takes percent% less damage for 6 s
function onCastSpell(cid, var)
	Hunter.cast(cid, "lure trap") -- skill tree (data/lib/403-hunter.lua)
	return Hunter.placeTraps(cid, "lure", Hunter.glyph(cid, "lure trap")) == true
end
