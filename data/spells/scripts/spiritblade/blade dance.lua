-- Blade Dance: your blades spin around you for 4 seconds, hitting everything within 1 sqm once a second (power x 0.35 to 0.5 per tick, times the number of blades / 3).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long = {seconds}   it lasts `seconds` seconds
--   glyph.wide = true        it reaches 2 sqm around you
local config = {damage = {0.35, 0.5}, seconds = 4}
local area1 = createCombatArea(AREA_SQUARE1X1)
local area2 = createCombatArea(AREA_CIRCLE2X2)

local function spin(cid, area, mult, left, snapshot)
	if(left <= 0 or not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	if(snapshot) then
		Spiritblade.restore(snapshot) -- skill tree: the spins run in addEvents
	end

	Spiritblade.area(cid, getCreaturePosition(cid), area, config.damage[1], config.damage[2], {mult = mult, effect = CONST_ME_BLOCKHIT})
	doSendMagicEffect(getCreaturePosition(cid), Spiritblade.holy(cid) and CONST_ME_HOLYAREA or CONST_ME_GROUNDSHAKER)
	addEvent(spin, 1000, cid, area, mult, left - 1, snapshot)
end

function onCastSpell(cid, var)
	if(not Spiritblade.need(cid, 1)) then
		return false
	end

	Spiritblade.cast(cid, "blade dance") -- skill tree (data/lib/403-spiritblade.lua)
	local glyph = Spiritblade.glyph(cid, "blade dance")
	local seconds = Spiritblade.duration(cid, (glyph and glyph.long) and glyph.long.seconds or config.seconds) -- lengthen
	local radius = (glyph and glyph.wide) and 2 or 1
	spin(cid, radius == 2 and area2 or area1, Spiritblade.blades(cid) / 3, seconds, Spiritblade.current)
	Spiritblade.afterHit(cid, "blade dance", Spiritblade.enemies(cid, getCreaturePosition(cid), radius))
	return true
end
