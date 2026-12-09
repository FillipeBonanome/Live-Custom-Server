-- Avenging Wrath (Royal Paladin): for 12s +25% damage on spells, +15% holy damage, +10% critical chance and +10 fist skill (attack speed);
-- it also fills the Fervor to 5.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.lasting = {duration}   the wrath lasts `duration` ms
--   glyph.heal    = {percent}    heals you for `percent`% of your maximum health
local KEY = "paladin/avenging wrath"

function onCastSpell(cid, var)
	local glyph = Glyphs.get(cid, KEY)
	Paladin.addBuff(cid, "avenging_wrath", nil, glyph and glyph.lasting and glyph.lasting.duration or nil)
	Paladin.gain(cid, Paladin.maxFervor)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HOLYAREA)

	if(glyph and glyph.heal) then
		doCreatureAddHealth(cid, math.floor(getCreatureMaxHealth(cid) * glyph.heal.percent / 100))
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
	end

	Paladin.cast(cid, KEY)
	return true
end
