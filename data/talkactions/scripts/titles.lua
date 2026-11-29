-- !titles [page]
-- Lists the titles of the character (unlocked and locked, with the requirement and the bonus). To wear one, speak with King Johnny.
function onSay(cid, words, param, channel)
	doPlayerSendTitles(cid, param)
	return true
end
