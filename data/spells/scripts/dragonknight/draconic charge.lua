-- Draconic Charge: you leap up to 4 sqm to the side of your target and hit the enemies around the landing (3x3), power x 0.8 to 1.2.
-- It leaves a zone for 4s: fire = crater of flames | ice = frozen ground (frost on whoever stands there) | poison = toxic cloud | death = a pool that heals you.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.leap  = {range, damage}                 the leap reaches `range` sqm and the landing deals `damage` times the damage
--   glyph.guard = {percent, duration, fury}       on landing you take `percent`% less damage from every element for `duration` ms (buff "Landing Guard", subId 9109) and gain `fury`
local config = {range = 5, damage = {0.8, 1.2}, zone = {0.12, 0.2}, iceZone = {0.08, 0.12}, ticks = 4, heal = 2}

local function landing(cid, target)
	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	if(getDistanceBetween(from, to) <= 1) then
		return from
	end

	-- the tile next to the target on the line from you to it
	local dx, dy = to.x - from.x, to.y - from.y
	local steps = math.max(math.abs(dx), math.abs(dy))
	local pos = {x = from.x + math.floor(dx * (steps - 1) / steps + 0.5), y = from.y + math.floor(dy * (steps - 1) / steps + 0.5), z = from.z}
	if(isSightClear(from, pos, true) and doTileQueryAdd(cid, pos, 0, false) == RETURNVALUE_NOERROR) then
		return pos
	end

	return nil
end

function onCastSpell(cid, var)
	local glyph = DragonKnight.glyph(cid, "draconic charge")
	local target = DragonKnight.target(cid, (glyph and glyph.leap and glyph.leap.range) or config.range)
	if(not target) then
		return false
	end

	local dest = landing(cid, target)
	if(not dest) then
		return DragonKnight.cancel(cid, "There is no room to land.")
	end

	DragonKnight.cast(cid, "draconic charge") -- skill tree (data/lib/403-dragonknight.lua)
	local from = getCreaturePosition(cid)
	local bond = DragonKnight.bond(cid)
	local def = DragonKnight.def(cid)
	if(dest.x ~= from.x or dest.y ~= from.y) then
		doSendMagicEffect(from, CONST_ME_POFF)
		doTeleportThing(cid, dest)
	end

	doSendMagicEffect(dest, def.big)
	local tiles = DragonKnight.disc(dest, 1, dest)
	local enemies = DragonKnight.enemies(cid, dest, 1)
	DragonKnight.areaHit(cid, enemies, config.damage[1], config.damage[2], {mult = glyph and glyph.leap and glyph.leap.damage or nil})
	DragonKnight.strike(cid, "draconic charge", enemies)
	if(glyph and glyph.guard) then
		Glyphs.statBuff(cid, {
			name = "Landing Guard", duration = glyph.guard.duration, subId = 9109, effect = CONST_ME_MAGIC_BLUE,
			description = glyph.guard.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.guard.percent)
		})
		DragonKnight.addFury(cid, glyph.guard.fury)
	end

	if(bond ~= "physical") then
		local onTick
		if(bond == "death") then
			onTick = function(tid)
				if(isCreature(cid)) then
					local pos = getCreaturePosition(cid)
					if(math.abs(pos.x - dest.x) <= 1 and math.abs(pos.y - dest.y) <= 1 and pos.z == dest.z) then
						doCreatureAddHealth(cid, math.max(1, math.floor(getCreatureMaxHealth(cid) * config.heal / 100)))
					end
				end
			end
		end

		DragonKnight.zone{cid = cid, tiles = tiles, center = dest, radius = 1, bond = bond, ticks = config.ticks, interval = 1000,
			damage = bond == "ice" and config.iceZone or config.zone, options = {intensity = bond == "ice" and 1 or 0}, onTick = onTick}
	end

	return true
end
