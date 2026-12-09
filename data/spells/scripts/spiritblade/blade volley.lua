-- Blade Volley: all your blades fly at one enemy up to 4 sqm away and come back: one hit for each blade (power x 0.5 to 0.75 each).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.seeking = {range}    range `range` sqm (instead of 4)
--   glyph.return_ = {mult}     the blades hit again on the way back, each for `mult` of the damage
local config = {range = 4, damage = {0.5, 0.75}, interval = 120}

local function hit(cid, target, mult, snapshot)
	if(isCreature(cid) and isCreature(target)) then
		if(snapshot) then
			Spiritblade.restore(snapshot) -- skill tree: this runs in an addEvent
		end

		doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_WHIRLWINDSWORD)
		Spiritblade.hit(cid, target, config.damage[1], config.damage[2], {mult = mult})
	end
end

function onCastSpell(cid, var)
	if(not Spiritblade.need(cid, 1)) then
		return false
	end

	local glyph = Spiritblade.glyph(cid, "blade volley")
	local target = Spiritblade.target(cid, (glyph and glyph.seeking) and glyph.seeking.range or config.range)
	if(not target) then
		return false
	end

	Spiritblade.cast(cid, "blade volley") -- skill tree (data/lib/403-spiritblade.lua)
	local snapshot = Spiritblade.current
	local blades = Spiritblade.blades(cid)
	for i = 1, blades do
		addEvent(hit, (i - 1) * config.interval, cid, target, 1, snapshot)
		if(glyph and glyph.return_) then
			addEvent(hit, blades * config.interval + 300 + (i - 1) * config.interval, cid, target, glyph.return_.mult, snapshot)
		end
	end

	Spiritblade.afterHit(cid, "blade volley", {target})

	return true
end
