-- Shield of Dawn: for 6s you take 25% less damage from every element (35% in the Guardian stance) and gain 1 Fervor.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.lasting = {duration}   the shield lasts `duration` ms
--   glyph.fervor  = n            gives n more Fervor
local KEY = "paladin/shield of dawn"

function onCastSpell(cid, var)
	local glyph = Glyphs.get(cid, KEY)
	local extra
	if(Paladin.stance(cid) == "guardian") then
		extra = {}
		for param in pairs(Paladin.buffs.shield_of_dawn.params) do
			extra[param] = 10
		end
	end

	Paladin.addBuff(cid, "shield_of_dawn", extra, glyph and glyph.lasting and glyph.lasting.duration or nil)
	Paladin.gain(cid, 1 + (glyph and glyph.fervor or 0))
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HOLYAREA)
	Paladin.cast(cid, KEY)
	return true
end
