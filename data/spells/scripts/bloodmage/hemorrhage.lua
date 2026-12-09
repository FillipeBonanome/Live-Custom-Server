-- Hemorrhage (exori kor): light physical hit (power x 0.3 to 0.6) that opens a wound: 1 stack of Bleeding (physical damage over time, up to 3 stacks;
-- 5 for the Sanguinarch). Costs 5% of the max health (healthpercent in spells.xml). The marking spell of the Blood Mage.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.stacks = n             the wound gives n stacks of Bleeding instead of 1                           (damage over time)
--   glyph.mark = {percent, duration}   the monster takes `percent`% more physical damage for `duration` ms     (vulnerability)
local config = {damage = {0.3, 0.6}, range = 4}

function onCastSpell(cid, var)
	local target = BloodMage.target(cid, config.range)
	if(not target) then
		return false
	end

	BloodMage.cast(cid, "hemorrhage") -- skill tree (data/lib/403-bloodmage.lua)
	local glyph = BloodMage.glyph(cid, "hemorrhage")
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_EXPLOSION)
	if(glyph and glyph.mark) then
		Glyphs.reduceResistance(target, COMBAT_PHYSICALDAMAGE, glyph.mark.percent, glyph.mark.duration)
	end

	if(not BloodMage.hit(cid, target, config.damage[1], config.damage[2], CONST_ME_DRAWBLOOD)) then
		return false
	end

	BloodMage.addBleed(cid, target, (glyph and glyph.stacks) or 1)
	BloodMage.strike(cid, "hemorrhage", {target})
	return true
end
