-- Current Rush: you glide up to 5 sqm in the direction you face (it stops before walls and obstacles). You and the party members within 3 sqm
-- of where you land are hasted for 3s (condition subId 9201).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.haste = {ms}                    the haste lasts `ms`
--   glyph.wake = {ticks, radius, heal}    where you were a wake heals the allies within `radius` sqm once a second, `ticks` times (heal = factors)
local config = {length = 5, radius = 3, ms = 3000}

function onCastSpell(cid, var)
	local dest
	for _, pos in ipairs(Hydromancer.line(cid, config.length)) do
		if(doTileQueryAdd(cid, pos, 0, false) == RETURNVALUE_NOERROR) then
			dest = pos
		end
	end

	if(not dest) then
		return Hydromancer.cancel(cid, "There is no room.")
	end

	Hydromancer.cast(cid, "current rush") -- skill tree (data/lib/403-hydromancer.lua)
	local glyph = Hydromancer.glyph(cid, "current rush")
	local snapshot = Hydromancer.current -- the wake runs in addEvents: the spell of the nodes is selected again on every tick
	local from = getCreaturePosition(cid)
	doSendMagicEffect(from, CONST_ME_WATERSPLASH)
	doTeleportThing(cid, dest, false)
	doSendMagicEffect(dest, CONST_ME_WATERSPLASH)
	local ms = (glyph and glyph.haste and glyph.haste.ms) or config.ms
	for _, tid in ipairs(Hydromancer.allies(cid, config.radius)) do
		local condition = createConditionObject(CONDITION_HASTE, ms, false, 9201)
		setConditionFormula(condition, 0.3, -24, 0.3, -24)
		doAddCondition(tid, condition)
		doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
	end

	if(glyph and glyph.wake) then
		local wake = glyph.wake
		local function tick(left)
			if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
				return
			end

			if(snapshot) then
				Hydromancer.restore(snapshot)
			end

			doSendMagicEffect(from, CONST_ME_WATERSPLASH)
			for _, tid in ipairs(Cleric.allies(cid, from, wake.radius)) do
				Hydromancer.heal(cid, tid, wake.heal[1], wake.heal[2])
			end

			if(left > 1) then
				addEvent(tick, 1000, left - 1)
			end
		end

		addEvent(tick, 1000, wake.ticks)
	end

	return true
end
