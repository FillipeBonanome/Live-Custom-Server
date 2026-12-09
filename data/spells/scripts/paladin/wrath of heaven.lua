-- Wrath of Heaven: the ultimate finisher. Needs at least 3 Fervor and spends all of it: holy light falls over a 5x5 area around the target
-- (range 6). Damage = level / 5 + power * 1.6 to 2.4, +35% per Fervor stack (5 stacks = +175%).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.echo   = {delay, percent}      a second fall of light on the same area `delay` ms later, with `percent`% of the damage
--   glyph.resist = {percent, duration}   monsters hit lose holy resistance (before the hit)
local KEY = "paladin/wrath of heaven"
local RADIUS = 2

local function fall(cid, pos, min, max, resist)
	if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	for x = -RADIUS, RADIUS do
		for y = -RADIUS, RADIUS do
			local tile = {x = pos.x + x, y = pos.y + y, z = pos.z}
			local info = getTileInfo(tile)
			if(type(info) == "table" and not info.protection) then
				doSendMagicEffect(tile, CONST_ME_HOLYAREA)
			end
		end
	end

	if(resist) then
		for _, tid in ipairs(Paladin.enemies(cid, pos, RADIUS)) do
			Glyphs.reduceResistance(tid, COMBAT_HOLYDAMAGE, resist.percent, resist.duration)
		end
	end

	Paladin.areaHit(cid, KEY, pos, RADIUS, min, max, COMBAT_HOLYDAMAGE, CONST_ME_HOLYDAMAGE)
end

function onCastSpell(cid, var)
	if(Paladin.fervor(cid) < 3) then
		doPlayerSendCancel(cid, "You need at least 3 Fervor.")
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
		return false
	end

	local target = Paladin.target(cid, 6)
	if(not target) then
		return false
	end

	local glyph = Glyphs.get(cid, KEY)
	local mult = Paladin.finisher(cid, KEY, 0.35)
	local min, max = Paladin.values(cid, 1.6, 2.4)
	local pos = getCreaturePosition(target)
	pos = {x = pos.x, y = pos.y, z = pos.z}
	local list = Paladin.enemies(cid, pos, RADIUS)

	doSendDistanceShoot(getCreaturePosition(cid), pos, CONST_ANI_HOLY)
	fall(cid, pos, min * mult, max * mult, glyph and glyph.resist)
	Paladin.cast(cid, KEY)
	Paladin.strike(cid, KEY, list, {1.6, 2.4})

	if(glyph and glyph.echo) then
		local share = glyph.echo.percent / 100
		addEvent(fall, glyph.echo.delay, cid, pos, min * mult * share, max * mult * share, nil)
	end

	return true
end
