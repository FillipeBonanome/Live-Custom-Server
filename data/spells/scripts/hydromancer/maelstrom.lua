-- Maelstrom: a whirlpool at your target (range 6, radius 2) for 4s: every second it pulls the enemies 1 sqm towards its center and hits them for
-- level/5 + magic level x 0.25 to 0.35, 1 stack of Drowning per tick. Bosses are not pulled.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long = {ticks}   the whirlpool lasts `ticks` seconds
--   glyph.crush = {sqm}    it pulls `sqm` sqm per second
local config = {range = 6, radius = 2, ticks = 4, interval = 1000, damage = {0.25, 0.35}, sqm = 1}

function onCastSpell(cid, var)
	local target = Hydromancer.target(cid, config.range)
	if(not target) then
		return false
	end

	Hydromancer.cast(cid, "maelstrom") -- skill tree (data/lib/403-hydromancer.lua)
	local glyph = Hydromancer.glyph(cid, "maelstrom")
	local snapshot = Hydromancer.current -- the pulses run in addEvents: the spell of the nodes is selected again on every one
	local hit = {}
	local ticks = (glyph and glyph.long and glyph.long.ticks) or config.ticks
	local sqm = (glyph and glyph.crush and glyph.crush.sqm) or config.sqm
	local center = getCreaturePosition(target)
	local tiles = Hydromancer.disc(center, config.radius, center)
	local function tick(left)
		if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
			return
		end

		if(snapshot) then
			Hydromancer.restore(snapshot)
		end

		Hydromancer.effectOn(tiles, CONST_ME_WATERSPLASH)
		doSendMagicEffect(center, CONST_ME_BUBBLES)
		for _, tid in ipairs(Hydromancer.enemiesOn(cid, tiles, center, config.radius)) do
			Hydromancer.pull(cid, tid, sqm, center)
			Hydromancer.hit(cid, tid, config.damage[1], config.damage[2])
			hit[tid] = true
		end

		local list = {}
		for tid in pairs(hit) do
			table.insert(list, tid)
		end

		Hydromancer.strike(cid, "maelstrom", list) -- the nodes of this spell only debuff the enemies (no mana or health per hit: it pulses)
		hit = {}

		if(left > 1) then
			addEvent(tick, config.interval, left - 1)
		end
	end

	doSendDistanceShoot(getCreaturePosition(cid), center, CONST_ANI_SMALLICE)
	tick(ticks)
	return true
end
