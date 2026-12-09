-- Ebb and Flow: you swap places with your target (range 5): a party member or a non-boss enemy. An enemy takes 1 stack of Drowning.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.rising = {ms}         the ally you swap with is hasted for `ms`
--   glyph.snare = {slow, ms}    the enemy you swap with is slowed by `slow` (0 to 1) for `ms`
local config = {range = 5}

local function freeTileNear(cid, pos)
	for dx = -1, 1 do
		for dy = -1, 1 do
			local p = {x = pos.x + dx, y = pos.y + dy, z = pos.z}
			if((dx ~= 0 or dy ~= 0) and type(getTileInfo(p)) == "table" and doTileQueryAdd(cid, p, 0, false) == RETURNVALUE_NOERROR) then
				return p
			end
		end
	end

	return nil
end

function onCastSpell(cid, var)
	local target = getCreatureTarget(cid)
	if(target == 0 or target == cid or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return Hydromancer.cancel(cid, "You need a target.")
	end

	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	if(from.z ~= to.z or getDistanceBetween(from, to) > config.range or not isSightClear(from, to, true)) then
		return Hydromancer.cancel(cid, "Your target is too far away.")
	end

	local ally = isPlayer(target) and Cleric.isAlly(cid, target)
	if(not ally and not Hydromancer.canMove(cid, target)) then
		return Hydromancer.cancel(cid, "You cannot swap places with this creature.")
	end

	local tmp = freeTileNear(cid, to)
	if(not tmp) then
		return Hydromancer.cancel(cid, "There is no room to swap.")
	end

	Hydromancer.cast(cid, "ebb and flow") -- skill tree (data/lib/403-hydromancer.lua)
	doSendMagicEffect(from, CONST_ME_WATERSPLASH)
	doSendMagicEffect(to, CONST_ME_WATERSPLASH)
	doTeleportThing(target, tmp, false)
	doTeleportThing(cid, to, false)
	doTeleportThing(target, from, false)

	local glyph = Hydromancer.glyph(cid, "ebb and flow")
	if(ally) then
		if(glyph and glyph.rising) then
			local condition = createConditionObject(CONDITION_HASTE, glyph.rising.ms, false, 9201)
			setConditionFormula(condition, 0.3, -24, 0.3, -24)
			doAddCondition(target, condition)
			doSendMagicEffect(getCreaturePosition(target), CONST_ME_MAGIC_BLUE)
		end
	else
		Hydromancer.addStacks(cid, target, 1)
		if(glyph and glyph.snare and isCreature(target)) then
			Glyphs.paralyze(cid, target, glyph.snare.slow, glyph.snare.ms)
		end

		Hydromancer.strike(cid, "ebb and flow", {target})
	end

	return true
end
