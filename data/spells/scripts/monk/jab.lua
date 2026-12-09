-- Jab: a quick straight punch at an adjacent enemy (power x 0.9 to 1.3). The spam strike of the Monk. Gives 1 Combo point.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.rapid  = {chance, mult}    chance (%) of a second punch right after, with `mult` of the damage
--   glyph.breath = {percent}         `percent`% of the mana of the spell comes back
local config = {damage = {0.9, 1.3}, mana = 8}

local function second(cid, target, mult, snapshot)
	if(isCreature(cid) and isCreature(target)) then
		if(snapshot) then
			Monk.restore(snapshot)
		end

		Monk.hit(cid, target, config.damage[1], config.damage[2], {mult = mult, noPush = true})
	end
end

function onCastSpell(cid, var)
	local target = Monk.target(cid, 1)
	if(not target) then
		return false
	end

	Monk.cast(cid, "jab") -- skill tree (data/lib/403-monk.lua)
	local glyph = Monk.glyph(cid, "jab")
	Monk.face(cid, target)
	Monk.hit(cid, target, config.damage[1], config.damage[2])
	if(glyph and glyph.rapid and math.random(100) <= glyph.rapid.chance) then
		addEvent(second, 150, cid, target, glyph.rapid.mult, Monk.current)
	end

	if(glyph and glyph.breath) then
		Archer.refundMana(cid, math.floor(config.mana * glyph.breath.percent / 100))
	end

	Monk.strike(cid, "jab", {target})
	Monk.gain(cid, "jab")
	return true
end
