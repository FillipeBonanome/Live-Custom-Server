-- Pressure Point: a precise strike at an adjacent enemy that leaves it exposed: it takes more physical damage for a few seconds (power x 0.8 to 1.2).
-- Monsters only. Gives 1 Combo point.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.deep  = {percent, duration}   the target takes `percent`% more physical damage for `duration` ms (instead of 15% for 6 s)
--   glyph.nerve = {percent, duration}   the target is also slowed (monsters that are not bosses)
local config = {damage = {0.8, 1.2}, percent = 15, duration = 6000}

function onCastSpell(cid, var)
	local target = Monk.target(cid, 1)
	if(not target) then
		return false
	end

	Monk.cast(cid, "pressure point") -- skill tree (data/lib/403-monk.lua)
	local glyph = Monk.glyph(cid, "pressure point")
	Monk.face(cid, target)
	local percent = (glyph and glyph.deep) and glyph.deep.percent or config.percent
	local duration = (glyph and glyph.deep) and glyph.deep.duration or config.duration
	if(isMonster(target)) then
		Glyphs.reduceResistance(target, COMBAT_PHYSICALDAMAGE, percent, duration)
	end

	Monk.hit(cid, target, config.damage[1], config.damage[2], {effect = CONST_ME_STUN})
	if(glyph and glyph.nerve and isCreature(target)) then
		Monk.slow(cid, target, glyph.nerve.percent / 100, glyph.nerve.duration)
	end

	Monk.strike(cid, "pressure point", {target})
	Monk.gain(cid, "pressure point")
	return true
end
