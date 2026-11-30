-- Crimson Pact (utito kor sang): for 12s +15% physical damage and +5% leech on the spells (the leech is read by BloodMage.bonusLeech from the buff "Crimson Pact").
-- Costs 6% of the max health (healthpercent in spells.xml).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.haste = {factor}       you also get haste (+`factor` speed, 0.2 = +20%) for the duration                (mobility)
--   glyph.ward = {percent}       you also take `percent`% less damage from every element for the duration, buff "Pact Ward" (subId 8953)   (defense)
local config = {duration = 12000, damage = 15}

function onCastSpell(cid, var)
	local glyph = BloodMage.glyph(cid, "crimson pact")
	BloodMage.statBuff(cid, {
		name = "Crimson Pact", duration = config.duration, subId = BloodMage.pactSubId, effect = CONST_ME_MAGIC_RED,
		description = "+" .. config.damage .. "% physical damage and +5% leech on the Blood Mage spells.",
		params = {[CONDITION_PARAM_ELEMENTAL_AMP_PHYSICAL] = config.damage}
	})

	if(glyph and glyph.haste) then
		BloodMage.haste(cid, glyph.haste.factor, config.duration)
	end

	if(glyph and glyph.ward) then
		BloodMage.statBuff(cid, {
			name = "Pact Ward", duration = config.duration, subId = 8953, effect = CONST_ME_MAGIC_RED,
			description = glyph.ward.percent .. "% less damage from every element.",
			params = Glyphs.absorbAll(glyph.ward.percent)
		})
	end

	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_DRAWBLOOD)
	return true
end
