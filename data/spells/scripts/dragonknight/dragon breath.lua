-- Dragon Breath: the breath of the bond, power x 1.2 to 1.8 (no sword needed).
-- fire: cone of 5 sqm | ice: a line of 6 sqm that goes through everyone | poison: toxic cloud 3x3 on your target for 5s | death: ray on your target with 40% leech
-- Without a bond: a short physical cone. In Dragon Form the breath is bigger (cone 7, line 8, cloud 5x5).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.deep   = {reach, damage}   the breath reaches `reach` sqm farther and deals `damage` times the damage
--   glyph.linger = {stacks}          everyone hit gets `stacks` extra stacks of the status of the bond
local config = {damage = {1.2, 1.8}, cone = 5, line = 6, range = 5, cloudDamage = {0.2, 0.3}, cloudTicks = 5, deathLeech = 40, physicalCone = 3}

function onCastSpell(cid, var)
	local from = getCreaturePosition(cid)
	local bond = DragonKnight.bond(cid)
	local form = DragonKnight.inForm(cid)
	local glyph = DragonKnight.glyph(cid, "dragon breath")
	local reach = (glyph and glyph.deep and glyph.deep.reach) or 0
	local enemies = {}
	local options = {mult = glyph and glyph.deep and glyph.deep.damage or nil, intensity = glyph and glyph.linger and (1 + glyph.linger.stacks) or nil}

	if(bond ~= "poison" and bond ~= "death") then
		DragonKnight.cast(cid, "dragon breath") -- skill tree (data/lib/403-dragonknight.lua)
	end

	if(bond == "physical" or bond == "fire") then
		local length = bond == "fire" and ((form and config.cone + 2 or config.cone) + reach) or (config.physicalCone + reach)
		local tiles = DragonKnight.cone(cid, length)
		DragonKnight.effectOn(tiles, bond == "fire" and CONST_ME_FIREAREA or CONST_ME_HITAREA)
		enemies = DragonKnight.enemiesOn(cid, tiles, from, length)
		DragonKnight.areaHit(cid, enemies, config.damage[1], config.damage[2], options)
	elseif(bond == "ice") then
		local tiles = Archer.line(cid, (form and config.line + 2 or config.line) + reach)
		DragonKnight.effectOn(tiles, CONST_ME_ICEAREA)
		enemies = DragonKnight.enemiesOn(cid, tiles, from, #tiles + 1)
		DragonKnight.areaHit(cid, enemies, config.damage[1], config.damage[2], options)
	else
		local target = DragonKnight.target(cid, config.range + reach)
		if(not target) then
			return false
		end

		DragonKnight.cast(cid, "dragon breath") -- skill tree (data/lib/403-dragonknight.lua)
		local tpos = getCreaturePosition(target)
		if(bond == "poison") then
			local radius = form and 2 or 1
			local tiles = DragonKnight.disc(tpos, radius, tpos)
			DragonKnight.effectOn(tiles, CONST_ME_POISONAREA)
			enemies = DragonKnight.enemies(cid, tpos, radius)
			DragonKnight.areaHit(cid, enemies, config.damage[1], config.damage[2], options)
			DragonKnight.zone{cid = cid, tiles = tiles, center = tpos, radius = radius, bond = "poison", ticks = config.cloudTicks, interval = 1000,
				damage = config.cloudDamage, options = {intensity = options.intensity or 1}}
		else
			doSendDistanceShoot(from, tpos, CONST_ANI_DEATH)
			options.leech = config.deathLeech
			DragonKnight.hit(cid, target, config.damage[1], config.damage[2], options)
			enemies = {target}
		end
	end

	DragonKnight.strike(cid, "dragon breath", enemies)
	return true
end
