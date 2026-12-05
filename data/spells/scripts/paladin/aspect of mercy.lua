-- Aspect of Mercy: toggles the Aspect of Mercy (one aspect at a time; casting the active one removes it). Costs no mana.
-- Mercy: basic attacks heal you for 4% of the damage and your healing spells also heal the party a little.
function onCastSpell(cid, var)
	local aspect = Paladin.toggleAspect(cid, "mercy")
	if(aspect == "none") then
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Aspect removed.")
		return true
	end

	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HOLYAREA)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Aspect of Mercy. Mercy: basic attacks heal you for 4% of the damage and your healing spells also heal the party a little.")
	return true
end
