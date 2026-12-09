-- Tidal Shove: a wave that pushes the target up to 3 sqm away from you (it stops at walls and obstacles) and adds 1 stack of Drowning.
-- Bosses cannot be pushed.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.strong = {sqm}   pushes `sqm` sqm
--   glyph.splash = {sqm}   the enemies next to the target are pushed `sqm` sqm too (and get 1 stack)
local config = {range = 5, sqm = 3}

function onCastSpell(cid, var)
	local target = Hydromancer.target(cid, config.range)
	if(not target) then
		return false
	end

	if(Hydromancer.isBoss(target)) then
		return Hydromancer.cancel(cid, "This creature is too heavy to be moved.")
	end

	Hydromancer.cast(cid, "tidal shove") -- skill tree (data/lib/403-hydromancer.lua)
	local glyph = Hydromancer.glyph(cid, "tidal shove")
	local sqm = (glyph and glyph.strong and glyph.strong.sqm) or config.sqm
	local neighbours = {}
	if(glyph and glyph.splash) then
		for _, tid in ipairs(Hydromancer.enemies(cid, getCreaturePosition(target), 1)) do
			if(tid ~= target) then
				table.insert(neighbours, tid)
			end
		end
	end

	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_SMALLICE)
	Hydromancer.push(cid, target, sqm)
	doSendMagicEffect(getCreaturePosition(target), CONST_ME_WATERSPLASH)
	Hydromancer.addStacks(cid, target, 1)
	for _, tid in ipairs(neighbours) do
		Hydromancer.push(cid, tid, glyph.splash.sqm)
		doSendMagicEffect(getCreaturePosition(tid), CONST_ME_WATERSPLASH)
		Hydromancer.addStacks(cid, tid, 1)
	end

	table.insert(neighbours, target)
	Hydromancer.strike(cid, "tidal shove", neighbours)
	return true
end
