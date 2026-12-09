-- Blood Feast (exura mas sang): INSTANTLY drinks every blood puddle within 4 sqm of you (puddles of anybody; +2 sqm at the Ecstasy tier of the Satiety), and also any blood
-- already on the ground (items 2019, 2020 and 2021 with the blood fluid, such as the blood of the monsters). Distance animation: CONST_ANI_EXPLOSION.
-- Each puddle is worth 1 point of Satiety (3 for the puddles of Blood Rain) and the more puddles, the stronger the buff of 10s (buff "Blood Feast", subId 8952):
--   +1 magic level per puddle (up to +8), +4% speed per puddle (up to +40%) and 2 health per second per puddle (up to 15).
-- Without puddles nearby the spell fails and costs nothing. Costs 6% of the max health (healthpercent in spells.xml).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.reach = {radius}       +`radius` sqm of range                                                          (reach)
--   glyph.sated = {multiplier}   the puddles are worth `multiplier` times more Satiety                           (resource)
local config = {radius = 4, duration = 10000, maxMagic = 8, speedPerPuddle = 0.04, maxSpeed = 0.4, regenPerPuddle = 2, maxRegen = 15}

function onCastSpell(cid, var)
	local glyph = BloodMage.glyph(cid, "blood feast")
	local radius = config.radius + BloodMage.tier(cid).radius + ((glyph and glyph.reach) and glyph.reach.radius or 0)
	local puddles, worth = BloodMage.drink(cid, radius)
	if(puddles <= 0) then
		return BloodMage.cancel(cid, "There is no blood around you.")
	end

	BloodMage.cast(cid, "blood feast") -- skill tree (data/lib/403-bloodmage.lua)
	local duration = BloodMage.duration(cid, config.duration) -- lengthen
	BloodMage.fx("bloodmage_feast", cid, {radius = math.min(4, radius)})
	if(glyph and glyph.sated) then
		worth = worth * glyph.sated.multiplier
	end

	BloodMage.addSatiety(cid, worth)

	local extraRegen = (glyph and glyph.feastRegen) or 0 -- node: +1 health per second per puddle (up to 8 more)
	local magic = math.min(config.maxMagic + ((glyph and glyph.feastMagic) or 0), puddles) -- node: up to 3 more magic levels
	local speed = math.min(config.maxSpeed, puddles * config.speedPerPuddle)
	local regen = math.min(config.maxRegen + extraRegen * 8, puddles * (config.regenPerPuddle + extraRegen))
	BloodMage.statBuff(cid, {
		name = "Blood Feast", duration = duration, subId = BloodMage.feastSubId, effect = CONST_ME_DRAWBLOOD,
		description = "+" .. magic .. " magic level, +" .. math.floor(speed * 100) .. "% speed and " .. regen .. " health per second.",
		params = {[CONDITION_PARAM_STAT_MAGICLEVEL] = magic}
	})
	BloodMage.haste(cid, speed, duration)
	Glyphs.healOverTime(cid, regen * (duration / 1000), duration / 1000, 1000, CONST_ME_MAGIC_RED)
	BloodMage.showSatiety(cid)
	BloodMage.strike(cid, "blood feast", BloodMage.enemiesAround(cid, getCreaturePosition(cid), radius))
	return true
end
