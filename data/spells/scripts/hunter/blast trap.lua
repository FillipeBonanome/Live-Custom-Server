-- Blast Trap: puts a trap 2 sqm in front of you (1 sqm if the far tile is not free). It is armed after 1 s, lasts 60 s and springs when a MONSTER steps on it.
-- A big explosion (2 sqm) that also sets off the traps within 4 sqm that have an enemy near. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.big = {radius} bigger explosion; glyph.chain = {damage} the traps set off also hit for damage x 0.8-1.2
function onCastSpell(cid, var)
	local trap = Hunter.placeTrap(cid, "blast", Hunter.trapPosition(cid), Hunter.glyph(cid, "blast trap"))
	return trap ~= false and trap ~= nil
end
