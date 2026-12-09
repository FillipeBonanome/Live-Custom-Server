-- Greater Dragon Mend: a stronger heal over time, 8 ticks, total level/3 + power x 4.5 to 5.6. Renews itself when cast again; at most 2 different heals at once.
-- fire: the ticks come every 0.6s instead of 1s | ice: -10% damage from every element while it lasts (buff "Frost Mantle", subId 9106)
-- poison: cleans every harmful condition (fire, poison, curse...) at the end | death: the ticks heal 30% more if you hit something in the last 3s.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.blood  = {heal}      the total heal is multiplied by `heal`
--   glyph.purify = {immune}    the first tick cleans the harmful conditions and you are immune to paralysis for `immune` ms
local config = {heal = {4.5, 5.6}, ticks = 8, interval = 1000, fireInterval = 600, iceGuard = 10, deathBonus = 1.3, deathWindow = 3}

function onCastSpell(cid, var)
	DragonKnight.cast(cid, "greater dragon mend") -- skill tree (data/lib/403-dragonknight.lua)
	local bond = DragonKnight.bond(cid)
	local glyph = DragonKnight.glyph(cid, "greater dragon mend")
	local total = DragonKnight.healTotal(cid, config.heal[1], config.heal[2]) * ((glyph and glyph.blood and glyph.blood.heal) or 1)
	local tick = total / config.ticks
	local interval = bond == "fire" and config.fireInterval or config.interval

	local onTick
	if(bond == "poison") then
		onTick = function(id, n, ticks)
			if(n == ticks) then
				Glyphs.cleanse(id)
			end
		end
	elseif(bond == "death") then
		onTick = function(id)
			local data = DragonKnight.data[id]
			if(data and os.mtime() / 1000 - data.last <= config.deathWindow) then
				doCreatureAddHealth(id, math.floor(tick * (config.deathBonus - 1)))
				doSendMagicEffect(getCreaturePosition(id), CONST_ME_MORTAREA)
			end
		end
	elseif(bond == "ice") then
		Glyphs.statBuff(cid, {
			name = "Frost Mantle", duration = config.ticks * interval, subId = 9106, effect = CONST_ME_ICEAREA,
			description = config.iceGuard .. "% less damage from every element.", params = Glyphs.absorbAll(config.iceGuard)
		})
	end

	if(glyph and glyph.purify) then
		Glyphs.cleanse(cid)
		Glyphs.paralysisImmunity(cid, glyph.purify.immune)
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
	end

	DragonKnight.heal(cid, "Greater Dragon Mend", total, config.ticks, interval, onTick)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	return true
end
