-- Tail Sweep: you spin and the tail hits every enemy around you (3x3), power x 0.7 to 1.1.
-- fire: an explosion 0.6s later (power x 0.4 to 0.6) | ice: 2 stacks of frost (the third freezes) | poison: a toxic cloud for 3s
-- death: decay, and the enemies up to 3 sqm away are pulled 1 sqm towards you.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.whip = {radius}              the spin reaches `radius` sqm around you
--   glyph.coil = {slow, duration}      the enemies hit are slowed by `slow` (0.4 = 40%) for `duration` ms
local config = {damage = {0.7, 1.1}, explosion = {0.4, 0.6}, cloud = {0.15, 0.25}, cloudTicks = 3, pullRange = 3}

local function pull(cid)
	local from = getCreaturePosition(cid)
	for _, tid in ipairs(DragonKnight.enemies(cid, from, config.pullRange)) do
		local pos = getCreaturePosition(tid)
		local distance = getDistanceBetween(from, pos)
		if(distance >= 2) then
			local step = {
				x = pos.x + (from.x > pos.x and 1 or (from.x < pos.x and -1 or 0)),
				y = pos.y + (from.y > pos.y and 1 or (from.y < pos.y and -1 or 0)), z = pos.z
			}
			if(doTileQueryAdd(tid, step, 0, false) == RETURNVALUE_NOERROR) then
				doTeleportThing(tid, step, true)
				doSendMagicEffect(step, CONST_ME_MORTAREA)
			end
		end
	end
end

function onCastSpell(cid, var)
	DragonKnight.cast(cid, "tail sweep") -- skill tree (data/lib/403-dragonknight.lua)
	local from = getCreaturePosition(cid)
	local bond = DragonKnight.bond(cid)
	local def = DragonKnight.def(cid)
	local glyph = DragonKnight.glyph(cid, "tail sweep")
	local radius = (glyph and glyph.whip and glyph.whip.radius) or 1
	local tiles = DragonKnight.disc(from, radius, from)
	DragonKnight.effectOn(tiles, def.area)
	local enemies = DragonKnight.enemies(cid, from, radius)
	DragonKnight.areaHit(cid, enemies, config.damage[1], config.damage[2], {intensity = bond == "ice" and 2 or nil})
	if(glyph and glyph.coil) then
		for _, tid in ipairs(enemies) do
			if(isCreature(tid) and getCreatureHealth(tid) > 0) then
				Glyphs.paralyze(cid, tid, glyph.coil.slow, glyph.coil.duration)
			end
		end
	end

	DragonKnight.strike(cid, "tail sweep", enemies)

	if(bond == "fire") then
		addEvent(function(id, center)
			if(isCreature(id)) then
				DragonKnight.select(id, "tail sweep") -- skill tree: the explosion runs in an addEvent
				doSendMagicEffect(center, CONST_ME_FIREATTACK)
				DragonKnight.areaHit(id, DragonKnight.enemies(id, center, 1), config.explosion[1], config.explosion[2], {plain = true})
			end
		end, 600, cid, from)
	elseif(bond == "poison") then
		DragonKnight.zone{cid = cid, tiles = tiles, center = from, radius = radius, bond = "poison", ticks = config.cloudTicks, interval = 1000,
			damage = config.cloud, options = {intensity = 0}}
	elseif(bond == "death") then
		pull(cid)
	end

	return true
end
