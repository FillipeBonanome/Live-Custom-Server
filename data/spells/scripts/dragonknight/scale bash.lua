-- Scale Bash: a blow with the shield (needs a shield). Power = shielding skill + defense of the shield, x 1.1 to 1.5, and a 1s stun
-- (monsters with 15000 health or more are only slowed).
-- fire: the shield explodes in 3x3 (power x 0.4 to 0.6) | ice: 1.5s stun | poison: the target takes 15% more damage for 5s | death: decay and 10% more damage for 5s.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.tower = {shield}            the defense of the shield counts `shield` times
--   glyph.wall  = {percent, duration} after the blow you take `percent`% less damage from every element (buff "Shield Wall", subId 9108)
local config = {damage = {1.1, 1.5}, explosion = {0.4, 0.6}, stun = 1000, iceStun = 1500, bossHealth = 15000, weaken = {poison = 15, death = 10}, weakenTime = 5000}

function onCastSpell(cid, var)
	if(not DragonKnight.hasShield(cid)) then
		return DragonKnight.cancel(cid, "You need a shield.")
	end

	local target = DragonKnight.target(cid, 1)
	if(not target) then
		return false
	end

	DragonKnight.cast(cid, "scale bash") -- skill tree (data/lib/403-dragonknight.lua)
	local bond = DragonKnight.bond(cid)
	local glyph = DragonKnight.glyph(cid, "scale bash")
	local power = getPlayerSkillLevel(cid, SKILL_SHIELD) + DragonKnight.shield(cid) * ((glyph and glyph.tower and glyph.tower.shield) or 1)
	if(not DragonKnight.hit(cid, target, config.damage[1], config.damage[2], {power = power})) then
		return true
	end

	if(glyph and glyph.wall) then
		Glyphs.statBuff(cid, {
			name = "Shield Wall", duration = glyph.wall.duration, subId = 9108, effect = CONST_ME_MAGIC_BLUE,
			description = glyph.wall.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.wall.percent)
		})
	end

	if(isCreature(target) and getCreatureHealth(target) > 0) then
		local ms = bond == "ice" and config.iceStun or config.stun
		if(getCreatureMaxHealth(target) >= config.bossHealth) then
			Glyphs.paralyze(cid, target, 0.4, 2000)
		else
			Archer.freeze(target, ms)
		end

		if(bond == "fire") then
			local pos = getCreaturePosition(target)
			doSendMagicEffect(pos, CONST_ME_FIREATTACK)
			DragonKnight.areaHit(cid, DragonKnight.enemies(cid, pos, 1), config.explosion[1], config.explosion[2], {plain = true, power = power})
		elseif(config.weaken[bond]) then
			DragonKnight.weaken(target, config.weaken[bond], config.weakenTime)
		end
	end

	DragonKnight.strike(cid, "scale bash", {target})
	return true
end
