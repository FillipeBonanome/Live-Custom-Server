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

	BloodMage.cast(cid, "bloodletting") -- skill tree (data/lib/403-bloodmage.lua)
	local glyph = BloodMage.glyph(cid, "bloodletting")
	local duration = BloodMage.duration(cid, config.duration) -- lengthen
	local slow = (glyph and glyph.slow) and glyph.slow.percent or config.slow
	local weak = (glyph and glyph.weak) and glyph.weak.percent or config.weak
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_EXPLOSION)
	Glyphs.paralyze(cid, target, slow, duration)
	Glyphs.reduceResistance(target, COMBAT_PHYSICALDAMAGE, weak, duration)
	doSendMagicEffect(getCreaturePosition(target), CONST_ME_DRAWBLOOD)

	local hits = {target}
	if(glyph and glyph.contagion) then -- the enemies around the target get the curse with half of the strength
		for _, tid in ipairs(BloodMage.enemiesAround(cid, getCreaturePosition(target), glyph.contagion.radius, target)) do
			Glyphs.paralyze(cid, tid, slow / 2, duration)
			Glyphs.reduceResistance(tid, COMBAT_PHYSICALDAMAGE, weak / 2, duration)
			doSendMagicEffect(getCreaturePosition(tid), CONST_ME_DRAWBLOOD)
			table.insert(hits, tid)
		end
	end

	BloodMage.strike(cid, "bloodletting", hits)
	return true
end
