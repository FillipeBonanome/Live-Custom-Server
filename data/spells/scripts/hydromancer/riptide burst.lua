-- Riptide Burst: the water explodes around your target (3x3 around it, range 5): drown damage level/5 + magic level x 0.7 to 1.0,
-- +25% for each stack of Drowning the enemy already had, and 1 more stack on each.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide = {radius}      the burst covers `radius` sqm around the target (2 = 5x5)
--   glyph.heavy = {perStack}   +`perStack` damage for each stack (0.4 = +40%)
local config = {range = 5, damage = {0.7, 1.0}, perStack = 0.25, radius = 1}

function onCastSpell(cid, var)
	local target = Hydromancer.target(cid, config.range)
	if(not target) then
		return false
	end

	Hydromancer.cast(cid, "riptide burst") -- skill tree (data/lib/403-hydromancer.lua)
	local glyph = Hydromancer.glyph(cid, "riptide burst")
	local radius = (glyph and glyph.wide and glyph.wide.radius) or config.radius
	local perStack = (glyph and glyph.heavy and glyph.heavy.perStack) or config.perStack
	local center = getCreaturePosition(target)
	Hydromancer.effectOn(Hydromancer.disc(center, radius, center), CONST_ME_WATERSPLASH)
	doSendDistanceShoot(getCreaturePosition(cid), center, CONST_ANI_SMALLICE)
	local enemies = Hydromancer.enemies(cid, center, radius, target)
	for _, tid in ipairs(enemies) do
		Hydromancer.hit(cid, tid, config.damage[1], config.damage[2], {mult = 1 + perStack * Hydromancer.stacks(tid)})
	end

	Hydromancer.strike(cid, "riptide burst", enemies)
	return true
end
