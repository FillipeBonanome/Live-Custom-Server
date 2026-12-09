-- Whirling Kick: you spin and kick everything around you, the 8 sqm next to you (power x 1.0 to 1.5). Gives 1 Combo point.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wind      = {radius}    the kick reaches `radius` sqm around you (instead of 1)
--   glyph.hurricane = {hits, mult, interval}   `hits` kicks, `interval` ms apart, each with `mult` of the damage
local config = {damage = {1.0, 1.5}}
local area1 = createCombatArea(AREA_SQUARE1X1)
local area2 = createCombatArea(AREA_CIRCLE2X2)

local function kick(cid, area, mult, snapshot)
	if(isCreature(cid) and getCreatureHealth(cid) > 0) then
		if(snapshot) then
			Monk.restore(snapshot) -- skill tree: the kicks run in addEvents
		end

		Monk.area(cid, getCreaturePosition(cid), area, config.damage[1], config.damage[2], {mult = mult, effect = CONST_ME_BLOCKHIT})
	end
end

function onCastSpell(cid, var)
	Monk.cast(cid, "whirling kick") -- skill tree (data/lib/403-monk.lua)
	local glyph = Monk.glyph(cid, "whirling kick")
	local snapshot = Monk.current
	local area = (glyph and glyph.wind and glyph.wind.radius >= 2) and area2 or area1
	if(glyph and glyph.hurricane) then
		for i = 0, glyph.hurricane.hits - 1 do
			addEvent(kick, i * glyph.hurricane.interval, cid, area, glyph.hurricane.mult, snapshot)
		end
	else
		kick(cid, area, 1)
	end

	Monk.strike(cid, "whirling kick", Monk.enemies(cid, getCreaturePosition(cid), (glyph and glyph.wind and glyph.wind.radius >= 2) and 2 or 1))
	Monk.gain(cid, "whirling kick")
	return true
end
