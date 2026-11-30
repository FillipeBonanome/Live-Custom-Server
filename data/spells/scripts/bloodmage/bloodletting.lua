-- Bloodletting (exana kor): light curse on the target (range 4) for 6s: -10% speed and +8% physical damage taken (monsters only). Does not deal damage.
-- Costs 5% of the max health (healthpercent in spells.xml).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.slow = {percent}       the slow is `percent`% instead of 10% (0.25 = 25%)                              (control)
--   glyph.weak = {percent}       the target takes `percent`% more physical damage instead of 8%                  (vulnerability)
local config = {duration = 6000, slow = 0.10, weak = 8, range = 4}

function onCastSpell(cid, var)
	local target = BloodMage.target(cid, config.range)
	if(not target) then
		return false
	end

	local glyph = BloodMage.glyph(cid, "bloodletting")
	local slow = (glyph and glyph.slow) and glyph.slow.percent or config.slow
	local weak = (glyph and glyph.weak) and glyph.weak.percent or config.weak
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_EXPLOSION)
	Glyphs.paralyze(cid, target, slow, config.duration)
	Glyphs.reduceResistance(target, COMBAT_PHYSICALDAMAGE, weak, config.duration)
	doSendMagicEffect(getCreaturePosition(target), CONST_ME_DRAWBLOOD)
	return true
end
