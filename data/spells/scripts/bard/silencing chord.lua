-- Silencing Chord: a harsh chord at one enemy up to 4 sqm away: on a player it blocks attack and special spells for 4 seconds, on a monster it is a heavy slow (50%). Bosses are immune.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.linger = {duration}        the chord lasts `duration` ms
--   glyph.heavy  = {range, percent}  range `range` sqm and a slow of `percent`% on monsters
local config = {range = 4, duration = 4000, percent = 50}

function onCastSpell(cid, var)
	local glyph = Bard.glyph(cid, "silencing chord")
	local target = Bard.target(cid, (glyph and glyph.heavy) and glyph.heavy.range or config.range)
	if(not target) then
		return false
	end

	if(Bard.isBoss(target)) then
		return Bard.cancel(cid, "Bosses are immune to the chord.")
	end

	Bard.cast(cid, "silencing chord") -- skill tree (data/lib/403-bard.lua)
	local duration = (glyph and glyph.linger) and glyph.linger.duration or config.duration
	if(isPlayer(target)) then
		for _, group in ipairs({2, 4}) do
			doAddCondition(target, createConditionObject(CONDITION_SPELLGROUPCOOLDOWN, duration, false, group))
		end
	else
		Bard.slow(cid, target, ((glyph and glyph.heavy) and glyph.heavy.percent or config.percent) / 100, duration)
	end

	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_ENERGY)
	doSendMagicEffect(getCreaturePosition(target), CONST_ME_SOUND_RED)
	Bard.strike(cid, "silencing chord", {target})
	return true
end
