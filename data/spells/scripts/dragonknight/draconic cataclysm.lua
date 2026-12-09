-- Draconic Cataclysm (only in Dragon Form): the dragon unleashes its element over 7x7 around you for 4s (4 pulses, power x 0.4 to 0.7 each).
-- fire: rain of meteors | ice: blizzard (frost on every pulse: the third freezes whoever stays) | poison: plague (a stack of venom on every pulse and
-- 1% of your health per enemy hit) | death: draining pulses that heal you 2% of your health per enemy (up to 4 times in total).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.storm = {ticks}    `ticks` pulses instead of 4
--   glyph.wrath = {damage}   the pulses deal `damage` times the damage
local config = {radius = 3, ticks = 4, interval = 1000, damage = {0.4, 0.7}, plagueHeal = 1, drainHeal = 2, drainTargets = 4}

function onCastSpell(cid, var)
	if(not DragonKnight.inForm(cid)) then
		return DragonKnight.cancel(cid, "You need to be in Dragon Form.")
	end

	DragonKnight.cast(cid, "draconic cataclysm") -- skill tree (data/lib/403-dragonknight.lua)
	local glyph = DragonKnight.glyph(cid, "draconic cataclysm")
	local ticks = (glyph and glyph.storm and glyph.storm.ticks) or config.ticks
	local mult = glyph and glyph.wrath and glyph.wrath.damage or nil
	local from = getCreaturePosition(cid)
	local bond = DragonKnight.bond(cid)
	local tiles = DragonKnight.disc(from, config.radius, from)
	local healed = 0

	local function heal(percent)
		if(isCreature(cid) and getCreatureHealth(cid) > 0) then
			doCreatureAddHealth(cid, math.max(1, math.floor(getCreatureMaxHealth(cid) * percent / 100)))
		end
	end

	local pulse = 0
	DragonKnight.zone{cid = cid, tiles = tiles, center = from, radius = config.radius, bond = bond, ticks = ticks, interval = config.interval,
		damage = config.damage, options = {intensity = (bond == "poison" or bond == "ice") and 1 or 0, mult = mult},
		onTick = function(tid)
			if(bond == "poison") then
				heal(config.plagueHeal)
			elseif(bond == "death") then
				pulse = pulse + 1
				if(pulse <= config.drainTargets) then
					heal(config.drainHeal)
				end
			end
		end}

	DragonKnight.strike(cid, "draconic cataclysm", DragonKnight.enemies(cid, from, config.radius))
	return true
end
