-- Dragon Knight: keeps the bond buff in place, builds and decays the fury and runs the Dragon Form (once a second).
-- See data/lib/382-dragonknight.lua.
function onThink(interval, lastExecution)
	for _, pid in ipairs(getPlayersOnline()) do
		if(isDragonKnight(pid)) then
			DragonKnight.think(pid)
		elseif(DragonKnight.data[pid]) then
			-- no longer a Dragon Knight (changed vocation): the form and the fury go away
			DragonKnight.endForm(pid, true)
			DragonKnight.clear(pid)
		end
	end

	for id in pairs(DragonKnight.data) do
		if(not isPlayer(id)) then
			DragonKnight.data[id] = nil
		end
	end

	return true
end
