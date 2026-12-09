-- Abyssal Torrent: the sea falls on your target (range 5) and keeps crushing it. The area is a circle (radius 4) around the target and lasts 4.8s:
--   * first hit: drown damage level/5 + magic level x 1.0 to 1.5, +60% for each stack of Drowning the enemy had. It SPENDS the stacks.
--   * then every 600 ms (8 ticks): level/5 + magic level x 0.25 to 0.35 on every enemy in the area, and they are pulled 1 sqm towards the center
--     (they stop next to it). Bosses are not pulled.
--   * effect: a spiral of CONST_ANI_SMALLICE closes from the outer ring to the center on every tick.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.crush = {damage}   `damage` times the damage (first hit and ticks)
--   glyph.linger = {keep}    `keep` (0 to 1) of the stacks stay on the enemy after the first hit
local config = {range = 5, radius = 4, first = {1.0, 1.5}, tick = {0.25, 0.35}, perStack = 0.6, ticks = 8, interval = 600, sqm = 1, spiralStep = 8}

-- the area is a circle (the square of side 2*radius+1 without its corners: dx² + dy² <= radius² + 1, 69 tiles for radius 4). The spiral
-- goes through the rings (by max(|dx|, |dy|)) from the outermost to the center, each ring clockwise from the top
local function circle(center)
	local tiles = {}
	for _, pos in ipairs(Hydromancer.disc(center, config.radius, center)) do
		local dx, dy = pos.x - center.x, pos.y - center.y
		if(dx * dx + dy * dy <= config.radius * config.radius + 1) then
			table.insert(tiles, pos)
		end
	end

	return tiles
end

local spirals = {}
local function spiralOf(radius)
	if(spirals[radius]) then
		return spirals[radius]
	end

	local list = {}
	for dx = -radius, radius do
		for dy = -radius, radius do
			if(dx * dx + dy * dy <= radius * radius + 1) then
				local angle = math.atan2(dx, -dy)
				if(angle < 0) then
					angle = angle + 2 * math.pi
				end

				table.insert(list, {dx, dy, math.max(math.abs(dx), math.abs(dy)), angle})
			end
		end
	end

	table.sort(list, function(a, b)
		if(a[3] ~= b[3]) then
			return a[3] > b[3]
		end

		return a[4] < b[4]
	end)
	spirals[radius] = list
	return list
end

local function spiralEffect(center)
	local spiral = spiralOf(config.radius)
	for i = 1, #spiral - 1 do
		addEvent(function()
			local from = {x = center.x + spiral[i][1], y = center.y + spiral[i][2], z = center.z}
			local to = {x = center.x + spiral[i + 1][1], y = center.y + spiral[i + 1][2], z = center.z}
			if(type(getTileInfo(from)) == "table" and type(getTileInfo(to)) == "table") then
				doSendDistanceShoot(from, to, CONST_ANI_SMALLICE)
			end
		end, (i - 1) * config.spiralStep)
	end
end

function onCastSpell(cid, var)
	local target = Hydromancer.target(cid, config.range)
	if(not target) then
		return false
	end

	Hydromancer.cast(cid, "abyssal torrent") -- skill tree (data/lib/403-hydromancer.lua)
	local glyph = Hydromancer.glyph(cid, "abyssal torrent")
	local snapshot = Hydromancer.current -- the pulses run in addEvents: the spell of the nodes is selected again on every one
	local base = (glyph and glyph.crush and glyph.crush.damage) or 1
	local center = getCreaturePosition(target)
	center = {x = center.x, y = center.y, z = center.z}
	local tiles = circle(center)

	local function tick(left, first)
		if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
			return
		end

		if(snapshot) then
			Hydromancer.restore(snapshot)
		end

		Hydromancer.effectOn(tiles, CONST_ME_WATERSPLASH)
		doSendMagicEffect(center, CONST_ME_BUBBLES)
		spiralEffect(center)
		local enemies = Hydromancer.enemiesOn(cid, tiles, center, config.radius)
		for _, tid in ipairs(enemies) do
			if(first) then
				local stacks = Hydromancer.stacks(tid)
				Hydromancer.hit(cid, tid, config.first[1], config.first[2], {mult = base * (1 + config.perStack * stacks), noStack = true})
				Hydromancer.clearStacks(tid)
				if(glyph and glyph.linger and isCreature(tid) and getCreatureHealth(tid) > 0) then
					local keep = math.floor(stacks * glyph.linger.keep)
					if(keep > 0) then
						Hydromancer.addStacks(cid, tid, keep)
					end
				end
			else
				Hydromancer.hit(cid, tid, config.tick[1], config.tick[2], {mult = base, noStack = true})
			end

			if(isCreature(tid) and getCreatureHealth(tid) > 0) then
				Hydromancer.pull(cid, tid, config.sqm, center)
			end
		end

		Hydromancer.strike(cid, "abyssal torrent", enemies) -- the nodes of this spell only debuff the enemies (no mana or health per hit: it pulses)

		if(left > 0) then
			addEvent(tick, config.interval, left - 1, false)
		end
	end

	doSendDistanceShoot(getCreaturePosition(cid), center, CONST_ANI_SMALLICE)
	tick(config.ticks, true)
	return true
end
