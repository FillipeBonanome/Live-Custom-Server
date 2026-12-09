-- Stone Aura: a ring of stones circles you for 15s and hurts every enemy around you once a second (power x 0.2 to 0.3, physical or half gem element).
-- It costs mana every second (8 per stack). Casting it again renews the 15s, adds 1 stack, makes the area bigger and the cost per second bigger.
-- Stacks: up to 2 + magic level / 20. Radius: 1 tile with 1 stack, +1 tile for every 2 stacks (up to 5). The aura ends if you run out of mana.
-- The buff "Stone Aura" in !buffs holds the stacks and the time; the loop below only reads it.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.lean     = {percent}   efficiency: the cost per second is `percent`% smaller
--   glyph.crushing = {damage}    damage: the area stays at radius 1 whatever the stacks; every stack beyond the first adds `damage` (0.35 = +35%) to the hits
local config = {
	damage = {0.2, 0.3}, duration = 15000, interval = 1000,
	manaPerStack = 8, baseStacks = 2, magicLevelPerStack = 20,
	baseRadius = 1, stacksPerRadius = 2, maxRadius = 5
}

local category = "Stone Aura"
local tokens = {} -- cid -> id of the running loop (a new cast starts a new loop and the old one stops)
local lastToken = 0

local function maxStacks(cid)
	return config.baseStacks + math.floor(getPlayerMagLevel(cid) / config.magicLevelPerStack)
end

local function radiusFor(stacks, glyph)
	if(glyph and glyph.crushing) then
		return config.baseRadius
	end

	return math.min(config.maxRadius, config.baseRadius + math.floor(stacks / config.stacksPerRadius))
end

local function costFor(stacks, glyph)
	local cost = config.manaPerStack * stacks
	if(glyph and glyph.lean) then
		cost = cost * (100 - glyph.lean.percent) / 100
	end

	return math.max(1, math.ceil(cost))
end

local function describe(stacks, radius, cost, glyph)
	local text = "Stones around you hurt nearby enemies every second. Radius " .. radius .. ", " .. cost .. " mana per second."
	if(glyph and glyph.crushing and stacks > 1) then
		text = text .. " +" .. math.floor(glyph.crushing.damage * (stacks - 1) * 100 + 0.5) .. "% damage."
	end

	return text
end

local function stop(cid, token, message)
	if(tokens[cid] ~= token) then
		return
	end

	tokens[cid] = nil
	if(isCreature(cid)) then
		removeCreatureBuff(cid, category)
		if(message) then
			doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, message)
		end
	end
end

local function tick(cid, token)
	if(tokens[cid] ~= token) then
		return
	end

	if(not isPlayer(cid) or getCreatureHealth(cid) <= 0 or not hasCreatureBuff(cid, category)) then
		tokens[cid] = nil
		return
	end

	local glyph = Geomancer.peek(cid, "stone aura") -- (peek: the loop must not replace the glyph of the spell being cast)
	local stacks = getCreatureBuffStacks(cid, category)
	local radius, cost = radiusFor(stacks, glyph), costFor(stacks, glyph)

	if(getCreatureMana(cid) < cost) then
		stop(cid, token, "Your Stone Aura fades: not enough mana.")
		return
	end

	doCreatureAddMana(cid, -cost, false)

	local center = getCreaturePosition(cid)
	local gem = Geomancer.gem(cid)
	local multiplier = 1
	if(glyph and glyph.crushing) then
		multiplier = 1 + glyph.crushing.damage * (stacks - 1)
	end

	-- the stones: the ring at the border of the area and a few inside it
	local tiles = {}
	for x = -radius, radius do
		for y = -radius, radius do
			local pos = {x = center.x + x, y = center.y + y, z = center.z}
			if(type(getTileInfo(pos)) == "table" and isSightClear(center, pos, true)) then
				table.insert(tiles, pos)
				local border = math.max(math.abs(x), math.abs(y)) == radius
				if((border and math.random(100) <= 50) or (not border and math.random(100) <= 10)) then
					doSendMagicEffect(pos, CONST_ME_STONES)
				end
			end
		end
	end

	if(gem) then
		doSendMagicEffect(center, gem.area)
	end

	Geomancer.run(cid, "stone aura", function() -- the nodes of the tree (edge, gemmed...) count in the hits
		for _, tid in ipairs(Attacks.enemiesOn(cid, tiles, center, radius)) do
			Geomancer.hit(cid, tid, config.damage[1], config.damage[2], {multiplier = multiplier})
		end
	end)

	addEvent(tick, config.interval, cid, token)
end

function onCastSpell(cid, var)
	local glyph = Geomancer.glyph(cid, "stone aura")
	local stacks = math.min(getCreatureBuffStacks(cid, category) + 1, maxStacks(cid))
	local radius, cost = radiusFor(stacks, glyph), costFor(stacks, glyph)

	-- stackable buff: adds 1 stack (up to the limit) and renews the duration
	addCreatureBuff(cid, {
		name = category, category = category, duration = config.duration, stackable = true, maxStacks = maxStacks(cid),
		description = describe(stacks, radius, cost, glyph)
	})

	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Stone Aura: " .. stacks .. "/" .. maxStacks(cid) .. " stacks, radius " .. radius .. ", " .. cost .. " mana per second.")
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_GROUNDSHAKER)
	Geomancer.cast(cid)

	lastToken = lastToken + 1
	tokens[cid] = lastToken
	tick(cid, lastToken)
	return true
end
