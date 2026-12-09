-- Palm Wave: an open palm that sends a short wave of force in front of you, 3 sqm wide and 2 deep, and also hits the 8 sqm around you (the same area as the Whirling Kick); power x 1.0 to 1.5. Gives 1 Combo point.
-- Direction spell, the wave turns with where you look; the area around you is the same on every side.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.thunder = {damage}   `damage` times the damage and every enemy hit is pushed 1 sqm (monsters that are not bosses)
--   glyph.wide    = true       the wave in front of you is 5 sqm wide
local config = {damage = {1.0, 1.5}, depth = 2}

local function getValues(cid, level, maglevel)
	local min, max = Monk.valuesNoBalance(cid, config.damage[1], config.damage[2]) -- the SpellBalance wraps this callback and adds the balance of the class
	local glyph = Monk.glyph(cid, "palm wave")
	local mult = (glyph and glyph.thunder) and glyph.thunder.damage or 1
	return -math.floor(min * mult), -math.floor(max * mult)
end

-- each combat registers its own copy of the callback (the server forgets a global function once it is registered)
local function build(area)
	local combat = createCombatObject()
	setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
	setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_HITAREA)
	setCombatArea(combat, createCombatArea(area))
	Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, getValues)
	return combat
end

-- the wave in front plus the 3x3 around the caster (one area, so nobody is hit twice). The 3 is the monk.
local combat = build({
	{1, 1, 1},
	{1, 1, 1},
	{1, 3, 1},
	{1, 1, 1}
})
local combatWide = build({
	{1, 1, 1, 1, 1},
	{1, 1, 1, 1, 1},
	{0, 1, 3, 1, 0},
	{0, 1, 1, 1, 0}
})

-- the enemies hit: in the rectangle in front of the monk (forward 1..depth, sideways up to `half`) or in the 3x3 around him
local function inFront(cid, direction, half)
	local pos, list = getCreaturePosition(cid), {}
	for _, tid in ipairs(Monk.enemies(cid, pos, config.depth + 1)) do
		local tpos = getCreaturePosition(tid)
		local dx, dy = tpos.x - pos.x, tpos.y - pos.y
		local forward, side
		if(direction == NORTH) then forward, side = -dy, dx
		elseif(direction == SOUTH) then forward, side = dy, dx
		elseif(direction == EAST) then forward, side = dx, dy
		else forward, side = -dx, dy end
		if((forward >= 1 and forward <= config.depth and math.abs(side) <= half) or getDistanceBetween(tpos, pos) <= 1) then
			table.insert(list, tid)
		end
	end

	return list
end

function onCastSpell(cid, var)
	Monk.cast(cid, "palm wave") -- skill tree (data/lib/403-monk.lua)
	local glyph = Monk.glyph(cid, "palm wave")
	local direction = getCreatureLookDirection(cid)
	local victims = {}
	if(direction >= 0 and direction <= 3) then
		victims = inFront(cid, direction, (glyph and glyph.wide and 2) or 1)
	end

	local result = doCombat(cid, (glyph and glyph.wide) and combatWide or combat, var)
	for _, tid in ipairs(victims) do
		if(isCreature(tid) and glyph and glyph.thunder) then
			Monk.push(cid, tid, 100)
		end
	end

	Monk.strike(cid, "palm wave", victims)

	Monk.gain(cid, "palm wave")
	return result
end
