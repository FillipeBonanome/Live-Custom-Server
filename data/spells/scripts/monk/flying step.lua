-- Flying Step: you leap next to a target up to 5 SQM away, with a clear path. Does no damage; it is the way in for the strikes. Gives 1 Combo point.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.stride = {range}      the step reaches `range` sqm (instead of 5)
--   glyph.swift  = {duration}   haste (+30%) for `duration` ms after landing
local config = {range = 5}

local function sign(n)
	return n > 0 and 1 or (n < 0 and -1 or 0)
end

function onCastSpell(cid, var)
	local glyph = Monk.glyph(cid, "flying step")
	local target = Monk.target(cid, (glyph and glyph.stride) and glyph.stride.range or config.range)
	if(not target) then
		return false
	end

	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	if(getDistanceBetween(from, to) <= 1) then
		return Monk.cancel(cid, "You are already next to your target.")
	end

	local near = {x = to.x - sign(to.x - from.x), y = to.y - sign(to.y - from.y), z = to.z}
	local dest = getClosestFreeTile(cid, near, false, true)
	if(not dest or getDistanceBetween(dest, to) > 1) then
		return Monk.cancel(cid, "There is no room to land next to your target.")
	end

	Monk.cast(cid, "flying step") -- skill tree (data/lib/403-monk.lua)
	doSendMagicEffect(from, CONST_ME_POFF)
	doTeleportThing(cid, dest)
	doCreatureSetLookDirection(cid, getDirectionTo(dest, to))
	doSendMagicEffect(dest, CONST_ME_TELEPORT)
	if(glyph and glyph.swift) then
		Glyphs.haste(cid, glyph.swift.duration)
	end

	Monk.gain(cid, "flying step")
	return true
end
