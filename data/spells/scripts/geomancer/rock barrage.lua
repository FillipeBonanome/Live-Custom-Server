-- Rock Barrage: a rain of rocks falls on a 3x3 area centered on the target (range 5), power x 0.9 to 1.3 on every enemy inside.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide  = {radius, damage}  area: the area is a square of radius `radius` (2 = 5x5) and each hit deals `damage` times the normal
--   glyph.daze  = {ms}              control: every enemy hit is stunned for `ms`
local config = {damage = {0.9, 1.3}, range = 5, radius = 1}

function onCastSpell(cid, var)
	local target = Geomancer.target(cid, config.range)
	if(not target) then
		return false
	end

	local glyph = Geomancer.glyph(cid, "rock barrage")
	local radius = glyph and glyph.wide and glyph.wide.radius or config.radius
	local multiplier = glyph and glyph.wide and glyph.wide.damage or 1
	local center = getCreaturePosition(target)
	local from = getCreaturePosition(cid)
	local gem = Geomancer.gem(cid)

	doSendDistanceShoot(from, center, CONST_ANI_LARGEROCK)
	local tiles = {}
	for x = -radius, radius do
		for y = -radius, radius do
			local pos = {x = center.x + x, y = center.y + y, z = center.z}
			if(type(getTileInfo(pos)) == "table" and isSightClear(center, pos, true)) then
				table.insert(tiles, pos)
				addEvent(function()
					doSendMagicEffect(pos, math.random(100) <= 50 and CONST_ME_STONES or CONST_ME_GROUNDSHAKER)
					if(gem) then
						doSendMagicEffect(pos, gem.area)
					end
				end, 150 + math.random(0, 250))
			end
		end
	end

	addEvent(function()
		if(not isCreature(cid)) then
			return
		end

		local enemies = Attacks.enemiesOn(cid, tiles, center, radius)
		for _, tid in ipairs(enemies) do
			if(Geomancer.hit(cid, tid, config.damage[1], config.damage[2], {multiplier = multiplier, effect = CONST_ME_BLOCKHIT}) and glyph and glyph.daze and isCreature(tid)) then
				Geomancer.stun(tid, glyph.daze.ms)
			end
		end

		Geomancer.strike(cid, enemies, config.damage) -- tree
	end, 300)
	Geomancer.cast(cid)
	return true
end
