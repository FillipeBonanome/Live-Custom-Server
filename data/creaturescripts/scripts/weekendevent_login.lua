-- Tells the player which weekend event is active and which one comes next.
function onLogin(cid)
	if(getPlayerAccountManager(cid) ~= MANAGER_NONE or not WeekendEvents.isEnabled()) then
		return true
	end

	local active = WeekendEvents.getActive()
	if(active) then
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "[Weekend Event] ACTIVE: " .. WeekendEvents.describe(active))
	end

	local entry, days = WeekendEvents.getUpcoming(1)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "[Weekend Event] Next weekend (in " .. days .. " day" .. (days == 1 and "" or "s") ..
		"): " .. entry.name .. " (" .. entry.short .. "). Use !eventos to see more.")
	return true
end
