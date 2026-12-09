-- Crescendo: the song rises to its end: it spends all your Tempo for a pulse around you (3 sqm) of the damage type of your song (physical, holy or death), power x 0.8 to 1.2, +20% per point of Tempo spent.
-- If there are allies within the radius of the song, they (and you) are healed for half of the damage.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.grand = {mult}     `mult` times the damage and the healing
--   glyph.echo  = {keep}     `keep` of the Tempo stays after the Crescendo
local config = {damage = {0.8, 1.2}, perPoint = 0.2, heal = 0.5}
local area = createCombatArea(AREA_CIRCLE3X3)

function onCastSpell(cid, var)
	Bard.cast(cid, "crescendo") -- skill tree (data/lib/403-bard.lua)
	local glyph = Bard.glyph(cid, "crescendo")
	local points = Bard.tempo(cid)
	local victims = Bard.enemies(cid, getCreaturePosition(cid), 3)
	local mult = (1 + (config.perPoint + ((glyph and glyph.finale) or 0) / 100) * points) * ((glyph and glyph.grand) and glyph.grand.mult or 1)
	local ok, dealt = Bard.area(cid, getCreaturePosition(cid), area, config.damage[1], config.damage[2], Bard.element(cid), {mult = mult})
	Bard.spendTempo(cid)
	if(glyph and glyph.echo and points > 0) then
		Bard.setTempo(cid, math.floor(points * glyph.echo.keep))
	end

	Bard.strike(cid, "crescendo", victims)
	local allies = Bard.allies(cid)
	if(ok and #allies > 1) then
		for _, tid in ipairs(allies) do
			doCreatureAddHealth(tid, math.max(1, math.floor(dealt * config.heal)))
			doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
		end
	end

	return true
end
