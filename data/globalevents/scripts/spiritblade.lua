-- Once a second, for every Spiritblade and Soulsworn online: the blades come back one by one and strike the target of the player.
-- See data/lib/387-spiritblade.lua.
function onThink(interval, lastExecution)
	local online = {}
	for _, pid in ipairs(getPlayersOnline()) do
		online[pid] = true
		if(isSpiritblade(pid)) then
			Spiritblade.tick(pid)
		end
	end

	-- states of players that left
	for cid in pairs(Spiritblade.states) do
		if(not online[cid]) then
			Spiritblade.states[cid] = nil
		end
	end

	return true
end
