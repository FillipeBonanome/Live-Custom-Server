-- Sanguine Shield (utamo sang): your own blood hardens: for 8s you take 20% less damage from every element (buff "Sanguine Shield", subId 8951).
-- Costs 12% of the max health (healthpercent in spells.xml).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.guard = {percent}      the reduction is `percent`% instead of 20%                                       (mitigation)
--   glyph.mend = {percent}       you heal `percent`% of your max health over the 8 seconds (1 tick per second)       (recovery)
local config = {duration = 8000, absorb = 20}

function onCastSpell(cid, var)
	local glyph = BloodMage.glyph(cid, "sanguine shield")
	local percent = (glyph and glyph.guard) and glyph.guard.percent or config.absorb
	BloodMage.statBuff(cid, {
		name = "Sanguine Shield", duration = config.duration, subId = BloodMage.shieldSubId, effect = CONST_ME_DRAWBLOOD,
		description = percent .. "% less damage from every element.",
		params = Glyphs.absorbAll(percent)
	})

	if(glyph and glyph.mend) then
		local total = math.max(1, math.floor(getCreatureMaxHealth(cid) * glyph.mend.percent / 100))
		Glyphs.healOverTime(cid, total, config.duration / 1000, 1000, CONST_ME_MAGIC_RED)
	end

	return true
end
