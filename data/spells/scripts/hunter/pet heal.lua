-- Pet Heal: heals your pet for 60% of its maximum health.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.great = {percent}   heals `percent`% instead of 60%
--   glyph.share = {percent}   you are healed `percent`% of the maximum health of the pet too
local config = {percent = 60}

function onCastSpell(cid, var)
	Hunter.cast(cid, "pet heal") -- skill tree (data/lib/403-hunter.lua)
	local glyph = Hunter.glyph(cid, "pet heal")
	local percent = (glyph and glyph.great and glyph.great.percent or config.percent) * Hunter.healing(cid) -- nodes: healing
	if(not HunterPets.heal(cid, percent)) then
		return false
	end

	if(glyph and glyph.share) then
		local pet = HunterPets.petCid(cid)
		if(pet) then
			doCreatureAddHealth(cid, math.floor(getCreatureMaxHealth(pet) * glyph.share.percent / 100))
			doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
		end
	end

	return true
end
