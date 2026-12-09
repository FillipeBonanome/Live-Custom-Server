-- Wild Bond: for 8 s you and your pet deal 20% more damage and move faster (haste for both). The damage bonus lives in Hunter.bond (state of the Hunter).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long   = {ms}         lasts `ms` instead of 8 s
--   glyph.savage = {critical}   +`critical`% critical chance for you
local config = {duration = 8000}

function onCastSpell(cid, var)
	if(not HunterPets.petCid(cid)) then
		return Hunter.cancel(cid, "You have no pet in the field.")
	end

	Hunter.cast(cid, "wild bond") -- skill tree (data/lib/403-hunter.lua)
	local glyph = Hunter.glyph(cid, "wild bond")
	local ms = Hunter.duration(cid, glyph and glyph.long and glyph.long.ms or config.duration) -- lengthen
	Hunter.state(cid).bondUntil = os.time() + math.ceil(ms / 1000)
	Hunter.state(cid).bondBonus = 1.2 + ((glyph and glyph.bondBonus) or 0) / 100 -- node: a stronger bond
	Glyphs.haste(cid, ms)
	HunterPets.hasten(cid, ms)
	if(glyph and glyph.savage) then
		Archer.empower(cid, "Wild Bond Focus", 9602, 0, glyph.savage.critical, ms)
	end

	addCreatureBuff(cid, {name = "Wild Bond", category = "Wild Bond", duration = ms, description = "+20% damage for you and your pet, and haste."})
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	return true
end
