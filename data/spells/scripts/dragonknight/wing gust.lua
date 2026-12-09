-- Wing Gust (only in Dragon Form): a gust of the wings in 5x5 around you, power x 1.0 to 1.5, that pushes the enemies 2 sqm away and applies the status of the bond.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.hurricane = {radius, push}   the gust reaches `radius` sqm and pushes `push` sqm
--   glyph.gale      = {damage, fury}   `damage` times the damage and `fury` extra fury
local config = {radius = 2, damage = {1.0, 1.5}, push = 2}

local function pushAway(from, tid, push)
	local pos = getCreaturePosition(tid)
	local sx = pos.x > from.x and 1 or (pos.x < from.x and -1 or 0)
	local sy = pos.y > from.y and 1 or (pos.y < from.y and -1 or 0)
	for i = push, 1, -1 do
		local dest = {x = pos.x + sx * i, y = pos.y + sy * i, z = pos.z}
		if(isSightClear(pos, dest, true) and doTileQueryAdd(tid, dest, 0, false) == RETURNVALUE_NOERROR) then
			doTeleportThing(tid, dest, true)
			return
		end
	end
end

function onCastSpell(cid, var)
	if(not DragonKnight.inForm(cid)) then
		return DragonKnight.cancel(cid, "You need to be in Dragon Form.")
	end

	DragonKnight.cast(cid, "wing gust") -- skill tree (data/lib/403-dragonknight.lua)
	local from = getCreaturePosition(cid)
	local def = DragonKnight.def(cid)
	local glyph = DragonKnight.glyph(cid, "wing gust")
	local radius = (glyph and glyph.hurricane and glyph.hurricane.radius) or config.radius
	local push = (glyph and glyph.hurricane and glyph.hurricane.push) or config.push
	local mult = glyph and glyph.gale and glyph.gale.damage or nil
	DragonKnight.effectOn(DragonKnight.disc(from, radius, from), def.area)
	local enemies = DragonKnight.enemies(cid, from, radius)
	for _, tid in ipairs(enemies) do
		DragonKnight.hit(cid, tid, config.damage[1], config.damage[2], {mult = mult})
		if(isCreature(tid) and getCreatureHealth(tid) > 0 and isMonster(tid)) then
			pushAway(from, tid, push)
		end
	end

	if(glyph and glyph.gale) then
		DragonKnight.addFury(cid, glyph.gale.fury)
	end

	DragonKnight.strike(cid, "wing gust", enemies)
	return true
end
