-- /fechar        : desliga o servidor em 5 minutos (aviso a cada minuto + aviso aos 30s)
-- /fechar cancel : cancela o desligamento agendado
local TOTAL_SECONDS = 300
local closeEvent = 0

local function stopClose()
	if(closeEvent ~= 0) then
		stopEvent(closeEvent)
		closeEvent = 0
		return true
	end
	return false
end

-- secondsLeft: segundos restantes ate o desligamento
function closeServerTick(secondsLeft)
	if(secondsLeft <= 0) then
		closeEvent = 0
		doSetGameState(GAMESTATE_SHUTDOWN)
		return
	end

	local nextStep = 60
	if(secondsLeft == 30) then
		doBroadcastMessage("Server is going down in 30 seconds! Log out now to avoid losing progress!")
		nextStep = 30
	else
		local minutes = secondsLeft / 60
		if(minutes == 1) then
			doBroadcastMessage("Server is going down in 1 minute, please log out now!")
			nextStep = 30 -- proximo aviso aos 30s
		else
			doBroadcastMessage("Server is going down in " .. minutes .. " minutes, please log out.")
		end
	end

	closeEvent = addEvent(closeServerTick, nextStep * 1000, secondsLeft - nextStep)
end

function onSay(cid, words, param, channel)
	if(param:lower() == "cancel") then
		if(stopClose()) then
			doBroadcastMessage("Server shutdown has been cancelled.")
		else
			doPlayerSendCancel(cid, "No shutdown is scheduled.")
		end
		return true
	end

	if(closeEvent ~= 0) then
		doPlayerSendCancel(cid, "A shutdown is already scheduled. Use /fechar cancel to cancel it.")
		return true
	end

	closeServerTick(TOTAL_SECONDS)
	return true
end
