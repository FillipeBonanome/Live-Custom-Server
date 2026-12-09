-- Divine Bulwark (Royal Paladin): for 5s you take 50% less damage from every element.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.lasting   = {duration}             the bulwark lasts `duration` ms
--   glyph.retaliate = {radius, min, max}     when it ends, holy light hits every enemy within `radius` sqm (power * min to power * max)
local KEY = "paladin/divine bulwark"

local function retaliate(cid, config)
	if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	local pos = getCreaturePosition(cid)
	doSendMagicEffect(pos, CONST_ME_HOLYAREA)
	local min, max = Paladin.values(cid, config.min, config.max)
	local list = Paladin.enemies(cid, pos, config.radius)
	Paladin.areaHit(cid, KEY, pos, config.radius, min, max, COMBAT_HOLYDAMAGE, CONST_ME_HOLYDAMAGE)
	Paladin.strike(cid, KEY, list)
end

function onCastSpell(cid, var)
	local glyph = Glyphs.get(cid, KEY)
	local duration = glyph and glyph.lasting and glyph.lasting.duration or Paladin.buffs.divine_bulwark.duration
	Paladin.addBuff(cid, "divine_bulwark", nil, duration)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HOLYAREA)

	if(glyph and glyph.retaliate) then
		addEvent(retaliate, duration, cid, glyph.retaliate)
	end

	Paladin.cast(cid, KEY)
	return true
end
