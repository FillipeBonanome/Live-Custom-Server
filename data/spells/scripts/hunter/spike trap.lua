-- Spike Trap: throws 2 traps to random free tiles within 3 sqm of you (never walls or protection zones). They arm after 1 s, last 10 s and spring when a MONSTER steps on them.
-- A big physical hit and bleeding. Details of the effect: data/lib/389-hunter-traps.lua. You keep up to 4 traps (Wildmaster 6): the oldest one goes away.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.deep = {damage} damage multiplier; glyph.venom = {percent} also poisons for percent% of the hit
function onCastSpell(cid, var)
	Hunter.cast(cid, "spike trap") -- skill tree (data/lib/403-hunter.lua)
	return Hunter.placeTraps(cid, "spike", Hunter.glyph(cid, "spike trap")) == true
end
