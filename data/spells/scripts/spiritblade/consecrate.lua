-- Consecrate: you bless your blades for 12 seconds: their strikes and your spells deal holy damage instead of physical (the sword spells stay physical).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.lasting = {duration}   it lasts `duration` seconds
--   glyph.radiant = {mult}       +`mult` of damage while it lasts (x1.25)
local config = {seconds = 12}

function onCastSpell(cid, var)
	local glyph = Spiritblade.glyph(cid, "consecrate")
	local seconds = (glyph and glyph.lasting) and glyph.lasting.duration or config.seconds
	local st = Spiritblade.state(cid)
	st.holyUntil = os.time() + seconds
	st.holyBonus = (glyph and glyph.radiant) and glyph.radiant.mult or 1
	Spiritblade.timed(cid, "Consecrated Blades", seconds, "Your blades and spells deal holy damage instead of physical.")
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HOLYAREA)
	return true
end
