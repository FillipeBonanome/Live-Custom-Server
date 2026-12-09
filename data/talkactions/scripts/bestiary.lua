-- !bestiary <monster name>: details of a monster (client window game_bestiary)
-- !bestiary or !bestiary list: the monsters the player has discovered (client window game_bestiary)
-- !bestiary help: a dialog explaining how the bestiary works
-- suggested level of the monster (the one used by contracts, prey and tasks): the hardcoded table, or the formula for a monster that is not in it yet
local function suggestedLevelOf(name)
	local key = name:lower()
	if(MonsterLevels and MonsterLevels[key]) then
		return MonsterLevels[key]
	end

	if(MonsterLevel and getMonsterList) then
		for _, monster in ipairs(getMonsterList()) do
			if(monster.name:lower() == key) then
				return MonsterLevel.get(monster.name, monster)
			end
		end
	end

	return 0
end

function onSay(cid, words, param, channel)
	param = param:gsub("^%s+", ""):gsub("%s+$", "")
	if(param == "" or param:lower() == "list") then
		if(isPlayerUsingOtclient(cid)) then
			doPlayerSendExtendedOpcode(cid, 107, getPlayerBestiaryData(cid, "overview")) -- window of the client module game_bestiary
		else
			doPlayerSendBestiaryList(cid)
		end

		return true
	end

	if(param:lower() == "help") then
		doPlayerSendBestiary(cid, "")
		return true
	end

	if(not doPlayerSendBestiary(cid, param, suggestedLevelOf(param))) then
		doPlayerSendCancel(cid, "There is no monster called '" .. param .. "' in the bestiary.")
		return true
	end

	-- the dialog box has no room left (1018 characters), so the player's points go to the console
	if(Glyphs and Glyphs.freePoints) then
		local earned, spent, free = Glyphs.earnedPoints(cid), Glyphs.spentPoints(cid), Glyphs.freePoints(cid)
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_ORANGE, "Your bestiary points: " .. free .. " available (" .. earned .. " earned, " .. spent .. " spent on glyphs).")
	else
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_ORANGE, "Your bestiary points: " .. (getPlayerBestiaryPoints(cid) or 0) .. " earned.")
	end

	return true
end
