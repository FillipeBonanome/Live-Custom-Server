-- Rally: a rousing call that removes the harmful conditions (poison, fire, paralysis...) of your ally target (party member, up to 5 sqm) or yourself, and gives a shield of 15% less damage from every element for 4 seconds.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long = {duration}   the shield lasts `duration` ms
--   glyph.cry  = true         it reaches you and every ally within 5 sqm
local config = {range = 5, percent = 15, duration = 4000, subId = 9402}

local function rally(cid, tid, duration)
	Glyphs.cleanse(tid)
	Glyphs.statBuff(tid, {
		name = "Rally Shield", duration = duration, subId = config.subId, effect = CONST_ME_SOUND_BLUE,
		description = config.percent .. "% less damage from every element.",
		params = Glyphs.absorbAll(config.percent)
	})
end

function onCastSpell(cid, var)
	local glyph = Bard.glyph(cid, "rally")
	local duration = (glyph and glyph.long) and glyph.long.duration or config.duration
	if(glyph and glyph.cry) then
		for _, tid in ipairs(Glyphs.allies(cid, Bard.radius(cid))) do
			rally(cid, tid, duration)
		end
	else
		rally(cid, Bard.healTarget(cid, config.range), duration)
	end

	return true
end
