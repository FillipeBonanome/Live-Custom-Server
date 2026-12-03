-- !dungeon list | status | rejoin | leave | enter <dungeon> [normal|hard|nightmare]
-- Players enter the dungeons talking to the NPC (data/npc/scripts/dungeon_master.lua); "enter" here is for the god char
-- (or for everybody when Dungeons.allowCommandEnter is true).
function onSay(cid, words, param, channel)
	if(not Dungeons.isEnabled()) then
		doPlayerSendCancel(cid, "Dungeons are disabled.")
		return true
	end

	local command, rest = param:match("^(%S*)%s*(.-)%s*$")
	command = command:lower()

	if(command == "list" or command == "") then
		local lines = {"Dungeons (talk to the dungeon master to enter):", ""}
		for index, def in ipairs(Dungeons.list) do
			table.insert(lines, def.name .. " [" .. def.key .. "] - level " .. def.minLevel .. "+, " .. def.minPlayers .. "-" .. def.maxPlayers .. " players")
		end

		local left = Dungeons.getDailyLeft(cid)
		table.insert(lines, "")
		table.insert(lines, left and ("Entries left today: " .. left .. " of " .. Dungeons.dailyLimit) or "Entries left today: unlimited")
		table.insert(lines, "Commands: !dungeon status, !dungeon rejoin, !dungeon leave")
		doShowTextDialog(cid, 2160, table.concat(lines, "\n"))
		return true
	end

	if(command == "enter") then
		if(not Dungeons.allowCommandEnter and not Dungeons.isGod(cid)) then
			doPlayerSendCancel(cid, "Talk to the dungeon master to enter a dungeon.")
			return true
		end

		local key, tier = rest:match("^(%S+)%s*(%S*)$")
		if(not key) then
			doPlayerSendCancel(cid, "Usage: !dungeon enter <name> [normal|hard|nightmare].")
			return true
		end

		local ok, message = Dungeons.requestEnter(cid, key, tier ~= "" and tier or "normal")
		if(ok) then
			doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, message)
		else
			doPlayerSendCancel(cid, message)
		end

		return true
	end

	if(command == "status") then
		doShowTextDialog(cid, 2160, Dungeons.getStatusText(cid))
		return true
	end

	if(command == "rejoin") then
		Dungeons.requestRejoin(cid)
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Looking for your dungeon...")
		return true
	end

	if(command == "leave") then
		if(not Dungeons.slotAt(getCreaturePosition(cid))) then
			doPlayerSendCancel(cid, "You are not inside a dungeon.")
			return true
		end

		Dungeons.requestLeave(cid)
		return true
	end

	doPlayerSendCancel(cid, "Usage: !dungeon list | status | rejoin | leave.")
	return true
end
