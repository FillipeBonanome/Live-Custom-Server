-- Blood Wave (exevo kor hur): wave of blood like Vis Hur (power x 1.0 to 1.7). Every enemy hit gets 1 stack of Bleeding and up to 2 puddles are left under them.
-- Costs 10% of the max health (healthpercent in spells.xml). Direction spell: the wave turns with where you look.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide = true            bigger wave: 5 sqm wide and 1 sqm longer                                        (area)
--   glyph.pools = {count}        up to `count` puddles instead of 2                                              (resource)
local config = {damage = {1.0, 1.7}, pools = 2}

-- wave 5 sqm wide and one row longer than AREA_SQUAREWAVE5 / AREADIAGONAL_SQUAREWAVE5
local AREA_WAVE_WIDE = {
	{1, 1, 1, 1, 1},
	{1, 1, 1, 1, 1},
	{1, 1, 1, 1, 1},
	{0, 1, 1, 1, 0},
	{0, 0, 1, 0, 0},
	{0, 0, 3, 0, 0}
}

local AREADIAGONAL_WAVE_WIDE = {
	{1, 1, 1, 1, 0, 0, 0},
	{1, 1, 1, 1, 0, 0, 0},
	{1, 1, 1, 1, 0, 0, 0},
	{1, 1, 1, 1, 0, 0, 0},
	{0, 0, 0, 0, 1, 0, 0},
	{0, 0, 0, 0, 0, 1, 0},
	{0, 0, 0, 0, 0, 0, 3}
}

local hitsOfCast = {} -- caster -> list of the enemies hit, filled by the target callback during doCombat

local function build(area, diagonal)
	local combat = createCombatObject()
	setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
	setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_DRAWBLOOD)
	setCombatArea(combat, createCombatArea(area, diagonal))
	Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, function(cid, level, maglevel)
		local min, max = BloodMage.values(cid, config.damage[1], config.damage[2], nil, true) -- the glyph and the nodes are applied by SpellBalance (setCombatCallback)
		return -min, -max
	end)
	Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETCREATURE, function(cid, target)
		if(hitsOfCast[cid] and Glyphs.isEnemy(cid, target)) then
			table.insert(hitsOfCast[cid], target)
		end

		return true
	end)
	return combat
end

local combat = build(AREA_SQUAREWAVE5, AREADIAGONAL_SQUAREWAVE5)
local combatWide = build(AREA_WAVE_WIDE, AREADIAGONAL_WAVE_WIDE)

function onCastSpell(cid, var)
	BloodMage.cast(cid, "blood wave") -- skill tree (data/lib/403-bloodmage.lua)
	local glyph = BloodMage.glyph(cid, "blood wave")
	hitsOfCast[cid] = {}
	local ret = doCombat(cid, (glyph and glyph.wide) and combatWide or combat, var)
	local hits = hitsOfCast[cid]
	hitsOfCast[cid] = nil
	if(not ret) then
		return false
	end

	local positions = {}
	for _, target in ipairs(hits) do
		BloodMage.addBleed(cid, target, 1)
		table.insert(positions, getCreaturePosition(target))
	end

	BloodMage.makePuddles(positions, (glyph and glyph.pools) and glyph.pools.count or config.pools, "pool")
	BloodMage.strike(cid, "blood wave", hits)
	return true
end
