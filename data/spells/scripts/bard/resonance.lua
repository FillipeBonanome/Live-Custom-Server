-- Resonance: a wave of sound in front of you, 3 sqm wide and 3 deep, physical damage (level/5 + magic level x 1.0 to 1.5). Direction spell, the area turns with where you look.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide  = true     the wave is 5 sqm wide
--   glyph.shock = true     every enemy hit is pushed 1 sqm (not bosses)
local config = {damage = {1.0, 1.5}, depth = 3}

local function getValues(cid, level, maglevel)
	local min, max = Bard.valuesNoBalance(cid, config.damage[1], config.damage[2]) -- the SpellBalance wraps this callback and adds the balance of the class
	return -min, -max
end

local function build(area)
	local combat = createCombatObject()
	setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
	setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_SOUND_YELLOW)
	setCombatArea(combat, createCombatArea(area))
	Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, getValues)
	return combat
end

local combat = build({
	{1, 1, 1},
	{1, 1, 1},
	{1, 1, 1},
	{0, 3, 0}
})
local combatWide = build({
	{1, 1, 1, 1, 1},
	{1, 1, 1, 1, 1},
	{1, 1, 1, 1, 1},
	{0, 0, 3, 0, 0}
})

local function inFront(cid, direction, half)
	local pos, list = getCreaturePosition(cid), {}
	for _, tid in ipairs(Bard.enemies(cid, pos, config.depth + 1)) do
		local tpos = getCreaturePosition(tid)
		local dx, dy = tpos.x - pos.x, tpos.y - pos.y
		local forward, side
		if(direction == NORTH) then forward, side = -dy, dx
		elseif(direction == SOUTH) then forward, side = dy, dx
		elseif(direction == EAST) then forward, side = dx, dy
		else forward, side = -dx, dy end
		if(forward >= 1 and forward <= config.depth and math.abs(side) <= half) then
			table.insert(list, tid)
		end
	end

	return list
end

function onCastSpell(cid, var)
	Bard.cast(cid, "resonance") -- skill tree (data/lib/403-bard.lua)
	local glyph = Bard.glyph(cid, "resonance")
	local direction = getCreatureLookDirection(cid)
	local victims = {}
	if(direction >= 0 and direction <= 3) then
		victims = inFront(cid, direction, (glyph and glyph.wide and 2) or 1)
	end

	local result = doCombat(cid, (glyph and glyph.wide) and combatWide or combat, var)
	for _, tid in ipairs(victims) do
		if(isCreature(tid) and glyph and glyph.shock) then
			Bard.push(cid, tid, 100)
		end
	end

	Bard.strike(cid, "resonance", victims)

	return result
end
