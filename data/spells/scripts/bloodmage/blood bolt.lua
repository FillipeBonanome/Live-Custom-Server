-- Blood Bolt (exori sang): physical bolt in 1 target (range 4, power x 0.7 to 1.2). Heals you for 25% of the damage (+ the leech bonus: satiety, frenzy, Crimson Pact).
-- Costs 4% of the max health (healthpercent in spells.xml). The basic spell of the Blood Mage.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.leech = {percent}      the bolt heals `percent`% of the damage instead of 25%                         (sustain)
--   glyph.bleed = {stacks}       the bolt also gives `stacks` stack(s) of Bleeding                              (damage over time)
local config = {damage = {0.7, 1.2}, leech = 25, range = 4}

function onCastSpell(cid, var)
	local target = BloodMage.target(cid, config.range)
	if(not target) then
		return false
	end

	BloodMage.cast(cid, "blood bolt") -- skill tree (data/lib/403-bloodmage.lua)
	local glyph = BloodMage.glyph(cid, "blood bolt")
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_EXPLOSION)
	local damage = BloodMage.hit(cid, target, config.damage[1], config.damage[2], CONST_ME_DRAWBLOOD)
	if(not damage) then
		return false
	end

	BloodMage.leech(cid, damage, (glyph and glyph.leech) and glyph.leech.percent or config.leech)
	if(glyph and glyph.bleed) then
		BloodMage.addBleed(cid, target, glyph.bleed.stacks)
	end

	BloodMage.strike(cid, "blood bolt", {target})
	return true
end
