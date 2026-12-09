-- Tidal Lash: a lash of water on one target (range 5), drown damage = level/5 + magic level x 0.9 to 1.3. Adds 1 stack of Drowning.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.lash = {damage, from, extra}   `damage` times the damage; if the target already has `from` stacks or more, `extra` more stacks
--   glyph.tide = {percent}               `percent`% of the mana of the spell comes back
local config = {range = 5, damage = {0.9, 1.3}, mana = 10}

function onCastSpell(cid, var)
	local target = Hydromancer.target(cid, config.range)
	if(not target) then
		return false
	end

	Hydromancer.cast(cid, "tidal lash") -- skill tree (data/lib/403-hydromancer.lua)
	local glyph = Hydromancer.glyph(cid, "tidal lash")
	local options = {}
	if(glyph and glyph.lash) then
		options.mult = glyph.lash.damage
		if(Hydromancer.stacks(target) >= glyph.lash.from) then
			options.stacks = 1 + glyph.lash.extra
		end
	end

	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_SMALLICE)
	local damage = Hydromancer.hit(cid, target, config.damage[1], config.damage[2], options)
	if(damage and glyph and glyph.tide) then
		Archer.refundMana(cid, math.floor(config.mana * glyph.tide.percent / 100))
	end

	if(damage) then
		Hydromancer.strike(cid, "tidal lash", {target})
	end

	return damage ~= false
end
