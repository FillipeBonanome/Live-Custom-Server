-- Meditation: you breathe and close your wounds, healing over 4 seconds (level/3 + power x 1.6 to 2.2 in total). Does not give Combo.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.deep  = {heal}      `heal` times the healing
--   glyph.still = {mana, cleanse}   also gives back `mana`% of the maximum mana and removes harmful conditions (poison, fire, paralysis...)
local config = {heal = {1.6, 2.2}, ticks = 4, interval = 1000}

function onCastSpell(cid, var)
	Monk.cast(cid, "meditation") -- skill tree (data/lib/403-monk.lua)
	local glyph = Monk.glyph(cid, "meditation")
	local power, base = Monk.power(cid), getPlayerLevel(cid) / 3
	local min, max = math.floor(base + power * config.heal[1]), math.floor(base + power * config.heal[2])
	local total = math.random(min, math.max(min, max))
	if(glyph and glyph.deep) then
		total = math.floor(total * glyph.deep.heal)
	end

	total = math.floor(total * Monk.healing(cid)) -- nodes: healing
	Glyphs.healOverTime(cid, total, config.ticks, config.interval, CONST_ME_MAGIC_GREEN)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	if(glyph and glyph.still) then
		doPlayerAddMana(cid, math.floor(getCreatureMaxMana(cid) * glyph.still.mana / 100))
		if(glyph.still.cleanse) then
			Glyphs.cleanse(cid)
		end
	end

	return true
end
