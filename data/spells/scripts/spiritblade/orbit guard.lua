-- Orbit Guard: your blades circle around you for 8 seconds: each blade gives 3% less damage from every element (at most 30%).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long  = {duration}   it lasts `duration` ms
--   glyph.heavy = {percent}    `percent`% for each blade (instead of 3%)
local config = {percent = 3, duration = 8000, subId = 9500}

function onCastSpell(cid, var)
	if(not Spiritblade.need(cid, 1)) then
		return false
	end

	Spiritblade.cast(cid, "orbit guard") -- skill tree (data/lib/403-spiritblade.lua)
	local glyph = Spiritblade.glyph(cid, "orbit guard")
	local each = ((glyph and glyph.heavy) and glyph.heavy.percent or config.percent) + ((glyph and glyph.guardPlus) or 0) -- node: more protection per blade
	local duration = Spiritblade.duration(cid, ((glyph and glyph.long) and glyph.long.duration or config.duration) + ((glyph and glyph.guardLong) or 0)) -- lengthen
	local total = math.min(30, Spiritblade.blades(cid) * each)
	Glyphs.statBuff(cid, {
		name = "Orbit Guard", duration = duration, subId = config.subId, effect = CONST_ME_MAGIC_BLUE,
		description = total .. "% less damage from every element.",
		params = Glyphs.absorbAll(total)
	})
	return true
end
