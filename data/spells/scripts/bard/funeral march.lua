-- Funeral March: a slow march of the dead all around you, 2 sqm: death damage (level/5 + magic level x 1.0 to 1.5) and the enemies hit are slowed by 20% for 3 seconds (not bosses).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.mournful = {percent, duration}   the slow is `percent`% for `duration` ms
--   glyph.echo     = true                  the march reaches 3 sqm
local config = {damage = {1.0, 1.5}, percent = 20, duration = 3000}
local area2 = createCombatArea(AREA_CIRCLE2X2)
local area3 = createCombatArea(AREA_CIRCLE3X3)

function onCastSpell(cid, var)
	Bard.cast(cid, "funeral march") -- skill tree (data/lib/403-bard.lua)
	local glyph = Bard.glyph(cid, "funeral march")
	local echo = glyph and glyph.echo
	local pos = getCreaturePosition(cid)
	local radius = echo and 3 or 2
	local victims = Bard.enemies(cid, pos, radius)
	Bard.area(cid, pos, echo and area3 or area2, config.damage[1], config.damage[2], COMBAT_DEATHDAMAGE)
	local percent = (glyph and glyph.mournful) and glyph.mournful.percent or config.percent
	local duration = (glyph and glyph.mournful) and glyph.mournful.duration or config.duration
	for _, tid in ipairs(victims) do
		if(isCreature(tid)) then
			Bard.slow(cid, tid, percent / 100, duration)
		end
	end

	Bard.strike(cid, "funeral march", victims)

	return true
end
