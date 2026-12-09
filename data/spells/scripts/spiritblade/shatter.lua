-- Shatter: you burst all your blades: an explosion around you (3 sqm) with power x 0.8 to 1.2, +35% for each blade spent. The blades come back one by one (every 8 seconds).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.grand  = {perBlade}   +`perBlade` of damage for each blade (instead of 0.35)
--   glyph.mend   = {percent}    you are healed `percent`% of your maximum health for each blade spent
local config = {damage = {0.8, 1.2}, perBlade = 0.35}
local area = createCombatArea(AREA_CIRCLE3X3)

function onCastSpell(cid, var)
	if(not Spiritblade.need(cid, 1)) then
		return false
	end

	Spiritblade.cast(cid, "shatter") -- skill tree (data/lib/403-spiritblade.lua)
	local glyph = Spiritblade.glyph(cid, "shatter")
	local blades = Spiritblade.blades(cid)
	local per = (glyph and glyph.grand) and glyph.grand.perBlade or config.perBlade
	local enemies = Spiritblade.enemies(cid, getCreaturePosition(cid), 3)
	Spiritblade.area(cid, getCreaturePosition(cid), area, config.damage[1], config.damage[2], {mult = 1 + per * blades, effect = CONST_ME_EXPLOSIONAREA})
	local st = Spiritblade.state(cid)
	st.fast = false
	st.nextRegen = 0
	Spiritblade.setBlades(cid, Spiritblade.keep(cid)) -- node: it leaves blades with you
	if(glyph and glyph.mend) then
		doCreatureAddHealth(cid, math.max(1, math.floor(getCreatureMaxHealth(cid) * glyph.mend.percent * blades / 100 * Spiritblade.healing(cid))))
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	end

	Spiritblade.showBlades(cid)
	Spiritblade.afterHit(cid, "shatter", enemies)
	return true
end
