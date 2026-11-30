-- Blood Rain (exevo gran mas sang): a rain of blood falls over a large area around you (radius 5, 11x11) for 6s, one pulse per second of physical damage
-- (power x 0.35 to 0.6 each). Every enemy has 25% chance per pulse of getting 1 stack of Bleeding. About 30% of the tiles are left with a blood puddle (worth more Satiety).
-- While it rains you are 30% slower. The area stays where you cast it. Animation: CONST_ANI_EXPLOSION falling and CONST_ME_DRAWBLOOD on the ground.
-- Costs 15% of the max health (healthpercent in spells.xml).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.light = {percent}      you are only `percent`% slower (0.1 = 10%)                                       (mobility)
--   glyph.pools = {chance}       `chance`% of the tiles get a puddle instead of 30%                               (resource)
local config = {radius = 5, pulses = 6, damage = {0.35, 0.6}, bleedChance = 25, slow = 0.30, pools = 30}

local function inDisc(center, pos, radius)
	local dx, dy = pos.x - center.x, pos.y - center.y
	return dx * dx + dy * dy <= (radius + 0.5) * (radius + 0.5)
end

local function pulse(cid, center, left)
	if(left <= 0 or not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	local min, max = BloodMage.values(cid, config.damage[1], config.damage[2])
	doAreaCombatHealth(cid, COMBAT_PHYSICALDAMAGE, center, BloodMage.disc(config.radius), -min, -max, CONST_ME_NONE)
	for _, tid in ipairs(BloodMage.enemiesAround(cid, center, config.radius)) do
		if(inDisc(center, getCreaturePosition(tid), config.radius) and math.random(100) <= config.bleedChance) then
			BloodMage.addBleed(cid, tid, 1)
		end
	end

	addEvent(pulse, 1000, cid, center, left - 1)
end

function onCastSpell(cid, var)
	local glyph = BloodMage.glyph(cid, "blood rain")
	local center = getCreaturePosition(cid)
	local chance = (glyph and glyph.pools) and glyph.pools.chance or config.pools

	for dx = -config.radius, config.radius do
		for dy = -config.radius, config.radius do
			local pos = {x = center.x + dx, y = center.y + dy, z = center.z}
			if((dx ~= 0 or dy ~= 0) and inDisc(center, pos, config.radius) and math.random(100) <= chance) then
				BloodMage.makePuddle(pos, "rain")
			end
		end
	end

	BloodMage.fx("bloodmage_rain", center, {radius = config.radius, duration = config.pulses * 1000})
	BloodMage.slow(cid, (glyph and glyph.light) and glyph.light.percent or config.slow, config.pulses * 1000)
	addEvent(pulse, 500, cid, center, config.pulses)
	return true
end
