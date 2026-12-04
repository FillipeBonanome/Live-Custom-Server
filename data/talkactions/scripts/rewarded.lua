-- !rewarded / !premiadas: lists the creatures that currently give bonus experience or loot, with their levels.
-- Players of the OTClient get the window of the client module game_rewarded (with the sprite of each creature); the others get the popup.
function onSay(cid, words, param, channel)
	if(not RewardedMonsters.isEnabled()) then
		doPlayerSendCancel(cid, "The rewarded creatures are disabled.")
		return true
	end

	if(isPlayerUsingOtclient(cid)) then
		doPlayerSendExtendedOpcode(cid, 106, RewardedMonsters.getClientData())
	else
		doPlayerPopupFYI(cid, RewardedMonsters.getDescription())
	end

	return true
end
