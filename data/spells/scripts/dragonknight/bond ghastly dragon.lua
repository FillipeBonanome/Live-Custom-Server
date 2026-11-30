-- Bond: Ghastly Dragon. Binds you to a Ghastly Dragon: every Dragon Knight spell changes to poison and its effect (see data/lib/382-dragonknight.lua) and the basic
-- attacks deal +25% of the damage as poison. Casting it again removes the bond (back to physical). Level 20, costs no mana, 1s of cooldown.
-- Without a bond every spell is physical and has no bonus. You cannot change the bond while you are in Dragon Form.
function onCastSpell(cid, var)
	local bond, reason = DragonKnight.toggle(cid, "poison")
	if(not bond) then
		return DragonKnight.cancel(cid, reason)
	end

	if(bond == "physical") then
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Draconic bond removed: physical attacks.")
		return true
	end

	local def = DragonKnight.bonds[bond]
	doSendMagicEffect(getCreaturePosition(cid), def.big)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_RED)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Draconic bond: " .. def.name .. ".")
	return true
end
