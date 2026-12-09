-- Pack Tactics: for 8 s you and your pet take 20% less damage from every element (buff "Pack Tactics", subId 9601 on you).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long = {ms}        lasts `ms` instead of 8 s
--   glyph.deep = {percent}   `percent`% less damage instead of 20%
local config = {duration = 8000, percent = 20}

function onCastSpell(cid, var)
	if(not HunterPets.petCid(cid)) then
		return Hunter.cancel(cid, "You have no pet in the field.")
	end

	Hunter.cast(cid, "pack tactics") -- skill tree (data/lib/403-hunter.lua)
	local glyph = Hunter.glyph(cid, "pack tactics")
	local ms = Hunter.duration(cid, glyph and glyph.long and glyph.long.ms or config.duration) -- lengthen
	local percent = glyph and glyph.deep and glyph.deep.percent or config.percent
	Glyphs.statBuff(cid, {name = "Pack Tactics", duration = ms, subId = 9601, params = Glyphs.absorbAll(percent), description = percent .. "% less damage from every element, shared with your pet."})
	HunterPets.shield(cid, percent, ms)
	return true
end
