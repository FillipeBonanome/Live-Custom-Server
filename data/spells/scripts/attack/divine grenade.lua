-- Divine Grenade: a grenade of holy light thrown at the target; it explodes 2 seconds later on that spot (3x3), whoever is there.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.twin     = {delay, percent}         a second blast on the same spot `delay` ms after the first, with `percent`% of the damage
--   glyph.paralyze = {percent, duration}      every creature hit is slowed almost to a stop
local KEY = "attack/divine grenade"
local FUSE = 2000

local listOfBlast = {} -- caster -> the creatures hit by the blast in progress (for the nodes of the skill tree)

local function onTarget(cid, target)
	local glyph = Glyphs.get(cid, KEY)
	if(glyph and glyph.paralyze and Glyphs.isEnemy(cid, target)) then
		Glyphs.paralyze(cid, target, glyph.paralyze.percent, glyph.paralyze.duration)
	end

	if(listOfBlast[cid] and Glyphs.isEnemy(cid, target)) then
		table.insert(listOfBlast[cid], target)
	end

	return true
end

local fervorMult = {} -- caster -> multiplier of the blast in progress (Fervor spent when the grenade was thrown)

-- power of the weapon (skill + attack): damage between level / 5 + power * 1.2 and level / 5 + power * 1.9, scaled by `scale` (negative = damage)
local function build(scale)
	local combat = createCombatObject()
	setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_HOLYDAMAGE)
	setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_HOLYAREA)
	Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, function(cid, level, magic)
		local power, mult = Paladin.power(cid), Paladin.damageMultiplier(cid) * (fervorMult[cid] or 1)
		return (level / 5 + power * 1.2) * scale * mult, (level / 5 + power * 1.9) * scale * mult
	end)
	setCombatArea(combat, createCombatArea(AREA_SQUARE1X1))
	Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETCREATURE, onTarget)
	return combat
end

local combat = build(-1)
-- the second blast (glyph A, its share is changed by the nodes of the tree): one combat for each value
local twinCombats = {}
local function twinCombatFor(percent)
	if(not twinCombats[percent]) then
		twinCombats[percent] = build(-percent / 100)
	end

	return twinCombats[percent]
end

local function explode(cid, pos, twin, mult)
	if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	fervorMult[cid] = mult
	local glyph = Glyphs.get(cid, KEY)
	if(twin and not (glyph and glyph.twin)) then
		fervorMult[cid] = nil
		return
	end

	listOfBlast[cid] = {}
	doCombat(cid, twin and twinCombatFor(glyph.twin.percent) or combat, positionToVariant(pos))
	local list = listOfBlast[cid]
	listOfBlast[cid] = nil
	fervorMult[cid] = nil

	-- the nodes of the skill tree work on the first blast only
	if(not twin) then
		Paladin.strike(cid, KEY, list, {1.2, 1.9})
	end
end

function onCastSpell(cid, var)
	local target = Glyphs.aimed(var)
	local pos = target > 0 and getCreaturePosition(target) or variantToPosition(var)
	if(not pos or not pos.x or pos.x == 0) then
		return false
	end

	pos = {x = pos.x, y = pos.y, z = pos.z}
	-- finisher: spends all the Fervor, +15% damage per stack (the blasts keep the bonus of the moment of the throw)
	local mult = Paladin.finisher(cid, KEY, 0.15)
	Paladin.cast(cid, KEY)
	doSendDistanceShoot(getCreaturePosition(cid), pos, CONST_ANI_HOLY)
	doSendMagicEffect(pos, CONST_ME_HOLYDAMAGE)
	addEvent(explode, FUSE, cid, pos, false, mult)

	local glyph = Glyphs.get(cid, KEY)
	if(glyph and glyph.twin) then
		addEvent(explode, FUSE + glyph.twin.delay, cid, pos, true, mult)
	end

	return true
end
