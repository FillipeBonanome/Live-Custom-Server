-- Choir of Light: voices of light all around you, 2 sqm, holy damage (level/5 + magic level x 1.0 to 1.5).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.grand = true          the choir reaches 3 sqm
--   glyph.heal  = {percent}     you and the allies within the radius are healed `percent`% of the damage of the choir
local config = {damage = {1.0, 1.5}}
local area2 = createCombatArea(AREA_CIRCLE2X2)
local area3 = createCombatArea(AREA_CIRCLE3X3)

function onCastSpell(cid, var)
	Bard.cast(cid, "choir of light") -- skill tree (data/lib/403-bard.lua)
	local glyph = Bard.glyph(cid, "choir of light")
	local grand = glyph and glyph.grand
	local pos = getCreaturePosition(cid)
	local victims = Bard.enemies(cid, pos, grand and 3 or 2)
	local ok, dealt = Bard.area(cid, pos, grand and area3 or area2, config.damage[1], config.damage[2], COMBAT_HOLYDAMAGE)
	if(ok and glyph and glyph.heal) then
		for _, tid in ipairs(Glyphs.allies(cid, grand and 3 or 2)) do
			doCreatureAddHealth(tid, math.max(1, math.floor(dealt * glyph.heal.percent / 100)))
			doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
		end
	end

	Bard.strike(cid, "choir of light", victims)
	return true
end
