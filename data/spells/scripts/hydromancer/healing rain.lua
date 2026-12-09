-- Healing Rain: a light rain that heals you and the party members within 4 sqm: level/5 + magic level x 0.6 to 0.9.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.great = {radius}                     the rain reaches `radius` sqm
--   glyph.gentle = {ticks, absorb, duration}   the heal comes in `ticks` ticks (same total) and the healed take `absorb`% less drown damage for `duration` ms (buff "Gentle Rain", subId 9202)
local config = {radius = 4, heal = {0.6, 0.9}}

function onCastSpell(cid, var)
	Hydromancer.cast(cid, "healing rain") -- skill tree (data/lib/403-hydromancer.lua)
	local glyph = Hydromancer.glyph(cid, "healing rain")
	local radius = (glyph and glyph.great and glyph.great.radius) or config.radius
	local center = getCreaturePosition(cid)
	Hydromancer.effectOn(Hydromancer.disc(center, math.min(radius, 3), center), CONST_ME_WATERSPLASH)
	for _, tid in ipairs(Hydromancer.allies(cid, radius)) do
		if(glyph and glyph.gentle) then
			local amount = Hydromancer.healRoll(cid, config.heal[1], config.heal[2])
			Glyphs.healOverTime(tid, amount, glyph.gentle.ticks, 1000, CONST_ME_MAGIC_BLUE)
			Glyphs.statBuff(tid, {
				name = "Gentle Rain", duration = glyph.gentle.duration, subId = 9202, effect = CONST_ME_MAGIC_BLUE,
				description = glyph.gentle.absorb .. "% less drown damage.", params = {[CONDITION_PARAM_ABSORB_DROWN] = glyph.gentle.absorb}
			})
		else
			Hydromancer.heal(cid, tid, config.heal[1], config.heal[2])
			doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
		end
	end

	return true
end
