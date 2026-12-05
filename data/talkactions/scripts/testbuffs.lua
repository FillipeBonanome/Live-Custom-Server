-- /testbuffs [quantidade]
-- Teste do overflow do savePlayer: adiciona varios buffs (um por categoria) com descricoes longas,
-- confere o tamanho da string do storage e salva o personagem. Se o servidor nao cair, esta corrigido.
function onSay(cid, words, param, channel)
	if(param == "0") then
		for i = 1, 40 do
			removeCreatureBuff(cid, "TestBuff" .. i)
		end

		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Test buffs removed.")
		return true
	end

	local count = math.max(1, math.min(tonumber(param) or 12, 40))
	for i = 1, count do
		addCreatureBuff(cid, {
			category = "TestBuff" .. i,
			name = "Test Buff Number " .. i,
			duration = 600000,
			description = "Descricao longa de teste " .. i .. ": +15% fire resistance, +30 health every 3 seconds and +5% critical chance."
		})
	end

	local raw = getCreatureStorage(cid, Buffs.storage)
	local size = type(raw) == "string" and #raw or 0
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, count .. " buffs added, buff storage = " .. size .. " chars (old buffer: 280). Saving...")

	local ok = doPlayerSave(cid)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "Save finished without crashing (result: " .. tostring(ok) .. "). Use /testbuffs 0 to clear the test buffs.")
	return true
end
