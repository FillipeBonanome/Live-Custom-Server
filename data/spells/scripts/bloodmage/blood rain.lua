-- Blood Rain (exevo gran mas sang): a dense rain of blood falls over a large area around you (radius 5, 11x11) for 6s. The area stays where you cast it.
--   * 120 drops fall at random moments and tiles (CONST_ANI_EXPLOSION coming from the sky, CONST_ME_DRAWBLOOD where it touches the ground).
--   * A drop only leaves a blood puddle when it LANDS (20% of the drops), on a random sprite of pool; the puddles are worth more Satiety for Blood Feast.
--   * One pulse per second (6) of physical damage in the whole area (power x 0.35 to 0.6); every enemy has 25% chance per pulse of getting 1 stack of Bleeding.
--   * While it rains you are 30% slower.
-- Costs 15% of the max health (healthpercent in spells.xml).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.light = {percent}      you are only `percent`% slower (0.1 = 10%)                                       (mobility)
--   glyph.pools = {chance}       `chance`% of the drops leave a puddle instead of 20%                             (resource)
local config = {radius = 5, pulses = 6, damage = {0.35, 0.6}, bleedChance = 25, slow = 0.30, drops = 120, pools = 20, flight = 200}

-- createCombatArea only works while the script loads, so the area is made here and not when the spell is cast
local AREA = BloodMage.disc(config.radius)

local function inDisc(center, pos, radius)
	local dx, dy = pos.x - center.x, pos.y - center.y
	return dx * dx + dy * dy <= (radius + 0.5) * (radius + 0.5)
end

-- the drop touched the ground: it may leave a puddle
local function land(pos, chance)
	if(math.random(100) <= chance) then
		BloodMage.makePuddle(pos, "rain")
	end
end

-- one drop on a random tile of the area
local function drop(center, chance)
	for attempt = 1, 4 do
		local pos = {x = center.x + math.random(-config.radius, config.radius), y = center.y + math.random(-config.radius, config.radius), z = center.z}
		if(inDisc(center, pos, config.radius) and type(getTileInfo(pos)) == "table") then
			pcall(VFX.SkyFall, pos, CONST_ANI_EXPLOSION, {offsetX = -3, height = 5, effect = CONST_ME_DRAWBLOOD, effectDelay = config.flight})
			addEvent(land, config.flight, pos, chance)
			return
		end
	end
end

local function pulse(cid, center, left)
	if(left <= 0 or not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	local glyph = BloodMage.select(cid, "blood rain") -- skill tree: the pulses run in an addEvent, so the spell is selected again (damage, gorge, desperation, shred...)
	local min, max = BloodMage.values(cid, config.damage[1], config.damage[2])
	doAreaCombatHealth(cid, COMBAT_PHYSICALDAMAGE, center, AREA, -min, -max, CONST_ME_NONE)
	local inside = {}
	for _, tid in ipairs(BloodMage.enemiesAround(cid, center, config.radius)) do
		if(inDisc(center, getCreaturePosition(tid), config.radius)) then
			table.insert(inside, tid)
			if(math.random(100) <= config.bleedChance + ((glyph and glyph.rainBleed) or 0)) then
				BloodMage.addBleed(cid, tid, 1)
			end
		end
	end

	BloodMage.debuff(cid, "blood rain", inside)
	if(glyph and glyph.soak and #inside > 0) then
		BloodMage.addSatiety(cid, glyph.soak)
	end

	addEvent(pulse, 1000, cid, center, left - 1)
end

function onCastSpell(cid, var)
	BloodMage.cast(cid, "blood rain") -- skill tree (data/lib/403-bloodmage.lua)
	local glyph = BloodMage.glyph(cid, "blood rain")
	local center = getCreaturePosition(cid)
	local chance = (glyph and glyph.pools) and glyph.pools.chance or config.pools
	local pulses = config.pulses + ((glyph and glyph.rainPulses) or 0) -- node: the rain lasts longer
	local duration = pulses * 1000

	for i = 1, config.drops do
		addEvent(drop, math.random(0, duration - config.flight), center, chance)
	end

	local slow = (glyph and glyph.light) and glyph.light.percent or config.slow
	if(slow > 0) then
		BloodMage.slow(cid, slow, duration)
	end

	addEvent(pulse, 500, cid, center, pulses)
	return true
end
