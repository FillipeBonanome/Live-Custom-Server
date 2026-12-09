-- Sanguine Burst (exevo mas sang): explosion of blood in 3x3 around the target (range 4, power x 0.8 to 1.4, up to +25% the more health you have lost).
-- It CONSUMES the Bleeding of every enemy hit: each stack adds power x 0.25 of damage. Leaves 1 to 3 blood puddles.
-- Costs 9% of the max health (healthpercent in spells.xml).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide = true            the explosion is 5x5                                                             (area)
--   glyph.pools = {count, satiety}   leaves `count` puddles and you gain `satiety` points of Satiety                  (resource)
local config = {damage = {0.8, 1.4}, stackDamage = 0.25, range = 4, missingBonus = 0.25, maxMissingBonus = 25}

function onCastSpell(cid, var)
	local target = BloodMage.target(cid, config.range)
	if(not target) then
		return false
	end

	BloodMage.cast(cid, "sanguine burst") -- skill tree (data/lib/403-bloodmage.lua)
	local glyph = BloodMage.glyph(cid, "sanguine burst")
	local radius = (glyph and glyph.wide) and 2 or 1
	local center = getCreaturePosition(target)
	local missing = (1 - getCreatureHealth(cid) / math.max(1, getCreatureMaxHealth(cid))) * 100
	local multiplier = 1 + math.min(config.maxMissingBonus, missing * config.missingBonus) / 100

	doSendDistanceShoot(getCreaturePosition(cid), center, CONST_ANI_EXPLOSION)
	BloodMage.fx("bloodmage_burst", center, {wide = radius == 2})
	local enemies = BloodMage.enemiesAround(cid, center, radius)
	for _, tid in ipairs(enemies) do
		BloodMage.hit(cid, tid, config.damage[1], config.damage[2], CONST_ME_NONE, multiplier)
		local stacks = BloodMage.consumeBleed(tid)
		if(stacks > 0) then
			BloodMage.hit(cid, tid, config.stackDamage * stacks, config.stackDamage * stacks, CONST_ME_DRAWBLOOD)
		end
	end

	local positions = {}
	for dx = -radius, radius do
		for dy = -radius, radius do
			table.insert(positions, {x = center.x + dx, y = center.y + dy, z = center.z})
		end
	end

	BloodMage.makePuddles(positions, (glyph and glyph.pools) and glyph.pools.count or math.random(1, 3), "pool")
	if(glyph and glyph.pools and glyph.pools.satiety > 0) then
		BloodMage.addSatiety(cid, glyph.pools.satiety)
	end

	BloodMage.strike(cid, "sanguine burst", enemies)
	return true
end
