-- Aspect of Vigil: toggles the Aspect of Vigil (one aspect at a time; casting the active one removes it). Costs no mana.
-- Vigil: you take 6% less damage from every element.
function onCastSpell(cid, var)
	local aspect = Paladin.toggleAspect(cid, "vigil")
	if(aspect == "none") then
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Aspect removed.")
		return true
	end

	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HOLYAREA)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Aspect of Vigil. Vigil: you take 6% less damage from every element.")
	return true
end
