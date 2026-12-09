-- Draconic Strike: a sword blow on an adjacent target, power x 1.0 to 1.4 (power = sword skill + sword attack).
-- fire: burning | ice: +1 frost | poison: +1 venom | death: +5% leech (on top of the bond's 10%). Without a bond: plain physical blow.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.fang = {damage, execute = {percent, damage}}   damage multiplier, and a bigger one against a target below `percent`% health
--   glyph.maw  = {leech, fury}                           `leech`% of the damage comes back as a heal over 3s, and `fury` extra fury
local config = {damage = {1.0, 1.4}, deathLeech = 5}

function onCastSpell(cid, var)
	local target = DragonKnight.target(cid, 1)
	if(not target) then
		return false
	end

	DragonKnight.cast(cid, "draconic strike") -- skill tree (data/lib/403-dragonknight.lua)
	local bond = DragonKnight.bond(cid)
	local glyph = DragonKnight.glyph(cid, "draconic strike")
	local mult = 1
	if(glyph and glyph.fang) then
		mult = glyph.fang.damage
		local health, maxHealth = getCreatureHealth(target), getCreatureMaxHealth(target)
		if(maxHealth > 0 and health * 100 < maxHealth * glyph.fang.execute.percent) then
			mult = glyph.fang.execute.damage
		end
	end

	local damage = DragonKnight.hit(cid, target, config.damage[1], config.damage[2], {mult = mult, leech = bond == "death" and config.deathLeech or nil})
	if(damage and glyph and glyph.maw) then
		Glyphs.healOverTime(cid, math.max(3, math.floor(damage * glyph.maw.leech / 100)), 3, 1000, CONST_ME_MAGIC_GREEN)
		DragonKnight.addFury(cid, glyph.maw.fury)
	end

	DragonKnight.strike(cid, "draconic strike", {target})
	return true
end
