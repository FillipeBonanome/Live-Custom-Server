-- /testarea: teleports the GM/God to a random free tile of the PvP test arena (PvpTest.arena, data/lib/414-pvp-test.lua).
local fallback = {x = 451, y = 40, z = 7}

function onSay(cid, words, param, channel)
	local destination = PvpTest.getRespawn(cid)
	if(destination.x == getTownTemplePosition(getPlayerTown(cid)).x and destination.y == getTownTemplePosition(getPlayerTown(cid)).y) then
		destination = fallback
	end

	if(not doTeleportThing(cid, destination)) then
		doPlayerSendCancel(cid, "Could not teleport to the test area.")
		return true
	end

	doSendMagicEffect(destination, CONST_ME_TELEPORT)
	return true
end
