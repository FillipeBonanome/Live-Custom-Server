-- Entomb: locks a MONSTER (range 4) in stone: it cannot walk (CONDITION_ROOT) nor attack (CONDITION_PACIFIED) for 5s, and large crystals rise on the free
-- tiles around it for the same time (the crystals of the Geomancer, they block everyone). The monster is NOT immune: damage still hurts it.
-- Bosses and other players are not affected. When the time ends the crystals vanish and the monster is free.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.deep   = {duration}   utility: the monster stays locked for `duration` ms (and the crystals too)
--   glyph.crush  = {damage}     damage: when the time ends the tomb collapses on the monster for power x `damage`
local config = {range = 4, duration = 5000}

local function lock(target, ms)
	for _, kind in ipairs({CONDITION_ROOT, CONDITION_PACIFIED}) do
		doRemoveCondition(target, kind)
		local condition = createConditionObject(kind)
		setConditionParam(condition, CONDITION_PARAM_TICKS, ms)
		doAddCondition(target, condition)
	end
end

function onCastSpell(cid, var)
	local target = Geomancer.target(cid, config.range)
	if(not target) then
		return false
	end

	if(not isMonster(target) or Hydromancer.isBoss(target)) then
		return Geomancer.cancel(cid, "This creature cannot be entombed.") or false
	end

	local glyph = Geomancer.glyph(cid, "entomb")
	local duration = glyph and glyph.deep and glyph.deep.duration or config.duration
	local center = getCreaturePosition(target)
	local gem = Geomancer.gem(cid)

	lock(target, duration)
	doSendMagicEffect(center, CONST_ME_STUN)
	Geomancer.strike(cid, {target})
	Geomancer.cast(cid)

	for x = -1, 1 do
		for y = -1, 1 do
			if(x ~= 0 or y ~= 0) then
				local pos = {x = center.x + x, y = center.y + y, z = center.z}
				if(isSightClear(center, pos, true)) then
					Geomancer.crystal(cid, pos, duration, gem and gem.area)
				end
			end
		end
	end

	if(glyph and glyph.crush) then
		addEvent(function()
			if(isCreature(cid) and isCreature(target)) then
				doSendMagicEffect(getCreaturePosition(target), CONST_ME_GROUNDSHAKER)
				Geomancer.hit(cid, target, glyph.crush.damage * 1.0, glyph.crush.damage * 1.4, {effect = CONST_ME_STONES})
			end
		end, duration)
	end

	return true
end
