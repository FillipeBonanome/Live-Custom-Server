-- Blast Trap: throws 2 traps to random free tiles within 3 sqm of you (never walls or protection zones). They arm after 1 s, last 10 s and spring when a MONSTER steps on them.
-- A big explosion (2 sqm) that also sets off the traps within 4 sqm that have an enemy near. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.big = {radius} bigger explosion; glyph.chain = {damage} the traps set off also hit for damage x 0.8-1.2
function onCastSpell(cid, var)
	Hunter.cast(cid, "blast trap") -- skill tree (data/lib/403-hunter.lua)
	return Hunter.placeTraps(cid, "blast", Hunter.glyph(cid, "blast trap")) == true
end
