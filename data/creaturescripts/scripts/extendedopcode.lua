-- Extended opcodes sent by the OTClient (only players using it receive the "ExtendedOpcode" event).
-- Standard Tibia clients never send them, so nothing here reaches them.
local OPCODE_DAMAGE_STATS = 100 -- client module game_damagestats
local OPCODE_ACHIEVEMENTS = 101 -- client module game_achievements (the server also pushes "U|name" when an achievement unlocks)
local OPCODE_TITLES = 102 -- client module game_titles (same push when a title unlocks)

function onExtendedOpcode(cid, opcode, buffer)
	if(opcode == OPCODE_DAMAGE_STATS) then
		-- buffer "reset" clears the statistics of the session; anything else is a plain request
		if(buffer == "reset") then
			doPlayerResetDamageStats(cid)
		end

		doPlayerSendExtendedOpcode(cid, OPCODE_DAMAGE_STATS, getPlayerDamageStats(cid))
	elseif(opcode == OPCODE_ACHIEVEMENTS) then
		-- buffer: "overview" or "list|Category|Sub"
		doPlayerSendExtendedOpcode(cid, OPCODE_ACHIEVEMENTS, getPlayerAchievementData(cid, buffer))
	elseif(opcode == OPCODE_TITLES) then
		-- buffer: "overview", "list|Category", "equip|id" or "remove". The title can only be changed inside a protection zone
		-- (the same place of King Johnny, who changes it in the game).
		local action, argument = buffer:match("^(%a+)|?(.*)$")
		if(action == "equip" or action == "remove") then
			if(not getTilePzInfo(getCreaturePosition(cid))) then
				doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "You can only change your title inside a protection zone.")
			elseif(action == "remove") then
				doPlayerSetTitle(cid, "")
			elseif(not doPlayerSetTitle(cid, argument)) then
				doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "You do not have that title.")
			end

			buffer = "overview"
		end

		doPlayerSendExtendedOpcode(cid, OPCODE_TITLES, getPlayerTitleData(cid, buffer))
	end

	return true
end
