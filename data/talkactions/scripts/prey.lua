-- !prey: shows the active prey and how much time is left. Everything else is done with the Huntmaster Kael NPC.
-- Players of the OTClient get the window of the client module game_preywindow (with the sprite of the creature); the others get the message.
function onSay(cid, words, param, channel)
	if(not Prey.isEnabled()) then
		doPlayerSendCancel(cid, "The prey system is disabled.")
		return true
	end

	if(isPlayerUsingOtclient(cid)) then
		doPlayerSendExtendedOpcode(cid, 109, Prey.getClientData(cid))
		return true
	end

	local prey = Prey.get(cid)
	if(prey) then
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Prey: " .. Prey.describe(prey))
	else
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "You have no active prey. Talk to the Huntmaster Kael to get one.")
	end

	return true
end
