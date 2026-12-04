-- !eventos: shows the active weekend event and the bonus of the next weekends.
function onSay(cid, words, param, channel)
	if(not WeekendEvents.isEnabled()) then
		doPlayerSendCancel(cid, "Weekend events are disabled.")
		return true
	end

	local lines = WeekendEvents.getLines(4)
	doShowTextDialog(cid, 1949, "Weekend events (Saturday and Sunday, server time)\n\n" .. table.concat(lines, "\n\n"))
	return true
end
