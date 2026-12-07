-- Arena de teste de vocações (data/lib/414-pvp-test.lua, doc/sistemas/71-arena-teste-vocacoes.md).

-- login: set + poções e volta ao templo (o personagem nunca é gravado, então sempre começa igual)
function onLogin(cid)
	if(not PvpTest.isTester(cid)) then
		return true
	end

	registerCreatureEvent(cid, "PvpTestDeath")
	PvpTest.giveSet(cid)
	doCreatureAddHealth(cid, getCreatureMaxHealth(cid) - getCreatureHealth(cid))
	doCreatureAddMana(cid, getCreatureMaxMana(cid) - getCreatureMana(cid))
	doTeleportThing(cid, PvpTest.getRespawn(cid))
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_ORANGE, "[PvP Test] This character is for testing the vocation: nothing you do here is saved, and you cannot die (you go back to the temple).")
	return true
end

-- a morte é negada: vida e mana cheias, sem condições e de volta ao templo
function onPrepareDeath(cid, deathList)
	if(not PvpTest.isTester(cid)) then
		return true
	end

	doCreatureAddHealth(cid, getCreatureMaxHealth(cid) - getCreatureHealth(cid))
	doCreatureAddMana(cid, getCreatureMaxMana(cid) - getCreatureMana(cid))
	doRemoveConditions(cid, false)
	doPlayerSetPzLocked(cid, false)
	doCreatureSetSkullType(cid, 0)

	local from = getCreaturePosition(cid)
	local to = PvpTest.getRespawn(cid)
	doTeleportThing(cid, to)
	doSendMagicEffect(from, CONST_ME_POFF)
	doSendMagicEffect(to, CONST_ME_TELEPORT)

	for _, killer in ipairs(deathList) do
		if(type(killer) == "number" and isPlayer(killer) and killer ~= cid) then
			doPlayerSendTextMessage(killer, MESSAGE_STATUS_CONSOLE_BLUE, "[PvP Test] You defeated " .. getCreatureName(cid) .. ".")
		end
	end

	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "[PvP Test] You were defeated and went back to the temple.")
	return false
end
