local config = {
	savePlayersOnAdvance = true
}

function onAdvance(cid, skill, oldLevel, newLevel)
	if(skill == SKILL__LEVEL) then
		checkBloodPact(cid, newLevel)
		checkDragonPact(cid, newLevel)
	end

	if(config.savePlayersOnAdvance) then
		doPlayerSave(cid)
	end

	return true
end
