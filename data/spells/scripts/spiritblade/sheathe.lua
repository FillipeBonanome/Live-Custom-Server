-- Sheathe: you call all your blades into the sword and heal 5% of your maximum health for each one. The blades come back one by one (every 8 seconds).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.deep  = {percent}   `percent`% of the maximum health for each blade (instead of 5%)
--   glyph.quick = true        the blades come back every 3 seconds
local config = {percent = 5}

function onCastSpell(cid, var)
	if(not Spiritblade.need(cid, 1)) then
		return false
	end

	Spiritblade.cast(cid, "sheathe") -- skill tree (data/lib/403-spiritblade.lua)
	local glyph = Spiritblade.glyph(cid, "sheathe")
	local blades = Spiritblade.blades(cid)
	local percent = (glyph and glyph.deep) and glyph.deep.percent or config.percent
	local st = Spiritblade.state(cid)
	st.fast = (glyph and glyph.quick) and true or false
	st.nextRegen = 0
	Spiritblade.setBlades(cid, Spiritblade.keep(cid)) -- node: it leaves blades with you
	doCreatureAddHealth(cid, math.max(1, math.floor(getCreatureMaxHealth(cid) * percent * blades / 100 * Spiritblade.healing(cid))))
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	Spiritblade.showBlades(cid)
	return true
end
