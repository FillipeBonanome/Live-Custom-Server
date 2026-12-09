-- Pillar of Light: area attack around the ENEMY (replaces the old area runes). Hits a 3x3 area around the target
-- and leaves a circle of light for 4 seconds (pulse every second): enemies inside take damage, party members heal.
-- Every monster inside the circle is "marked": it loses MARK_PERCENT holy resistance (Glyphs.reduceResistance, a real condition,
-- renewed on each pulse) so all holy damage from the group on it is higher while it stays in the light.
-- If the central target dies while the circle is active, the pillar explodes once (radius 2, 50% of the first hit).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.pulses = n                 the circle lasts `n` pulses instead of 4
--   glyph.mercy  = {heal, ward}      the healing of the circle is multiplied by `heal` and players inside take `ward`% less damage (buff, subId 8830)
local KEY = "attack/pillar of light"
local WARD_SUBID = 8830

local area = createCombatArea(AREA_SQUARE1X1)
local explosionArea = createCombatArea(AREA_CIRCLE2X2)

local MARK_PERCENT = 8

local function markEnemies(pos, ms)
	for _, tid in ipairs(getSpectators(pos, 1, 1, false) or {}) do
		if(isMonster(tid)) then
			Glyphs.reduceResistance(tid, COMBAT_HOLYDAMAGE, MARK_PERCENT, ms)
		end
	end
end

local config = {
	pulses = 4, interval = 1000, radius = 1,
	first = {5, 5, 2.6, 4.0, 30, 60}, -- level divisor (min, max), magic level multiplier (min, max), constants (min, max)
	pulse = {5, 5, 0.5, 0.8},
	heal = {5, 5, 0.6, 1.0}
}

local function pulse(cid, target, pos, left, explodeMax, mercy)
	if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	if(not isCreature(target) or getCreatureHealth(target) <= 0) then
		-- center target died: explode once and end the circle
		doAreaCombatHealth(cid, COMBAT_HOLYDAMAGE, pos, explosionArea, -math.floor(explodeMax / 2), -explodeMax, CONST_ME_HOLYAREA)
		return
	end

	local min, max = Cleric.damageValues(cid, KEY, unpack(config.pulse))
	markEnemies(pos, config.interval + 600)
	doAreaCombatHealth(cid, COMBAT_HOLYDAMAGE, pos, area, -min, -max, CONST_ME_HOLYAREA)
	local hmin, hmax = Cleric.values(cid, unpack(config.heal))
	local healing = Glyphs.multiplier(cid, KEY, "healing") -- tree
	hmin, hmax = math.floor(hmin * healing), math.floor(hmax * healing)
	local allies = Cleric.allies(cid, pos, config.radius)
	if(mercy) then
		hmin, hmax = math.floor(hmin * mercy.heal), math.floor(hmax * mercy.heal)
	end

	Cleric.heal(cid, allies, hmin, hmax, CONST_ME_MAGIC_BLUE)
	if(mercy) then
		-- renewed on every pulse, so it lasts a little more than the interval
		for _, tid in ipairs(allies) do
			Glyphs.statBuff(tid, {
				name = "Pillar of Mercy", duration = config.interval + 600, subId = WARD_SUBID, effect = CONST_ME_NONE,
				description = mercy.ward .. "% less damage from every element.", params = Glyphs.absorbAll(mercy.ward)
			})
		end
	end

	if(left > 1) then
		addEvent(pulse, config.interval, cid, target, pos, left - 1, explodeMax, mercy)
	end
end

function onCastSpell(cid, var)
	local target = getCreatureTarget(cid)
	if(target == 0 or not isCreature(target)) then
		doPlayerSendDefaultCancel(cid, RETURNVALUE_NOTPOSSIBLE)
		return false
	end

	local glyph = Glyphs.get(cid, KEY)
	local pos = getCreaturePosition(target)
	local min, max = Cleric.damageValues(cid, KEY, unpack(config.first))
	markEnemies(pos, config.interval + 600)
	doAreaCombatHealth(cid, COMBAT_HOLYDAMAGE, pos, area, -min, -max, CONST_ME_HOLYAREA)
	doSendMagicEffect(pos, CONST_ME_FIREWORK_YELLOW)

	-- the circle stays where the pillar fell; the explosion value is half of the first hit's max
	addEvent(pulse, config.interval, cid, target, pos, (glyph and glyph.pulses) or config.pulses, math.floor(max / 2), glyph and glyph.mercy or nil)
	Cleric.cast(cid, KEY) -- tree
	Cleric.strike(cid, KEY, Cleric.enemiesAround(cid, pos, 1))
	Cleric.faith(cid)
	return true
end
