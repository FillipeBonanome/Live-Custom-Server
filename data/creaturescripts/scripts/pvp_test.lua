-- Arena de teste de vocações (data/lib/414-pvp-test.lua, doc/sistemas/71-arena-teste-vocacoes.md).

-- login: set + poções e volta ao templo (o personagem nunca é gravado, então sempre começa igual)
function onLogin(cid)
	if(not PvpTest.isTester(cid)) then
		return true
	end

	PvpTest.dying[cid] = nil
	registerCreatureEvent(cid, "PvpTestDeath")
	PvpTest.giveSet(cid)
	doCreatureAddHealth(cid, getCreatureMaxHealth(cid) - getCreatureHealth(cid))
	doCreatureAddMana(cid, getCreatureMaxMana(cid) - getCreatureMana(cid))
	-- o tile sorteado no login é a posição inicial do personagem: é para onde ele volta quando "morre"
	local start = PvpTest.getRespawn(cid)
	PvpTest.startPositions[cid] = start
	doTeleportThing(cid, start)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_ORANGE, "[PvP Test] This character is for testing the vocation: nothing you do here is saved, and when you die you are logged out (log in again to continue).")
	return true
end

-- a morte é negada: vida e mana cheias, sem condições e de volta ao templo
function onPrepareDeath(cid, deathList)
	if(not PvpTest.isTester(cid)) then
		return true
	end

	-- com 0 de vida a cura é recusada (combatChangeHealth) e a morte é checada a cada tick: o personagem fica preso em 0 hp.
	-- Por isso ele é deslogado (nada é salvo, volta cheio no próximo login). `dying` evita repetir tudo nos ticks seguintes.
	if(PvpTest.dying[cid]) then
		return false
	end
	PvpTest.dying[cid] = true

	doRemoveConditions(cid, false)
	doPlayerSetPzLocked(cid, false)
	doCreatureSetSkullType(cid, 0)
	local from = getCreaturePosition(cid)
	local to = PvpTest.startPositions[cid] or PvpTest.getRespawn(cid)
	doTeleportThing(cid, to)
	doSendMagicEffect(from, CONST_ME_POFF)
	doSendMagicEffect(to, CONST_ME_TELEPORT)

	for _, killer in ipairs(deathList) do
		if(type(killer) == "number" and isPlayer(killer) and killer ~= cid) then
			doPlayerSendTextMessage(killer, MESSAGE_STATUS_CONSOLE_BLUE, "[PvP Test] You defeated " .. getCreatureName(cid) .. ".")
		end
	end

	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "[PvP Test] You were defeated and are being logged out. Log in again to continue testing.")
	doRemoveCreature(cid) -- kick forçado: deslogar tira o personagem do estado de 0 hp
	return false
end
