-- Rising Uppercut: an uppercut that lifts an adjacent enemy off the ground (power x 1.5 to 2.0). Gives 1 Combo point.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.skyward = {below, mult}   `mult` times the damage against a target below `below`% of its health
--   glyph.juggle  = {percent, duration}   the target is stunned (monsters that are not bosses)
local config = {damage = {1.5, 2.0}}

function onCastSpell(cid, var)
	local target = Monk.target(cid, 1)
	if(not target) then
		return false
	end

	Monk.cast(cid, "rising uppercut") -- skill tree (data/lib/403-monk.lua)
	local glyph = Monk.glyph(cid, "rising uppercut")
	Monk.face(cid, target)
	local mult = 1
	if(glyph and glyph.skyward and getCreatureHealth(target) * 100 < getCreatureMaxHealth(target) * glyph.skyward.below) then
		mult = glyph.skyward.mult
	end

	Monk.hit(cid, target, config.damage[1], config.damage[2], {mult = mult, effect = CONST_ME_GROUNDSHAKER})
	if(glyph and glyph.juggle and isCreature(target)) then
		Monk.slow(cid, target, glyph.juggle.percent / 100, glyph.juggle.duration)
	end

	Monk.strike(cid, "rising uppercut", {target})
	Monk.gain(cid, "rising uppercut")
	return true
end
