-- Extended opcodes sent by the OTClient (only players using it receive the "ExtendedOpcode" event).
-- Standard Tibia clients never send them, so nothing here reaches them.
local OPCODE_DAMAGE_STATS = 100 -- client module game_damagestats
local OPCODE_ACHIEVEMENTS = 101 -- client module game_achievements (the server also pushes "U|name" when an achievement unlocks)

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
	end

	return true
end
