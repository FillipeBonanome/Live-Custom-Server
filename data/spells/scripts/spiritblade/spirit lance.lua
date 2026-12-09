-- Spirit Lance: two of your blades pierce a line of 5 sqm in front of you (power x 0.9 to 1.4); with only one blade the damage is halved.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long  = {length}   the line has `length` sqm (instead of 5)
--   glyph.heavy = {mult}     `mult` times the damage
local config = {length = 5, damage = {0.9, 1.4}}

function onCastSpell(cid, var)
	if(not Spiritblade.need(cid, 1)) then
		return false
	end

	Spiritblade.cast(cid, "spirit lance") -- skill tree (data/lib/403-spiritblade.lua)
	local glyph = Spiritblade.glyph(cid, "spirit lance")
	local length = (glyph and glyph.long) and glyph.long.length or config.length
	local tiles = Archer.line(cid, length)
	local from = getCreaturePosition(cid)
	local mult = (Spiritblade.blades(cid) >= 2 and 1 or 0.5) * ((glyph and glyph.heavy) and glyph.heavy.mult or 1)
	local enemies = Archer.enemiesOn(cid, tiles, from, length)
	for _, tid in ipairs(enemies) do
		doSendDistanceShoot(from, getCreaturePosition(tid), CONST_ANI_WHIRLWINDSWORD)
		Spiritblade.hit(cid, tid, config.damage[1], config.damage[2], {mult = mult})
	end

	for _, pos in ipairs(tiles) do
		doSendMagicEffect(pos, Spiritblade.holy(cid) and CONST_ME_HOLYAREA or CONST_ME_BLOCKHIT)
	end

	Spiritblade.afterHit(cid, "spirit lance", enemies)

	return true
end
