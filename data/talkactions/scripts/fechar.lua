-- /fechar [minutos] : desliga o servidor em N minutos (padrao 5). Os avisos so aparecem quando faltam 5 minutos ou menos
--                     (aos 5, 4, 3, 2, 1 minuto e aos 30s).
-- /fechar cancel    : cancela o desligamento agendado
local DEFAULT_MINUTES = 5
local MAX_MINUTES = 1440
local WARN_FROM = 300 -- segundos: avisos so a partir daqui
local MILESTONES = {300, 240, 180, 120, 60, 30} -- decrescente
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

	if(secondsLeft <= WARN_FROM) then
		if(secondsLeft < 60) then
			doBroadcastMessage("Server is going down in " .. secondsLeft .. " seconds! Log out now to avoid losing progress!")
		elseif(secondsLeft == 60) then
			doBroadcastMessage("Server is going down in 1 minute, please log out now!")
		else
			doBroadcastMessage("Server is going down in " .. (secondsLeft / 60) .. " minutes, please log out.")
		end
	end

	-- proximo marco de aviso abaixo do tempo atual (ou o desligamento)
	local nextLeft = 0
	for _, milestone in ipairs(MILESTONES) do
		if(milestone < secondsLeft) then
			nextLeft = milestone
			break
		end
	end

	closeEvent = addEvent(closeServerTick, (secondsLeft - nextLeft) * 1000, nextLeft)
end

function onSay(cid, words, param, channel)
	param = param:lower():gsub("^%s+", ""):gsub("%s+$", "")
	if(param == "cancel") then
		if(stopClose()) then
			doBroadcastMessage("Server shutdown has been cancelled.")
		else
			doPlayerSendCancel(cid, "No shutdown is scheduled.")
		end
		return true
	end

	local minutes = DEFAULT_MINUTES
	if(param ~= "") then
		minutes = tonumber(param)
		if(not minutes or minutes < 1 or minutes > MAX_MINUTES or minutes ~= math.floor(minutes)) then
			doPlayerSendCancel(cid, "Usage: /fechar [minutes 1-" .. MAX_MINUTES .. "] or /fechar cancel.")
			return true
		end
	end

	if(closeEvent ~= 0) then
		doPlayerSendCancel(cid, "A shutdown is already scheduled. Use /fechar cancel to cancel it.")
		return true
	end

	doPlayerSendTextMessage(cid, MESSAGE_INFO_DESCR, "Server shutdown scheduled in " .. minutes .. " minute(s). Warnings start at 5 minutes.")
	closeServerTick(minutes * 60)
	return true
end
