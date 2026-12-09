-- Piercing Flurry: a thrust of your sword at an adjacent enemy (power x 0.9 to 1.4), followed by a strike of each blade on the same enemy.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide   = {mult}          each blade strike also hits an enemy within 1 sqm of the target, for `mult` of the damage
--   glyph.finish = {below, mult}   `mult` times the damage against a target below `below`% of its health
local config = {damage = {0.9, 1.4}, interval = 100}

local function follow(cid, target, mult, wide, snapshot)
	if(not isCreature(cid) or not isCreature(target)) then
		return
	end

	if(snapshot) then
		Spiritblade.restore(snapshot) -- skill tree: this runs in an addEvent
	end

	Spiritblade.strike(cid, target, mult)
	if(wide) then
		for _, tid in ipairs(Spiritblade.enemies(cid, getCreaturePosition(target), 1)) do
			if(tid ~= target) then
				Spiritblade.strike(cid, tid, mult * wide)
				break
			end
		end
	end
end

function onCastSpell(cid, var)
	local target = Spiritblade.target(cid, 1)
	if(not target) then
		return false
	end

	Spiritblade.cast(cid, "piercing flurry") -- skill tree (data/lib/403-spiritblade.lua)
	local glyph = Spiritblade.glyph(cid, "piercing flurry")
	local snapshot = Spiritblade.current
	doCreatureSetLookDirection(cid, getDirectionTo(getCreaturePosition(cid), getCreaturePosition(target)))
	local mult = 1
	if(glyph and glyph.finish and getCreatureHealth(target) * 100 < getCreatureMaxHealth(target) * glyph.finish.below) then
		mult = glyph.finish.mult
	end

	Spiritblade.hit(cid, target, config.damage[1], config.damage[2], {mult = mult, combat = COMBAT_PHYSICALDAMAGE, effect = CONST_ME_HITAREA})
	for i = 1, Spiritblade.blades(cid) do
		addEvent(follow, i * config.interval, cid, target, mult, (glyph and glyph.wide) and glyph.wide.mult or nil, snapshot)
	end

	Spiritblade.afterHit(cid, "piercing flurry", {target})
	return true
end
