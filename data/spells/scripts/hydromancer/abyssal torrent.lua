-- Abyssal Torrent: the sea falls on your target (range 5, 3x3 around it): drown damage level/5 + magic level x 1.5 to 2.2, +60% for each stack of
-- Drowning the enemy had. It SPENDS the stacks.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.crush = {damage}   `damage` times the damage
--   glyph.linger = {keep}    `keep` (0 to 1) of the stacks stay on the enemy
local config = {range = 5, damage = {1.5, 2.2}, perStack = 0.6}

function onCastSpell(cid, var)
	local target = Hydromancer.target(cid, config.range)
	if(not target) then
		return false
	end

	local glyph = Hydromancer.glyph(cid, "abyssal torrent")
	local base = (glyph and glyph.crush and glyph.crush.damage) or 1
	local center = getCreaturePosition(target)
	Hydromancer.effectOn(Hydromancer.disc(center, 1, center), CONST_ME_WATERSPLASH)
	doSendMagicEffect(center, CONST_ME_BUBBLES)
	for _, tid in ipairs(Hydromancer.enemies(cid, center, 1, target)) do
		local stacks = Hydromancer.stacks(tid)
		Hydromancer.hit(cid, tid, config.damage[1], config.damage[2], {mult = base * (1 + config.perStack * stacks), noStack = true})
		Hydromancer.clearStacks(tid)
		if(glyph and glyph.linger and isCreature(tid) and getCreatureHealth(tid) > 0) then
			local keep = math.floor(stacks * glyph.linger.keep)
			if(keep > 0) then
				Hydromancer.addStacks(cid, tid, keep)
			end
		end
	end

	return true
end
