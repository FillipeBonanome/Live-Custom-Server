-- Strong Ethereal Spear: a heavier Ethereal Spear (longer range, longer cooldown, about twice the damage).
-- Finisher of the Paladin (any weapon): spends the Fervor, +30% damage per stack; +50% against a target with 30% health or less. See data/lib/384-paladin.lua.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.damage  multiplier of the hit (applied by SpellBalance)
--   glyph.pierce  = {length}           the spear goes through the target and hits everything on the line, up to `length` sqm
--   glyph.resist  = {percent, duration} lowers the physical resistance of the monster (before the hit)
local KEY = "attack/strong ethereal spear"

local fervorMult = {} -- caster -> multiplier of the cast in progress (Fervor spent and execution bonus)
local listOfCast = {} -- caster -> the creatures hit (for the nodes of the skill tree)

local function onTarget(cid, target)
	if(listOfCast[cid] and Glyphs.isEnemy(cid, target)) then
		table.insert(listOfCast[cid], target)
	end

	return true
end

local function build(distance)
	local combat = createCombatObject()
	setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
	setCombatParam(combat, COMBAT_PARAM_BLOCKARMOR, true)
	if(distance) then
		setCombatParam(combat, COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_ETHEREALSPEAR)
	end

	Glyphs.setCallback(combat, CALLBACK_PARAM_SKILLVALUE, function(cid, level, skill, attack, factor)
		local power, mult = skill + attack, Paladin.damageMultiplier(cid) * (fervorMult[cid] or 1)
		return -(power * 0.6 + level / 5) * mult, -(power * 1.8 + level / 5) * mult
	end)
	Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETCREATURE, onTarget)
	return combat
end

local combat = build(true)
local lineCombat = build(false) -- hits one tile; the shot is drawn once by the script

-- finisher: spends all the Fervor (+30% damage per stack) and deals +50% to a target with 30% health or less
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

	if(glyph and glyph.resist) then
		local target = Glyphs.aimed(var)
		if(target > 0 and Glyphs.reduceResistance(target, COMBAT_PHYSICALDAMAGE, glyph.resist.percent, glyph.resist.duration)) then
			doSendMagicEffect(getCreaturePosition(target), CONST_ME_BLOCKHIT)
		end
	end

	return doCombat(cid, combat, var)
end

function onCastSpell(cid, var)
	local mult = Paladin.finisher(cid, KEY, 0.3)
	local target = Glyphs.aimed(var)
	if(target > 0 and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * 30) then
		mult = mult * 1.5
	end

	fervorMult[cid] = mult
	listOfCast[cid] = {}
	local ret = cast(cid, var)
	local list = listOfCast[cid]
	listOfCast[cid] = nil
	fervorMult[cid] = nil
	if(ret) then
		Paladin.cast(cid, KEY)
		Paladin.strike(cid, KEY, list, {0.6, 1.8})
	end

	return ret
end
