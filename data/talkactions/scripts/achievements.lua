-- !achievements [page | name]
-- Without a param it lists the achievements of the account (12 per page); with a name it shows the details/progress of one.
function onSay(cid, words, param, channel)
	param = param:gsub("^%s+", ""):gsub("%s+$", "")
	if(not doPlayerSendAchievements(cid, param)) then
		doPlayerSendCancel(cid, "There is no achievement called '" .. param .. "'.")
	end

	return true
end
