-- Boulder Throw: hurls a huge boulder at one target (range 5), power x 2.0 to 2.8 (physical or half gem element). Slow to recover: a heavy hit.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.heavy  = {damage}             single target damage: the boulder deals `damage` times more
--   glyph.shatter = {percent, duration} debuff: the monster loses `percent` resistance to every element for `duration` ms (before the hit)
local config = {damage = {2.0, 2.8}, range = 5}

function onCastSpell(cid, var)
	local target = Geomancer.target(cid, config.range)
	if(not target) then
		return false
	end

	local glyph = Geomancer.glyph(cid, "boulder throw")
	if(glyph and glyph.shatter) then
		Geomancer.weaken(target, glyph.shatter.percent, glyph.shatter.duration)
	end

	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	doSendDistanceShoot(from, to, CONST_ANI_LARGEROCK)
	addEvent(function()
		if(isCreature(cid) and isCreature(target)) then
			local pos = getCreaturePosition(target)
			doSendMagicEffect(pos, CONST_ME_GROUNDSHAKER)
			Geomancer.hit(cid, target, config.damage[1], config.damage[2], {multiplier = glyph and glyph.heavy and glyph.heavy.damage or 1, effect = CONST_ME_STONES})
			Geomancer.strike(cid, {target}, config.damage) -- tree
		end
	end, 200)
	Geomancer.cast(cid)
	return true
end
