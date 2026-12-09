-- Dragon Mend: a heal over time, 6 ticks of 1s, total level/3 + power x 2.4 to 3.2 (power = sword skill + sword attack, no sword needed). Casting it
-- again renews it (it does not stack); at most 2 different heals over time at once.
-- fire: the last tick heals 50% more | ice: while it lasts you take 8% less damage from every element (buff "Frost Mantle", subId 9106)
-- poison: every tick cleans the harmful conditions | death: the ticks heal 30% more if you hit something in the last 3s.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.swift = {ticks}      the same heal in `ticks` ticks
--   glyph.guard = {physical}   while it lasts you take `physical`% less physical damage (buff "Thick Scales", subId 9107)
local config = {heal = {2.4, 3.2}, ticks = 6, interval = 1000, fireLast = 1.5, iceGuard = 8, deathBonus = 1.3, deathWindow = 3}

function onCastSpell(cid, var)
	DragonKnight.cast(cid, "dragon mend") -- skill tree (data/lib/403-dragonknight.lua)
	local bond = DragonKnight.bond(cid)
	local glyph = DragonKnight.glyph(cid, "dragon mend")
	local ticks = (glyph and glyph.swift and glyph.swift.ticks) or config.ticks
	local total = DragonKnight.healTotal(cid, config.heal[1], config.heal[2])
	local tick = total / ticks

	local onTick
	if(bond == "fire") then
		onTick = function(id, n, ticks)
			if(n == ticks) then
				doCreatureAddHealth(id, math.floor(tick * (config.fireLast - 1)))
				doSendMagicEffect(getCreaturePosition(id), CONST_ME_HITBYFIRE)
			end
		end
	elseif(bond == "poison") then
		onTick = function(id) Glyphs.cleanse(id) end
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
			name = "Frost Mantle", duration = ticks * config.interval, subId = 9106, effect = CONST_ME_ICEAREA,
			description = config.iceGuard .. "% less damage from every element.", params = Glyphs.absorbAll(config.iceGuard)
		})
	end

	if(glyph and glyph.guard) then
		Glyphs.statBuff(cid, {
			name = "Thick Scales", duration = ticks * config.interval, subId = 9107, effect = CONST_ME_MAGIC_GREEN,
			description = glyph.guard.physical .. "% less physical damage.", params = {[CONDITION_PARAM_ABSORB_PHYSICAL] = glyph.guard.physical}
		})
	end

	DragonKnight.heal(cid, "Dragon Mend", total, ticks, config.interval, onTick)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	return true
end
