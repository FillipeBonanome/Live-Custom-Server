-- /weekendevent <key|off|auto>: staff override of the weekend event (until the next restart). Without parameter lists the keys.
function onSay(cid, words, param, channel)
	param = param:lower():gsub("^%s+", ""):gsub("%s+$", "")
	if(param == "auto") then
		WeekendEvents.setForced(nil)
	elseif(param == "off") then
		WeekendEvents.setForced("off")
	else
		local found
		for _, entry in ipairs(WeekendEvents.list) do
			if(entry.key == param) then
				found = entry
			end
		end

		if(not found) then
			local keys = {}
			for _, entry in ipairs(WeekendEvents.list) do
				table.insert(keys, entry.key)
			end

			doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Usage: /weekendevent <" .. table.concat(keys, "|") .. "|off|auto>")
			return true
		end

		WeekendEvents.setForced(found.key)
	end

	local changed = WeekendEvents.apply()
	local active = WeekendEvents.getActive()
	if(changed and active) then
		doBroadcastMessage("[Weekend Event] " .. active.name .. " is active! " .. active.description, MESSAGE_STATUS_WARNING)
	elseif(changed) then
		doBroadcastMessage("[Weekend Event] The weekend event is over.", MESSAGE_STATUS_WARNING)
	end

	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Weekend event now: " .. (active and active.name or "none") .. ".")
	return true
end
