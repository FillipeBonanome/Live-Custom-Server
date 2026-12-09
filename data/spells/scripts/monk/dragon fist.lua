-- Dragon Fist: the finisher. A punch that spends ALL your Combo points: +25% damage per point (power x 1.8 to 2.4). Needs an adjacent enemy.
-- With the Dragon stance it heals you, with the Tiger stance it always pushes the enemy, with the Crane stance it gives you a shield.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.roar  = {mult}    the punch also hits the enemy right behind the target for `mult` of the damage
--   glyph.final = {below, mult}   `mult` times the damage against a target below `below`% of its health
local config = {damage = {1.8, 2.4}}

function onCastSpell(cid, var)
	local target = Monk.target(cid, 1)
	if(not target) then
		return false
	end

	Monk.cast(cid, "dragon fist") -- skill tree (data/lib/403-monk.lua)
	local glyph = Monk.glyph(cid, "dragon fist")
	local hit = {target}
	Monk.face(cid, target)
	local points = Monk.consume(cid)
	local mult = Monk.finisherMult(points, cid)
	if(glyph and glyph.final and getCreatureHealth(target) * 100 < getCreatureMaxHealth(target) * glyph.final.below) then
		mult = mult * glyph.final.mult
	end

	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	Monk.hit(cid, target, config.damage[1], config.damage[2], {mult = mult, effect = CONST_ME_FIREAREA, finisher = true})
	if(glyph and glyph.roar) then
		local behind = {x = to.x + (to.x - from.x), y = to.y + (to.y - from.y), z = to.z}
		for _, tid in ipairs(Monk.enemies(cid, behind, 0)) do
			Monk.hit(cid, tid, config.damage[1], config.damage[2], {mult = mult * glyph.roar.mult, effect = CONST_ME_FIREAREA, noPush = true})
			table.insert(hit, tid)
		end
	end

	doSendDistanceShoot(from, to, CONST_ANI_FIRE)
	Monk.strike(cid, "dragon fist", hit)
	return true
end
