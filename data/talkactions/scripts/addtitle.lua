-- /addtitle id            -> unlocks the title (id from data/XML/titles.xml) for yourself
-- /addtitle player, id    -> unlocks it for another player
-- Then speak with King Johnny: "title <number>" to wear it.
function onSay(cid, words, param, channel)
	if(param == "") then
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Usage: /addtitle id   or   /addtitle player, id   (ids in data/XML/titles.xml)")
		return true
	end

	local target, id = cid, param
	local name, rest = param:match("^%s*([^,]+)%s*,%s*(.-)%s*$")
	if(name) then
		target = getPlayerByNameWildcard(name)
		id = rest
		if(not target) then
			doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Player not found: " .. name)
			return true
		end
	end

	id = id:lower():gsub("^%s+", ""):gsub("%s+$", "")
	if(hasPlayerTitle(target, id)) then
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, getCreatureName(target) .. " already has the title '" .. id .. "'.")
	elseif(doPlayerAddTitle(target, id)) then
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Title '" .. id .. "' given to " .. getCreatureName(target) .. ".")
	else
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Unknown title id: " .. id)
	end
	return true
end
