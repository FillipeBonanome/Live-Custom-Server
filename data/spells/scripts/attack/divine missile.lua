-- Finisher of the Paladin (any weapon): spends all the Fervor, +30% damage per stack. See data/lib/384-paladin.lua.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.damage  multiplier of every hit (applied by SpellBalance)
--   glyph.multi   = {hits, interval}: the missile repeats on the same target (or tile) every `interval` ms
--   glyph.resist  = {percent, duration}: lowers the holy resistance of the monster (before the hit)
local KEY = "attack/divine missile"

local fervorMult = {} -- caster -> multiplier of the cast in progress (Fervor spent)
local listOfCast = {} -- caster -> the creatures hit by the first missile (for the nodes of the skill tree)

local function onTarget(cid, target)
	if(listOfCast[cid] and Glyphs.isEnemy(cid, target)) then
		table.insert(listOfCast[cid], target)
	end

	return true
end

local combat = createCombatObject()
setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_HOLYDAMAGE)
setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_HOLYDAMAGE)
setCombatParam(combat, COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_SMALLHOLY)
-- power of the weapon (skill + attack), +30% per Fervor stack spent
Glyphs.setCallback(combat, CALLBACK_PARAM_SKILLVALUE, function(cid, level, skill, attack, factor)
	local power, mult = skill + attack, Paladin.damageMultiplier(cid) * (fervorMult[cid] or 1)
	return -(power * 0.6 + level / 5) * mult, -(power * 1.0 + level / 5) * mult
end)
Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETCREATURE, onTarget)

-- repeated missile: same target, or the tile that was aimed at when there was no target
local function strike(cid, target, pos, left, interval)
	if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	if(target > 0) then
		if(not isCreature(target) or getCreatureHealth(target) <= 0) then
			return
		end

		local from, to = getCreaturePosition(cid), getCreaturePosition(target)
		if(from.z ~= to.z or getDistanceBetween(from, to) > 6) then
			return
		end

		if(isSightClear(from, to, true)) then
			doCombat(cid, combat, numberToVariant(target))
		end
	else
		doCombat(cid, combat, positionToVariant(pos))
	end

	if(left > 1) then
		addEvent(strike, interval, cid, target, pos, left - 1, interval)
	end
end

local function cast(cid, var)
	local glyph = Glyphs.get(cid, KEY)
	if(not glyph) then
		return doCombat(cid, combat, var)
	end

	local target = (glyph.multi or glyph.resist) and Glyphs.aimed(var) or 0
	local pos = target == 0 and glyph.multi and variantToPosition(var) or nil

	if(target > 0 and glyph.resist and Glyphs.reduceResistance(target, COMBAT_HOLYDAMAGE, glyph.resist.percent, glyph.resist.duration)) then
		doSendMagicEffect(getCreaturePosition(target), CONST_ME_HOLYAREA)
	end

	local ret = doCombat(cid, combat, var)
	if(ret and glyph.multi and glyph.multi.hits > 1 and (target > 0 or pos)) then
		addEvent(strike, glyph.multi.interval, cid, target, pos, glyph.multi.hits - 1, glyph.multi.interval)
	end

	return ret
end

function onCastSpell(cid, var)
	fervorMult[cid] = Paladin.finisher(cid, KEY, 0.3)
	listOfCast[cid] = {}
	local ret = cast(cid, var)
	local list = listOfCast[cid]
	listOfCast[cid] = nil
	if(ret) then
		Paladin.cast(cid, KEY)
		Paladin.strike(cid, KEY, list, {0.6, 1.0})
	end

	return ret
end
