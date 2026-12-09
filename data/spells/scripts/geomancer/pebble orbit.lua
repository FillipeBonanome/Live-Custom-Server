-- Pebble Orbit: a small pebble circles you (the 8 tiles around you, one step every 0.25s) for 20s. An enemy standing on the tile the pebble crosses
-- takes power x 0.15 to 0.22 (physical or half gem element): a weak, free guard for the Geomancer base.
-- The buff "Pebble Orbit" in !buffs holds the time; the loop only reads it. Casting it again restarts it.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.twin  = {pebbles}      area: `pebbles` pebbles circle you (evenly spaced) instead of one
--   glyph.heavy = {damage, slow} control: every hit is `damage` times bigger and slows the enemy by `slow` (0 to 1) for 1.5s
local config = {damage = {0.15, 0.22}, duration = 20000, step = 250}

local category = "Pebble Orbit"
local tokens = {}
local lastToken = 0
local ring = {{0, -1}, {1, -1}, {1, 0}, {1, 1}, {0, 1}, {-1, 1}, {-1, 0}, {-1, -1}}

local function tick(cid, token, index)
	if(tokens[cid] ~= token) then
		return
	end

	if(not isPlayer(cid) or getCreatureHealth(cid) <= 0 or not hasCreatureBuff(cid, category)) then
		tokens[cid] = nil
		return
	end

	local glyph = Geomancer.peek(cid, "pebble orbit") -- (peek: the loop must not replace the glyph of the spell being cast)
	local pebbles = glyph and glyph.twin and glyph.twin.pebbles or 1
	local center = getCreaturePosition(cid)
	local gem = Geomancer.gem(cid)

	Geomancer.run(cid, "pebble orbit", function() for k = 0, pebbles - 1 do
		local offset = ring[((index - 1 + math.floor(k * 8 / pebbles)) % 8) + 1]
		local pos = {x = center.x + offset[1], y = center.y + offset[2], z = center.z}
		if(type(getTileInfo(pos)) == "table" and isSightClear(center, pos, true)) then
			doSendMagicEffect(pos, CONST_ME_STONES)
			for _, tid in ipairs(Attacks.enemiesOn(cid, {pos}, pos, 1)) do
				local multiplier = glyph and glyph.heavy and glyph.heavy.damage or 1
				if(Geomancer.hit(cid, tid, config.damage[1], config.damage[2], {multiplier = multiplier, effect = CONST_ME_HITAREA}) and glyph and glyph.heavy and isCreature(tid)) then
					Geomancer.slow(tid, glyph.heavy.slow, 1500)
				end
			end
		end
	end end)

	addEvent(tick, config.step, cid, token, index % 8 + 1)
end

function onCastSpell(cid, var)
	local glyph = Geomancer.glyph(cid, "pebble orbit")
	local pebbles = glyph and glyph.twin and glyph.twin.pebbles or 1

	addCreatureBuff(cid, {
		name = category, category = category, duration = config.duration,
		description = pebbles .. (pebbles > 1 and " pebbles circle" or " pebble circles") .. " you and hurt the enemies they cross."
	})

	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_GROUNDSHAKER)
	Geomancer.cast(cid)
	lastToken = lastToken + 1
	tokens[cid] = lastToken
	tick(cid, lastToken, 1)
	return true
end
