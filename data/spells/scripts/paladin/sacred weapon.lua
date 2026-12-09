-- Sacred Weapon: blesses the weapon in your hands for 2 minutes: basic attacks deal +15% of the damage as holy damage (+1% every 25 levels).
-- Needs a weapon. It adds up with the Radiant Strikes of the Cleric (both are "on hit holy").
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.bonus = n                    +n% more holy on hit
--   glyph.share = {radius, percent}    party members within `radius` sqm get a blessing of `percent`% holy on hit for the same time
local KEY = "paladin/sacred weapon"

function onCastSpell(cid, var)
	if(not Paladin.weapon(cid)) then
		doPlayerSendCancel(cid, "You need a weapon in your hands.")
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
		return false
	end

	local glyph = Glyphs.get(cid, KEY)
	local bonus = math.floor(getPlayerLevel(cid) / 25) + (glyph and glyph.bonus or 0)
	Paladin.addBuff(cid, "sacred_weapon", {[CONDITION_PARAM_ONHIT_HOLY] = bonus})
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HOLYAREA)

	if(glyph and glyph.share) then
		local base = Paladin.buffs.sacred_weapon.params[CONDITION_PARAM_ONHIT_HOLY]
		for _, tid in ipairs(Paladin.allies(cid, getCreaturePosition(cid), glyph.share.radius)) do
			if(tid ~= cid) then
				-- the blessing of the party is the glyph value (the base value is taken off)
				Paladin.addBuff(tid, "sacred_weapon", {[CONDITION_PARAM_ONHIT_HOLY] = glyph.share.percent - base})
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_HOLYAREA)
			end
		end
	end

	Paladin.cast(cid, KEY)
	return true
end
