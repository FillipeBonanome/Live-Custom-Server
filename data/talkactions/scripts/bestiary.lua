-- !bestiary <monster name>
-- Without a name, a dialog explaining how the bestiary works is shown.
function onSay(cid, words, param, channel)
	param = param:gsub("^%s+", ""):gsub("%s+$", "")
	if(not doPlayerSendBestiary(cid, param)) then
		doPlayerSendCancel(cid, "There is no monster called '" .. param .. "' in the bestiary.")
		return true
	end

	-- the dialog box has no room left (1018 characters), so the player's points go to the console
	if(Glyphs and Glyphs.freePoints) then
		local earned, spent, free = Glyphs.earnedPoints(cid), Glyphs.spentPoints(cid), Glyphs.freePoints(cid)
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_ORANGE, "Your bestiary points: " .. free .. " available (" .. earned .. " earned, " .. spent .. " spent on glyphs).")
	else
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_ORANGE, "Your bestiary points: " .. (getPlayerBestiaryPoints(cid) or 0) .. " earned.")
	end

	return true
end
