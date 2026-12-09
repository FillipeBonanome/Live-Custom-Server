-- Impaling Shot: a bolt from you through the target (range 6, the line goes on to 6 sqm) that hits every enemy on it, power x 1.0 to 1.6. Spends all your
-- Focus: +10% damage per point. Stops at walls.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long = {length}   the line is `length` sqm (spells.xml has range 9)
--   glyph.deep = {damage}   `damage` times the damage
local config = {range = 6, length = 6, damage = {1.0, 1.6}}

function onCastSpell(cid, var)
	local glyph = Hunter.glyph(cid, "impaling shot")
	local length = glyph and glyph.long and glyph.long.length or config.length
	local target = Hunter.target(cid, math.max(config.range, length))
	if(not target) then
		return false
	end

	Hunter.cast(cid, "impaling shot") -- skill tree (data/lib/403-hunter.lua)
	local from = getCreaturePosition(cid)
	local tiles = Archer.lineToward(cid, getCreaturePosition(target), Hunter.range(cid, length))
	if(#tiles == 0) then
		return Hunter.cancel(cid, "There is no room to shoot.")
	end

	local mult = Hunter.focusMult(Hunter.spendFocus(cid), cid) * (glyph and glyph.deep and glyph.deep.damage or 1)
	local enemies = Archer.enemiesOn(cid, tiles, from, Hunter.range(cid, length))
	for _, tid in ipairs(enemies) do
		Hunter.hit(cid, tid, config.damage[1], config.damage[2], {ani = CONST_ANI_PIERCINGBOLT, mult = mult, effect = CONST_ME_BLOCKHIT})
	end

	for _, pos in ipairs(tiles) do
		doSendMagicEffect(pos, CONST_ME_HITAREA)
	end

	Hunter.strike(cid, "impaling shot", enemies)
	return true
end
