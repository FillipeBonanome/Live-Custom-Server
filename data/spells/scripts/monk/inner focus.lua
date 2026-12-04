-- Inner Focus: you gather your ki for 12 seconds: +20 fist skill, and you start with 2 Combo points.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.lasting = {duration}   the focus lasts `duration` ms (instead of 12 s)
--   glyph.surge   = {points}     you start with `points` Combo points (instead of 2)
local config = {duration = 12000, skill = 20, points = 2, subId = 9301}

function onCastSpell(cid, var)
	local glyph = Monk.glyph(cid, "inner focus")
	local duration = (glyph and glyph.lasting) and glyph.lasting.duration or config.duration
	local points = (glyph and glyph.surge) and glyph.surge.points or config.points
	Glyphs.statBuff(cid, {
		name = "Inner Focus", duration = duration, subId = config.subId, effect = CONST_ME_MAGIC_BLUE,
		description = "+" .. config.skill .. " fist skill.",
		params = {[CONDITION_PARAM_SKILL_FIST] = config.skill}
	})

	-- the points come on top of the ones he has, up to the maximum
	local total = math.min(Monk.maxCombo(cid), Monk.combo(cid) + points)
	Monk.last[cid] = nil
	Monk.gain(cid, "inner focus", total - Monk.combo(cid))
	Monk.last[cid] = nil -- the next strike counts, whatever it is
	return true
end
