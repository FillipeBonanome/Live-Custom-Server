-- A player that logs in inside the dungeon area goes to the temple, unless that dungeon is still running (relog during a run).
function onLogin(cid)
	local slot = Dungeons.slotAt(getCreaturePosition(cid))
	if(slot and not Dungeons.getActiveSlots()[slot]) then
		Dungeons.sendToTemple(cid)
	end

	return true
end
