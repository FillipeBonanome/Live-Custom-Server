-- Keeps the weekend event multipliers in the engine and announces the start and the end of the event. Every 30 s and on startup.
function onThink(interval, lastExecution)
	if(WeekendEvents.apply() and not WeekendEvents.starting) then
		local active = WeekendEvents.getActive()
		if(active) then
			doBroadcastMessage("[Weekend Event] " .. active.name .. " has started! " .. active.description .. " Use !eventos to see the next ones.", MESSAGE_STATUS_WARNING)
		else
			doBroadcastMessage("[Weekend Event] The weekend event is over. Use !eventos to see the bonus of the next weekend.", MESSAGE_STATUS_WARNING)
		end
	end

	return true
end

function onStartup()
	WeekendEvents.starting = true
	WeekendEvents.apply()
	WeekendEvents.starting = nil
	return true
end
