-- Cross: a heavy straight punch at an adjacent enemy (power x 1.1 to 1.6). Gives 1 Combo point, unless the last strike was also a Cross.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.through = {mult}     the punch goes through: the enemy right behind the target takes `mult` of the damage
--   glyph.dizzy   = {percent, duration}   the target is slowed (monsters that are not bosses)
local config = {damage = {1.1, 1.6}}

function onCastSpell(cid, var)
	local target = Monk.target(cid, 1)
	if(not target) then
		return false
	end

	Monk.cast(cid, "cross") -- skill tree (data/lib/403-monk.lua)
	local glyph = Monk.glyph(cid, "cross")
	local hit = {target}
	Monk.face(cid, target)
	Monk.hit(cid, target, config.damage[1], config.damage[2])
	if(glyph and glyph.through) then
		local from, to = getCreaturePosition(cid), getCreaturePosition(target)
		local behind = {x = to.x + (to.x - from.x), y = to.y + (to.y - from.y), z = to.z}
		for _, tid in ipairs(Monk.enemies(cid, behind, 0)) do
			Monk.hit(cid, tid, config.damage[1], config.damage[2], {mult = glyph.through.mult, noPush = true})
			table.insert(hit, tid)
		end
	end

	if(glyph and glyph.dizzy and isCreature(target)) then
		Monk.slow(cid, target, glyph.dizzy.percent / 100, glyph.dizzy.duration)
	end

	Monk.strike(cid, "cross", hit)
	Monk.gain(cid, "cross")
	return true
end
