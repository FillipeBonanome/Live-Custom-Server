-- Crimson Pact (utito kor sang): for 12s +15% physical damage and +5% leech on the spells (the leech is read by BloodMage.bonusLeech from the buff "Crimson Pact").
-- Costs 6% of the max health (healthpercent in spells.xml).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.haste = {factor}       you also get haste (+`factor` speed, 0.2 = +20%) for the duration                (mobility)
--   glyph.ward = {percent}       you also take `percent`% less damage from every element for the duration, buff "Pact Ward" (subId 8953)   (defense)
local config = {duration = 12000, damage = 15}

function onCastSpell(cid, var)
	BloodMage.cast(cid, "crimson pact") -- skill tree (data/lib/403-bloodmage.lua)
	local glyph = BloodMage.glyph(cid, "crimson pact")
	local duration = BloodMage.duration(cid, config.duration) -- lengthen
	local damage = config.damage + ((glyph and glyph.pactAmp) or 0) -- pactAmp: more physical damage
	local leech = (glyph and glyph.pactLeech) or 0 -- pactLeech: more leech on the spells (read by BloodMage.bonusLeech)
	if(leech > 0) then
		BloodMage.pactBonus[cid] = {leech = leech, expires = os.time() + math.floor(duration / 1000) + 1}
	else
		BloodMage.pactBonus[cid] = nil
	end

	BloodMage.statBuff(cid, {
		name = "Crimson Pact", duration = duration, subId = BloodMage.pactSubId, effect = CONST_ME_MAGIC_RED,
		description = "+" .. damage .. "% physical damage and +" .. (5 + leech) .. "% leech on the Blood Mage spells.",
		params = {[CONDITION_PARAM_ELEMENTAL_AMP_PHYSICAL] = damage}
	})

	if(glyph and glyph.haste) then
		BloodMage.haste(cid, glyph.haste.factor, duration)
	end

	if(glyph and glyph.ward) then
		BloodMage.statBuff(cid, {
			name = "Pact Ward", duration = duration, subId = 8953, effect = CONST_ME_MAGIC_RED,
			description = glyph.ward.percent .. "% less damage from every element.",
			params = Glyphs.absorbAll(glyph.ward.percent)
		})
	end

	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_DRAWBLOOD)
	return true
end
