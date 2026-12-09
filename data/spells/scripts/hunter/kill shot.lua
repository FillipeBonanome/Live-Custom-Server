-- Kill Shot: a heavy shot at your target (range 7), power x 2.2 to 3.2, DOUBLED when the target is below 30% of its health. Spends all your Focus:
-- +10% damage per point.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.execute = {threshold}   the damage doubles below `threshold`% of the health instead of 30%
--   glyph.bounty  = {percent}     when the shot kills you recover `percent`% of your maximum mana
local config = {range = 7, damage = {2.2, 3.2}, threshold = 30}

function onCastSpell(cid, var)
	local target = Hunter.target(cid, config.range)
	if(not target) then
		return false
	end

	Hunter.cast(cid, "kill shot") -- skill tree (data/lib/403-hunter.lua)
	local glyph = Hunter.glyph(cid, "kill shot")
	local threshold = glyph and glyph.execute and glyph.execute.threshold or config.threshold
	local percent = getCreatureHealth(target) * 100 / math.max(1, getCreatureMaxHealth(target))
	local mult = Hunter.focusMult(Hunter.spendFocus(cid), cid) * (percent <= threshold and 2 or 1)
	Hunter.hit(cid, target, config.damage[1], config.damage[2], {ani = CONST_ANI_SNIPERARROW, mult = mult, effect = CONST_ME_EXPLOSIONHIT})
	if(glyph and glyph.bounty and (not isCreature(target) or getCreatureHealth(target) <= 0)) then
		doPlayerAddMana(cid, math.floor(getCreatureMaxMana(cid) * glyph.bounty.percent / 100))
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
	end

	Hunter.strike(cid, "kill shot", {target})
	return true
end
