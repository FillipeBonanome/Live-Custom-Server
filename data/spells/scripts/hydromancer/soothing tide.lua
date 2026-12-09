-- Soothing Tide: a light heal (level/5 + magic level x 0.8 to 1.1) on your ally target (party member, up to 7 sqm) or on yourself.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.lifeline = {percent, heal}   `heal` times the heal on a target below `percent`% health
--   glyph.shared = {self}              when you heal an ally you also heal yourself for `self` of the heal
local config = {range = 7, heal = {0.8, 1.1}}

function onCastSpell(cid, var)
	local tid = Hydromancer.healTarget(cid, config.range)
	Hydromancer.cast(cid, "soothing tide") -- skill tree (data/lib/403-hydromancer.lua)
	local glyph = Hydromancer.glyph(cid, "soothing tide")
	local mult = 1
	if(glyph and glyph.lifeline and getCreatureHealth(tid) < getCreatureMaxHealth(tid) * glyph.lifeline.percent / 100) then
		mult = glyph.lifeline.heal
	end

	local amount = Hydromancer.heal(cid, tid, config.heal[1], config.heal[2], mult)
	doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
	if(glyph and glyph.shared and tid ~= cid) then
		doCreatureAddHealth(cid, math.max(1, math.floor(amount * glyph.shared.self)))
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
	end

	return true
end
