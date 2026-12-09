-- Radiant Strike: a cheap strike of holy light with the weapon in your hands (any weapon). Builder: gives 2 Fervor.
-- Damage = level / 5 + power * 0.7 to 1.1, power = weapon skill + weapon attack (data/lib/384-paladin.lua).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.damage  multiplier of every hit (applied by SpellBalance)
--   glyph.multi   = {hits, interval}: the strike repeats on the same target every `interval` ms (each hit gives 1 Fervor instead of 2)
--   glyph.resist  = {percent, duration}: lowers the holy resistance of the monster (before the hit)
local KEY = "paladin/radiant strike"

local function strike(cid, target, fervor)
	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	if(Paladin.stance(cid) == "sentinel" or getDistanceBetween(from, to) > 1) then
		doSendDistanceShoot(from, to, CONST_ANI_SMALLHOLY)
	end

	local min, max = Paladin.values(cid, 0.7, 1.1)
	if(not Paladin.hit(cid, KEY, target, min, max, COMBAT_HOLYDAMAGE, CONST_ME_HOLYDAMAGE)) then
		return false
	end

	Paladin.gain(cid, fervor)
	return true
end

local function repeatStrike(cid, target, left, interval)
	if(not isCreature(cid) or getCreatureHealth(cid) <= 0 or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return
	end

	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	if(from.z ~= to.z or getDistanceBetween(from, to) > 5 or not isSightClear(from, to, true)) then
		return
	end

	strike(cid, target, 1)
	if(left > 1) then
		addEvent(repeatStrike, interval, cid, target, left - 1, interval)
	end
end

function onCastSpell(cid, var)
	local target = Paladin.target(cid, 4)
	if(not target) then
		return false
	end

	local glyph = Glyphs.get(cid, KEY)
	if(glyph and glyph.resist and Glyphs.reduceResistance(target, COMBAT_HOLYDAMAGE, glyph.resist.percent, glyph.resist.duration)) then
		doSendMagicEffect(getCreaturePosition(target), CONST_ME_HOLYAREA)
	end

	local multi = glyph and glyph.multi
	if(not strike(cid, target, multi and 1 or 2)) then
		return false
	end

	Paladin.cast(cid, KEY)
	Paladin.strike(cid, KEY, {target}, {0.7, 1.1})

	if(multi and multi.hits > 1) then
		addEvent(repeatStrike, multi.interval, cid, target, multi.hits - 1, multi.interval)
	end

	return true
end
