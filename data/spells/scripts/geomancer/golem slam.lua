-- Slam of the Stone Golem (monster script): physical hit with the power of the owner, power x 0.5 to 0.8 (glyph.quake of Stone Golem: bigger and in area).
local combat = createCombatObject() -- monster scripts need a combat object

function onCastSpell(cid, var)
	local owner = getCreatureMaster(cid)
	local target = getCreatureTarget(cid)
	if(not owner or owner == cid or not isPlayer(owner) or target == 0 or not isCreature(target)) then
		return false
	end

	local glyph = Geomancer.peek(owner, "stone golem") -- (peek: the golem must not replace the glyph of the spell the owner cast)
	local quake = glyph and glyph.quake
	doSendMagicEffect(getCreaturePosition(target), CONST_ME_GROUNDSHAKER)
	Geomancer.run(owner, "stone golem", function() -- the nodes of the Stone Golem tree (edge, gemmed...) count in its slam
		Geomancer.hit(owner, target, 0.5, 0.8, {multiplier = quake and quake.damage or 1, effect = CONST_ME_STONES, noChain = true})
		if(quake) then
			for _, tid in ipairs(Attacks.around(owner, getCreaturePosition(target), 1)) do
				if(tid ~= target) then
					Geomancer.hit(owner, tid, 0.5, 0.8, {multiplier = quake.damage * 0.6, effect = CONST_ME_STONES, noChain = true})
				end
			end
		end
	end)

	return true
end
