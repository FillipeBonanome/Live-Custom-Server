-- Hundred Fists: the ultimate finisher. A flurry of 6 punches around you in 1.5 seconds that spends ALL your Combo points: +25% damage per point
-- on every punch (each punch power x 0.5 to 0.8). Hits the 8 sqm next to you.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.endless = {hits}     `hits` punches (instead of 6), in the same time
--   glyph.rain    = {radius}   the flurry reaches `radius` sqm around you (instead of 1)
local config = {damage = {0.5, 0.8}, hits = 6, duration = 1500}
local area1 = createCombatArea(AREA_SQUARE1X1)
local area2 = createCombatArea(AREA_CIRCLE2X2)

local function punch(cid, area, mult, snapshot)
	if(isCreature(cid) and getCreatureHealth(cid) > 0) then
		if(snapshot) then
			Monk.restore(snapshot) -- skill tree: the punches run in addEvents
		end

		Monk.area(cid, getCreaturePosition(cid), area, config.damage[1], config.damage[2], {mult = mult, effect = CONST_ME_HITAREA})
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_BLOCKHIT)
	end
end

function onCastSpell(cid, var)
	Monk.cast(cid, "hundred fists") -- skill tree (data/lib/403-monk.lua)
	local glyph = Monk.glyph(cid, "hundred fists")
	local snapshot = Monk.current
	local hits = (glyph and glyph.endless) and glyph.endless.hits or config.hits
	local area = (glyph and glyph.rain and glyph.rain.radius >= 2) and area2 or area1
	local mult = Monk.finisherMult(Monk.consume(cid), cid)
	local interval = math.floor(config.duration / hits)
	for i = 0, hits - 1 do
		addEvent(punch, i * interval, cid, area, mult, snapshot)
	end

	Monk.strike(cid, "hundred fists", Monk.enemies(cid, getCreaturePosition(cid), (glyph and glyph.rain and glyph.rain.radius >= 2) and 2 or 1))

	return true
end
