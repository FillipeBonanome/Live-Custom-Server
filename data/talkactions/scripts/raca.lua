-- /raca            : lists every race (secret ones included)
-- /raca Orc        : changes your own race
-- /raca Orc, Name  : changes the race of another player (online)
-- God only: ignores the race change cooldown, does not start it and can pick secret races.
function onSay(cid, words, param, channel)
	local raceName, targetName = param, nil
	local comma = param:find(",", 1, true)
	if(comma) then
		raceName = param:sub(1, comma - 1)
		targetName = param:sub(comma + 1):trim()
	end

	raceName = raceName:trim()
	if(raceName == "") then
		local names = {}
		for _, race in ipairs(RACES) do
			table.insert(names, race.name)
		end

		local index, current = getPlayerRace(cid)
		doPlayerSendTextMessage(cid, MESSAGE_INFO_DESCR, "Races: " .. table.concat(names, ", ") .. ". Yours: " .. (current and current.name or "none") .. ". Usage: /raca Race[, Player]")
		return true
	end

	local index, race = getRaceByName(raceName) -- no cid: every race, including the secret ones
	if(not index) then
		doPlayerSendCancel(cid, "Unknown race. Use /raca to list them.")
		return true
	end

	local target = cid
	if(targetName and targetName ~= "") then
		target = getPlayerByNameWildcard(targetName)
		if(not isPlayer(target)) then
			doPlayerSendCancel(cid, "Player " .. targetName .. " not found or offline.")
			return true
		end
	end

	doPlayerSetRace(target, index)
	doSendMagicEffect(getCreaturePosition(target), CONST_ME_MAGIC_BLUE)
	if(target ~= cid) then
		doPlayerSendTextMessage(cid, MESSAGE_INFO_DESCR, getCreatureName(target) .. " is now a " .. race.name .. ".")
		doPlayerSendTextMessage(target, MESSAGE_INFO_DESCR, "Your race was changed to " .. race.name .. ".")
	else
		doPlayerSendTextMessage(cid, MESSAGE_INFO_DESCR, "You are now a " .. race.name .. ".")
	end

	return true
end
