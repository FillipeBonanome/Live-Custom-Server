-- Gravity Pull: the ground drags every monster within 5 tiles up to 4 tiles towards you (one tile every 150ms, stopping next to you) and hurts
-- them a little (power x 0.25 to 0.4). Bosses are not moved. Combine with Stone Aura, Tremor Wave or Stone Roar.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.bind   = {ms}         control: every creature pulled is stunned for `ms` when it arrives
--   glyph.crush  = {damage}     damage: the hit is `damage` times bigger
local config = {damage = {0.25, 0.4}, radius = 5, sqm = 4, arrive = 700}

function onCastSpell(cid, var)
	local glyph = Geomancer.glyph(cid, "gravity pull")
	local center = getCreaturePosition(cid)
	doSendMagicEffect(center, CONST_ME_GROUNDSHAKER)

	local pulled = 0
	local enemies = Attacks.enemies(cid, center, config.radius)
	for _, tid in ipairs(enemies) do
		doSendDistanceShoot(center, getCreaturePosition(tid), CONST_ANI_SMALLSTONE)
		Geomancer.hit(cid, tid, config.damage[1], config.damage[2], {multiplier = glyph and glyph.crush and glyph.crush.damage or 1, effect = CONST_ME_BLOCKHIT})
		if(isCreature(tid) and isMonster(tid) and Hydromancer.pull(cid, tid, config.sqm, center)) then
			pulled = pulled + 1
			if(glyph and glyph.bind) then
				addEvent(function()
					if(isCreature(tid) and getCreatureHealth(tid) > 0) then
						Geomancer.stun(tid, glyph.bind.ms)
					end
				end, config.arrive)
			end
		end
	end

	Geomancer.strike(cid, enemies, config.damage)
	Geomancer.cast(cid)
	return true
end
