-- Soulbind: you bind one of your blades to your ally target (party member, up to 5 sqm) for 10 seconds: the ally takes 6% less damage from every element. Does not take the blade away.
function onCastSpell(cid, var)
	local tid = Hydromancer.healTarget(cid, 5)
	if(tid == cid) then
		return Spiritblade.cancel(cid, "You need a party member as target.")
	end

	if(not Spiritblade.need(cid, 1)) then
		return false
	end

	Glyphs.statBuff(tid, {
		name = "Soulbind", duration = 10000, subId = 9501, effect = CONST_ME_MAGIC_BLUE,
		description = "6% less damage from every element.",
		params = Glyphs.absorbAll(6)
	})
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(tid), CONST_ANI_WHIRLWINDSWORD)
	return true
end
