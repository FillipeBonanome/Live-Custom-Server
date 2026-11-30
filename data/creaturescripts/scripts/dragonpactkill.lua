-- Checks the Dragon Knight pact when a Knight kills a Dragon (the kill achievement is counted by the source; the check runs a moment later).
function onKill(cid, target, damage, flags, war)
	if(isPlayer(cid) and isMonster(target) and getCreatureName(target):lower() == "dragon" and isInArray({4, 8}, getPlayerVocation(cid))) then
		addEvent(function(id)
			if(isPlayer(id)) then
				checkDragonPact(id)
			end
		end, 500, cid)
	end

	return true
end
