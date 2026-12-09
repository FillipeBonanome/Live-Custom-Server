-- Last Rite (exevo gran mas kor): ultimate. A burst of blood around you (radius 3, power x 2.5 to 3.8) that CONSUMES the Bleeding of every enemy hit (each stack adds
-- power x 0.5 of damage), heals you for 15% of your max health and fills the Satiety: 10 points + 8 for each stack consumed (up to 40 extra).
-- Costs 30% of the max health (healthpercent in spells.xml; it never kills you: the spell needs more health than the cost).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.damage = multiplier    +25% damage                                                                     (damage)
--   glyph.heal = {percent}       you heal `percent`% of your max health instead of 15%                           (recovery)
local config = {radius = 3, damage = {2.5, 3.8}, stackDamage = 0.5, heal = 15, satiety = 10, satietyPerStack = 8, maxStackSatiety = 40}

function onCastSpell(cid, var)
	BloodMage.cast(cid, "last rite") -- skill tree (data/lib/403-bloodmage.lua); the damage of the glyph and of the nodes is applied by BloodMage.values
	local glyph = BloodMage.glyph(cid, "last rite")
	local center = getCreaturePosition(cid)
	local consumed = 0

	VFX.Wave(cid, CONST_ME_DRAWBLOOD, {radius = config.radius, interval = 130})
	local enemies = BloodMage.enemiesAround(cid, center, config.radius)
	for _, tid in ipairs(enemies) do
		BloodMage.hit(cid, tid, config.damage[1], config.damage[2], CONST_ME_DRAWBLOOD)
		local stacks = BloodMage.consumeBleed(tid)
		if(stacks > 0) then
			consumed = consumed + stacks
			BloodMage.hit(cid, tid, config.stackDamage * stacks, config.stackDamage * stacks, CONST_ME_DRAWBLOOD)
		end
	end

	BloodMage.heal(cid, (glyph and glyph.heal) and glyph.heal.percent or config.heal)
	BloodMage.addSatiety(cid, config.satiety + math.min(config.maxStackSatiety, config.satietyPerStack * consumed))
	BloodMage.showSatiety(cid)
	BloodMage.strike(cid, "last rite", enemies)
	return true
end
