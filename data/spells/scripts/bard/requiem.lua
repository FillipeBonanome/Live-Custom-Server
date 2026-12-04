-- Requiem: the ultimate. For 8 seconds your songs count double: the buffs and the pulses of your songs are twice as strong. You need a song playing.
function onCastSpell(cid, var)
	if(#Bard.songs(cid) == 0) then
		return Bard.cancel(cid, "You need a song playing.")
	end

	Bard.boost(cid, 8)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_SOUND_WHITE)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Requiem: your songs are twice as strong for 8 seconds.")
	return true
end
