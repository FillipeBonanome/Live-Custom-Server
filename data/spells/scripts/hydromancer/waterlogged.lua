-- Waterlogged: a wave around you (radius 3) that drenches every enemy: on a player all the spell groups are exhausted for 3s, a monster is slowed
-- by 60% for 3s. Bosses are immune. Does no damage.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.vast = {radius}      the wave reaches `radius` sqm
--   glyph.cleanse = {radius}   you and the allies within `radius` sqm are cleansed of every harmful condition
local config = {radius = 3, ms = 3000, slow = 0.6}

function onCastSpell(cid, var)
	local glyph = Hydromancer.glyph(cid, "waterlogged")
	local radius = (glyph and glyph.vast and glyph.vast.radius) or config.radius
	local from = getCreaturePosition(cid)
	Hydromancer.select(cid, "waterlogged") -- skill tree (data/lib/403-hydromancer.lua)
	local count = 0
	local affected = {}
	for _, tid in ipairs(Hydromancer.enemies(cid, from, radius)) do
		if(Hydromancer.exhaust(cid, tid, {"attack", "support", "healing", "special"}, config.ms, config.slow)) then
			count = count + 1
			table.insert(affected, tid)
		end
	end

	if(count == 0) then
		return Hydromancer.cancel(cid, "There is no enemy around you.")
	end

	Hydromancer.cast(cid, "waterlogged")
	Hydromancer.strike(cid, "waterlogged", affected)
	if(glyph and glyph.cleanse) then
		for _, tid in ipairs(Hydromancer.allies(cid, glyph.cleanse.radius)) do
			Glyphs.cleanse(tid)
			doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
		end
	end

	Hydromancer.effectOn(Hydromancer.disc(from, math.min(radius, 3), from), CONST_ME_WATERSPLASH)
	doSendMagicEffect(from, CONST_ME_BUBBLES)
	return true
end
