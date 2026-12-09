-- Drag Down: a current drags the target (up to 6 sqm) towards you, up to 5 sqm, stopping next to you. Adds 1 stack of Drowning.
-- Bosses cannot be pulled.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.heavy = {slow, ms}    the target dragged is slowed by `slow` (0 to 1) for `ms`
--   glyph.long = {range, sqm}   the range is `range` sqm and it drags up to `sqm` sqm (spells.xml allows range 8)
local config = {range = 6, sqm = 5}

function onCastSpell(cid, var)
	local glyph = Hydromancer.glyph(cid, "drag down")
	local range = (glyph and glyph.long and glyph.long.range) or config.range
	local sqm = (glyph and glyph.long and glyph.long.sqm) or config.sqm
	local target = Hydromancer.target(cid, range)
	if(not target) then
		return false
	end

	if(Hydromancer.isBoss(target)) then
		return Hydromancer.cancel(cid, "This creature is too heavy to be moved.")
	end

	Hydromancer.cast(cid, "drag down") -- skill tree (data/lib/403-hydromancer.lua)
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_SMALLICE)
	Hydromancer.pull(cid, target, sqm)
	doSendMagicEffect(getCreaturePosition(target), CONST_ME_WATERSPLASH)
	Hydromancer.addStacks(cid, target, 1)
	if(glyph and glyph.heavy and isCreature(target)) then
		Glyphs.paralyze(cid, target, glyph.heavy.slow, glyph.heavy.ms)
	end

	Hydromancer.strike(cid, "drag down", {target})
	return true
end
