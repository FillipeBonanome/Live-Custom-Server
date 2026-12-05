-- Aspect of Wrath: toggles the Aspect of Wrath (one aspect at a time; casting the active one removes it). Costs no mana.
-- Wrath: +10% holy damage, +6% holy on hit, +5% critical chance and +10% damage on spells.
function onCastSpell(cid, var)
	local aspect = Paladin.toggleAspect(cid, "wrath")
	if(aspect == "none") then
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Aspect removed.")
		return true
	end

	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HOLYAREA)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Aspect of Wrath. Wrath: +10% holy damage, +6% holy on hit, +5% critical chance and +10% damage on spells.")
	return true
end
