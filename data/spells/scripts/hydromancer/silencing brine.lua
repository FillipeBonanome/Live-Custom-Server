-- Silencing Brine: salt water in the throat of the target (range 5): the spell groups attack and special are exhausted for 4s on a player.
-- A monster has no spell groups, so it is slowed by 50% for 4s. Adds 1 stack of Drowning. Bosses are immune.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.linger = {ms}   the exhaust or the slow lasts `ms` longer
--   glyph.deep = {slow}   all the spell groups of a player are exhausted; a monster is slowed by `slow` (0 to 1)
local config = {range = 5, ms = 4000, slow = 0.5, groups = {"attack", "special"}, allGroups = {"attack", "support", "healing", "special"}}

function onCastSpell(cid, var)
	local target = Hydromancer.target(cid, config.range)
	if(not target) then
		return false
	end

	if(Hydromancer.isBoss(target)) then
		return Hydromancer.cancel(cid, "This creature is immune to the brine.")
	end

	Hydromancer.cast(cid, "silencing brine") -- skill tree (data/lib/403-hydromancer.lua)
	local glyph = Hydromancer.glyph(cid, "silencing brine")
	local ms = config.ms + ((glyph and glyph.linger and glyph.linger.ms) or 0)
	local slow = (glyph and glyph.deep and glyph.deep.slow) or config.slow
	local groups = (glyph and glyph.deep) and config.allGroups or config.groups
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_SMALLICE)
	Hydromancer.exhaust(cid, target, groups, ms, slow)
	Hydromancer.addStacks(cid, target, 1)
	Hydromancer.strike(cid, "silencing brine", {target})
	return true
end
