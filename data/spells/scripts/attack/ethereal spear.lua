-- Builder of the Paladin (any weapon): physical damage = weapon skill + weapon attack, +2 Fervor. See data/lib/384-paladin.lua.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.pierce  = {length}          the spear goes through the target and hits everything on the line, up to `length` sqm
--   glyph.execute = {below, damage}   the hit deals `damage` times more against a target with `below`% of its health or less
local KEY = "attack/ethereal spear"

local listOfCast = {} -- caster -> the creatures hit (for the nodes of the skill tree)

local function onTarget(cid, target)
	if(listOfCast[cid] and Glyphs.isEnemy(cid, target)) then
		table.insert(listOfCast[cid], target)
	end

	return true
end

local function build(scale, distance)
	local combat = createCombatObject()
	setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
	setCombatParam(combat, COMBAT_PARAM_BLOCKARMOR, true)
	if(distance) then
		setCombatParam(combat, COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_ETHEREALSPEAR)
	end

	-- power = skill of the weapon in the hands + its attack (any weapon works)
	Glyphs.setCallback(combat, CALLBACK_PARAM_SKILLVALUE, function(cid, level, skill, attack, factor)
		local power, mult = skill + attack, Paladin.damageMultiplier(cid) * scale
		return -(power * 0.3 + level / 5) * mult, -(power * 0.9 + level / 5) * mult
	end)
	Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETCREATURE, onTarget)
	return combat
end

local combat = build(1, true)
-- the extra damage of the execute (glyph B, changed by the nodes of the tree): one combat for each value
local executeCombats = {}
local function executeCombatFor(damage)
	local id = math.floor(damage * 100 + 0.5)
	if(not executeCombats[id]) then
		executeCombats[id] = build(id / 100, true)
	end

	return executeCombats[id]
end
local lineCombat = build(1, false) -- hits one tile; the shot is drawn once by the script

local function cast(cid, var)
	local glyph = Glyphs.get(cid, KEY)
	if(glyph and glyph.pierce) then
		local from = getCreaturePosition(cid)
		local target = Glyphs.aimed(var)
		local aim = target > 0 and getCreaturePosition(target) or variantToPosition(var)
		if(not aim or not aim.x or aim.x == 0) then
			return false
		end

		local list = Glyphs.linePositions(from, aim, glyph.pierce.length)
		for _, pos in ipairs(list) do
			doCombat(cid, lineCombat, positionToVariant(pos))
		end

		if(#list > 0) then
			doSendDistanceShoot(from, list[#list], CONST_ANI_ETHEREALSPEAR)
		end

		return true
	end

	if(glyph and glyph.execute) then
		local target = Glyphs.aimed(var)
		if(target > 0 and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * glyph.execute.below) then
			return doCombat(cid, executeCombatFor(glyph.execute.damage), var)
		end
	end

	return doCombat(cid, combat, var)
end

-- builder: a hit that hurts gives 2 Fervor (the basic attacks give 1 each)
function onCastSpell(cid, var)
	listOfCast[cid] = {}
	local ret = cast(cid, var)
	local list = listOfCast[cid]
	listOfCast[cid] = nil
	if(ret) then
		Paladin.gain(cid, 2)
		Paladin.cast(cid, KEY)
		Paladin.strike(cid, KEY, list, {0.3, 0.9})
	end

	return ret
end
