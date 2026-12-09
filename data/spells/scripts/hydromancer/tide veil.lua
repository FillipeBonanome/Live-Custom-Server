-- Tide Veil: a veil of water over you and the party members within 4 sqm: 15% less drown and ice damage for 8s (buff "Tide Veil", subId 9200).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.deep = {percent}   the veil blocks `percent`%
--   glyph.purify = {}        casting it also cleanses you and the allies of every harmful condition
local config = {radius = 4, percent = 15, duration = 8000}

function onCastSpell(cid, var)
	Hydromancer.cast(cid, "tide veil") -- skill tree (data/lib/403-hydromancer.lua)
	local glyph = Hydromancer.glyph(cid, "tide veil")
	local duration = Hydromancer.duration(cid, config.duration) -- lengthen
	local percent = (glyph and glyph.deep and glyph.deep.percent) or config.percent
	for _, tid in ipairs(Hydromancer.allies(cid, config.radius)) do
		Glyphs.statBuff(tid, {
			name = "Tide Veil", duration = duration, subId = 9200, effect = CONST_ME_LOSEENERGY,
			description = percent .. "% less drown and ice damage.",
			params = {[CONDITION_PARAM_ABSORB_DROWN] = percent, [CONDITION_PARAM_ABSORB_ICE] = percent}
		})

		if(glyph and glyph.purify) then
			Glyphs.cleanse(tid)
		end
	end

	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_BUBBLES)
	return true
end
