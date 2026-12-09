-- Spirit Slash: a quick slash of your sword at an adjacent enemy (power x 0.7 to 1.1), and one of your blades strikes the same enemy with it. The spam spell of the Spiritblade.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.echo  = {chance, mult}   chance (%) of a second slash right after, for `mult` of the damage
--   glyph.burst = {mult}           every blade strikes the enemy at once (one after the other), each for `mult` of its damage
local config = {damage = {0.7, 1.1}}

local function second(cid, target, mult, snapshot)
	if(isCreature(cid) and isCreature(target)) then
		if(snapshot) then
			Spiritblade.restore(snapshot) -- skill tree: this runs in an addEvent
		end

		Spiritblade.hit(cid, target, config.damage[1], config.damage[2], {mult = mult, combat = COMBAT_PHYSICALDAMAGE})
	end
end

local function bladeStrike(cid, target, mult, snapshot)
	if(snapshot and isCreature(cid)) then
		Spiritblade.restore(snapshot) -- skill tree: this runs in an addEvent
	end

	Spiritblade.strike(cid, target, mult)
end

function onCastSpell(cid, var)
	local target = Spiritblade.target(cid, 1)
	if(not target) then
		return false
	end

	Spiritblade.cast(cid, "spirit slash") -- skill tree (data/lib/403-spiritblade.lua)
	local glyph = Spiritblade.glyph(cid, "spirit slash")
	local snapshot = Spiritblade.current
	doCreatureSetLookDirection(cid, getDirectionTo(getCreaturePosition(cid), getCreaturePosition(target)))
	Spiritblade.hit(cid, target, config.damage[1], config.damage[2], {combat = COMBAT_PHYSICALDAMAGE, effect = CONST_ME_HITAREA})
	if(glyph and glyph.echo and math.random(100) <= glyph.echo.chance) then
		addEvent(second, 200, cid, target, glyph.echo.mult, snapshot)
	end

	local blades = Spiritblade.blades(cid)
	if(glyph and glyph.burst) then
		for i = 1, blades do
			addEvent(bladeStrike, i * 100, cid, target, glyph.burst.mult, snapshot)
		end
	elseif(blades > 0) then
		bladeStrike(cid, target, 1)
	end

	Spiritblade.afterHit(cid, "spirit slash", {target})
	return true
end
