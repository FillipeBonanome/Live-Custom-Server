-- Area finisher of the Paladin (any weapon): spends all the Fervor, +20% damage per stack. See data/lib/384-paladin.lua.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.zone = {chance, ticks, interval, percent}  every tile hit may stay holy: `ticks` hits, one every `interval` ms, that
--                                                     together deal `percent`% of the damage of the spell
--   glyph.push = {chance}                            every creature hit is pushed 1 sqm away from the caster (data/lib/404-push.lua)
local KEY = "attack/divine caldera"

-- power of the weapon (skill + attack): damage between level / 5 + power * 0.8 and level / 5 + power * 1.3 (times the damage multiplier of the paladin)
local function formula(cid)
	local level, power, mult = getPlayerLevel(cid), Paladin.power(cid), Paladin.damageMultiplier(cid)
	return (level / 5 + power * 0.8) * mult, (level / 5 + power * 1.3) * mult
end

local fervorMult = {} -- caster -> multiplier of the cast in progress (Fervor spent)

local single = createCombatArea(AREA_BEAM1)
local hitsOfCast = {} -- caster -> creatures hit, filled by the target callback during doCombat

-- every creature the spell really hit (after the damage)
local function onTarget(cid, target)
	if(hitsOfCast[cid] and Glyphs.isEnemy(cid, target)) then
		table.insert(hitsOfCast[cid], target)
	end

	return true
end

-- the holy ground: a tile that keeps hurting
local function pulse(cid, pos, left, config)
	if(left <= 0 or not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	local info = getTileInfo(pos)
	if(type(info) == "table" and not info.protection) then
		local min, max = formula(cid)
		local share = config.percent / 100 / config.ticks
		doAreaCombatHealth(cid, COMBAT_HOLYDAMAGE, pos, single, SpellBalance.scale(cid, KEY, -min * share),
			SpellBalance.scale(cid, KEY, -max * share), CONST_ME_HOLYDAMAGE)
	end

	addEvent(pulse, config.interval, cid, pos, left - 1, config)
end

-- called for every tile of the area
local function onTile(cid, pos)
	local glyph = Glyphs.get(cid, KEY)
	if(glyph and glyph.zone and math.random(100) <= glyph.zone.chance) then
		addEvent(pulse, glyph.zone.interval, cid, {x = pos.x, y = pos.y, z = pos.z}, glyph.zone.ticks, glyph.zone)
	end

	return true
end

local combat = createCombatObject()
setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_HOLYDAMAGE)
setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_HOLYAREA)
Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, function(cid, level, magic)
	local min, max = formula(cid)
	local mult = fervorMult[cid] or 1
	return -min * mult, -max * mult
end)
setCombatArea(combat, createCombatArea(AREA_CIRCLE3X3))
Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETCREATURE, onTarget)
Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETTILE, onTile)

local function cast(cid, var)
	local glyph = Glyphs.get(cid, KEY)
	if(not glyph) then
		return doCombat(cid, combat, var)
	end

	hitsOfCast[cid] = {}
	local ret = doCombat(cid, combat, var)
	local hits = hitsOfCast[cid]
	hitsOfCast[cid] = nil
	if(ret and hits) then
		Paladin.cast(cid, KEY)
		Paladin.strike(cid, KEY, hits, {0.8, 1.3})
	end

	if(not ret or not glyph.push or not hits or #hits == 0) then
		return ret
	end

	-- the farthest first, so the ones behind get out of the way of the ones in front
	local from, entries = getCreaturePosition(cid), {}
	for _, tid in ipairs(hits) do
		if(isCreature(tid) and getCreatureHealth(tid) > 0) then
			table.insert(entries, {id = tid, distance = getDistanceBetween(from, getCreaturePosition(tid))})
		end
	end

	table.sort(entries, function(a, b) return a.distance > b.distance end)
	for _, entry in ipairs(entries) do
		if(isCreature(entry.id)) then
			Push.away(cid, entry.id, glyph.push.chance)
		end
	end

	return ret
end

function onCastSpell(cid, var)
	fervorMult[cid] = Paladin.finisher(cid, KEY, 0.2)
	local ret = cast(cid, var)
	fervorMult[cid] = nil
	return ret
end
