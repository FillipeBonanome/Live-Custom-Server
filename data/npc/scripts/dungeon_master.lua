-- Dungeon guide (Gideon the Delver and the other guides): each NPC is specialised in ONE dungeon, set by the XML parameter "dungeon" (the key of
-- data/lib/411-dungeons-defs.lua, ex.: <parameter key="dungeon" value="rotworm"/>). It sends the players to that dungeon only and tells everything
-- about it: level, group, what to do to open the boss, the boss, and the rewards (experience, gold and the possible prizes with their chances,
-- uniques included), all read from the definition, so the text is never out of date. Speaks the language chosen by the player.
-- To make a guide for another dungeon: copy the NPC xml, change the name, the look and the "dungeon" parameter, and place it on the map.
-- Texts have no accents on purpose (encoding of the files).
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local DUNGEON_KEY = NpcSystem.getParameter("dungeon") or ""

-- what each player is talking about: {ask = true when waiting for the confirmation}
local talks = {}

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- the dungeon of this guide (read when needed: the definitions are loaded with the libs)
local function getDungeon()
	return Dungeons.getDefinition(DUNGEON_KEY)
end

-- portuguese word -> english word
local ALIASES = {
	["masmorra"] = "dungeon", ["calabouco"] = "dungeon", ["entrar"] = "enter", ["ir"] = "enter", ["go"] = "enter", ["vamos"] = "enter",
	["premio"] = "rewards", ["premios"] = "rewards", ["premiacao"] = "rewards", ["premiacoes"] = "rewards", ["recompensa"] = "rewards", ["recompensas"] = "rewards", ["reward"] = "rewards", ["prizes"] = "rewards", ["prize"] = "rewards",
	["hoje"] = "today", ["entradas"] = "today", ["limite"] = "today", ["limit"] = "today",
	["sim"] = "yes", ["nao"] = "no", ["normal"] = "yes", ["dificil"] = "hard", ["pesadelo"] = "nightmare",
	["ajuda"] = "help", ["comandos"] = "help", ["sair"] = "help"
}

local TEXTS = {
	greet = {
		en = "Welcome, |NAME|. I guard the way down to |DUNGEON|. Ask me about the {dungeon}, its {rewards}, how many entries you have left {today}, or say {enter}.",
		pt = "Bem-vindo, |NAME|. Eu guardo o caminho para |DUNGEON|. Pergunte sobre a {masmorra}, as {recompensas}, quantas entradas voce ainda tem {hoje}, ou diga {entrar}."
	},
	greetNone = {
		en = "Welcome, |NAME|. I have no dungeon to show you right now.",
		pt = "Bem-vindo, |NAME|. Eu nao tenho nenhuma masmorra para te mostrar agora."
	},
	farewell = {en = "Good luck down there, |NAME|.", pt = "Boa sorte la embaixo, |NAME|."},
	walkaway = {en = "Come back when you want to see the depths.", pt = "Volte quando quiser ver as profundezas."},
	help = {
		en = "Say {dungeon} to hear about |DUNGEON| and its rewards, then {yes} to go in. You may go in |LIMIT| times a day. Inside, {!dungeon status} shows the progress and {!dungeon leave} takes you out; the prizes of a victory come in a backpack when you are teleported out.",
		pt = "Diga {masmorra} para saber de |DUNGEON| e das recompensas, depois {sim} para entrar. Voce pode entrar |LIMIT| vezes por dia. La dentro, {!dungeon status} mostra o progresso e {!dungeon leave} te tira de la; os premios de uma vitoria vem numa backpack quando voce e teleportado para fora."
	},
	today = {
		en = "You have |LEFT| of |LIMIT| entries left today.",
		pt = "Voce ainda tem |LEFT| de |LIMIT| entradas hoje."
	},
	todayGod = {
		en = "For you there is no limit.",
		pt = "Para voce nao ha limite."
	},
	describe = {
		en = "|DUNGEON|: level |LEVEL|+, |MIN| to |MAX| players. You have to |REQ|, and then the boss {|BOSS|} opens its lair. You have |TIME| minutes.",
		pt = "|DUNGEON|: nivel |LEVEL|+, de |MIN| a |MAX| jogadores. Voce precisa |REQ|, e entao o chefe {|BOSS|} abre o covil. Voce tem |TIME| minutos."
	},
	rewardsHead = {
		en = "Reward of |DUNGEON|: |EXP| experience and |GOLD| gold coins, always.",
		pt = "Recompensa de |DUNGEON|: |EXP| de experiencia e |GOLD| moedas de ouro, sempre."
	},
	rewardsHeadNoGold = {
		en = "Reward of |DUNGEON|: |EXP| experience, always.",
		pt = "Recompensa de |DUNGEON|: |EXP| de experiencia, sempre."
	},
	training = {
		en = "Also |MIN| minutes of training time, to be used with the Drillmaster to train your skills.",
		pt = "Tambem |MIN| minutos de tempo de treino, para usar com o Drillmaster e treinar suas skills."
	},
	prizes = {
		en = "Possible prizes (each one has its own chance): ",
		pt = "Premios possiveis (cada um com a sua chance): "
	},
	uniques = {
		en = "And the unique items of this dungeon: ",
		pt = "E os itens unicos desta masmorra: "
	},
	bag = {
		en = "The prizes come in a backpack when you are teleported out after the victory. Hard and nightmare give more.",
		pt = "Os premios vem numa backpack quando voce e teleportado para fora depois da vitoria. Hard e nightmare dao mais."
	},
	bagNormalOnly = {
		en = "The prizes come in a backpack when you are teleported out after the victory.",
		pt = "Os premios vem numa backpack quando voce e teleportado para fora depois da vitoria."
	},
	ask = {
		en = "Do you want to go to |DUNGEON|? Say {yes}|TIERS|, or {no}.",
		pt = "Quer ir para |DUNGEON|? Diga {sim}|TIERS|, ou {nao}."
	},
	tiersEn = " for normal, or {hard} or {nightmare} for a harder one (more monsters, better rewards)",
	tiersPt = " para normal, ou {dificil} ou {pesadelo} para uma mais dificil (mais monstros, premios melhores)",
	no = {en = "As you wish.", pt = "Como quiser."},
	onlyNormal = {en = "This dungeon only has the normal difficulty. Say {yes} to go.", pt = "Esta masmorra so tem a dificuldade normal. Diga {sim} para ir."},
	other = {
		en = "I only know the way to |DUNGEON|. Other guides take the adventurers to the other dungeons.",
		pt = "Eu so conheco o caminho para |DUNGEON|. Outros guias levam os aventureiros para as outras masmorras."
	},
	pick = {
		en = "Say {dungeon} to hear about |DUNGEON|, or {enter} to go.",
		pt = "Diga {masmorra} para saber de |DUNGEON|, ou {entrar} para ir."
	}
}

local REQUIREMENTS = {
	kills = {en = "slay |N| monsters", pt = "matar |N| monstros"},
	elites = {en = "defeat the guardians of the seals", pt = "derrotar os guardioes dos selos"},
	altars = {en = "awaken |N| altars", pt = "despertar |N| altares"},
	clear = {en = "clear the whole dungeon", pt = "limpar a masmorra inteira"}
}

local function isPt(cid)
	return Language.get(cid) == LANGUAGE_PORTUGUESE
end

local function text(cid, texts, replaces)
	local value = Language.text(cid, texts):gsub("|NAME|", function() return getCreatureName(cid) end)
	for key, replace in pairs(replaces or {}) do
		value = value:gsub("|" .. key .. "|", function() return tostring(replace) end)
	end

	return value
end

local function say(cid, texts, replaces)
	npcHandler:say(text(cid, texts, replaces), cid)
end

-- says prefix and the entries (comma separated), splitting in several messages to keep each one short
local function sayList(cid, prefix, entries)
	local part = prefix
	for index, entry in ipairs(entries) do
		local piece = entry .. (index < #entries and ", " or ".")
		if(#part + #piece > 190) then
			npcHandler:say(part, cid)
			part = ""
		end

		part = part .. piece
	end

	npcHandler:say(part, cid)
end

-- "20%" or "2.5%"
local function percent(value)
	if(value == math.floor(value)) then
		return string.format("%d%%", value)
	end

	return string.format("%.1f%%", value)
end

local function itemLabel(item)
	local count = item.count or 1
	local name = getItemNameById(item.id)
	if(type(count) == "table") then
		return count[1] .. "-" .. count[2] .. " " .. name .. " (" .. percent(item.chance or 100) .. ")"
	elseif(count > 1) then
		return count .. " " .. name .. " (" .. percent(item.chance or 100) .. ")"
	end

	return name .. " (" .. percent(item.chance or 100) .. ")"
end

local function requirementsText(cid, def)
	local parts = {}
	for _, req in ipairs(def.requirements) do
		local texts = REQUIREMENTS[req.type] or REQUIREMENTS.clear
		table.insert(parts, (Language.text(cid, texts):gsub("|N|", tostring(req.amount or (def.elite and def.elite.count) or 2))))
	end

	return table.concat(parts, isPt(cid) and " e " or " and ")
end

local function describe(cid, def)
	say(cid, TEXTS.describe, {
		DUNGEON = def.name, LEVEL = def.minLevel, MIN = def.minPlayers, MAX = def.maxPlayers, BOSS = def.boss.name,
		TIME = math.floor(def.timeLimit / 60), REQ = requirementsText(cid, def)
	})
end

-- the experience, the gold and the possible prizes of the dungeon (normal difficulty)
local function rewards(cid, def)
	local r = def.rewards or {}
	if(r.gold) then
		say(cid, TEXTS.rewardsHead, {DUNGEON = def.name, EXP = r.exp or 0, GOLD = r.gold[1] .. " - " .. r.gold[2]})
	else
		say(cid, TEXTS.rewardsHeadNoGold, {DUNGEON = def.name, EXP = r.exp or 0})
	end

	if(r.trainingMinutes and r.trainingMinutes > 0) then
		say(cid, TEXTS.training, {MIN = r.trainingMinutes})
	end

	local prizes = {}
	for _, item in ipairs(r.items or {}) do
		table.insert(prizes, itemLabel(item))
	end

	if(#prizes > 0) then
		sayList(cid, text(cid, TEXTS.prizes), prizes)
	end

	local uniques = {}
	for _, unique in ipairs(r.uniques or {}) do
		table.insert(uniques, unique.name .. " (" .. percent(unique.chance or 0) .. ")")
	end

	if(#uniques > 0) then
		sayList(cid, text(cid, TEXTS.uniques), uniques)
	end

	say(cid, def.tiers and TEXTS.bagNormalOnly or TEXTS.bag)
end

-- does the message talk about another dungeon (not the one of this guide)?
local function mentionsOtherDungeon(msg, def)
	for _, other in ipairs(Dungeons.list) do
		if(other.key ~= def.key and (msg:find(other.key, 1, true) or msg:find(other.name:lower(), 1, true))) then
			return true
		end
	end

	return false
end

local function tiersText(cid, def)
	if(def.tiers) then
		return ""
	end

	return isPt(cid) and TEXTS.tiersPt or TEXTS.tiersEn
end

local function sayToday(cid)
	local left = Dungeons.getDailyLeft(cid)
	if(left == nil) then
		say(cid, TEXTS.todayGod)
	else
		say(cid, TEXTS.today, {LEFT = left, LIMIT = Dungeons.dailyLimit})
	end
end

-- everything about the dungeon and the question
local function offer(cid, def)
	talks[cid] = {ask = true}
	describe(cid, def)
	rewards(cid, def)
	sayToday(cid)
	say(cid, TEXTS.ask, {DUNGEON = def.name, TIERS = tiersText(cid, def)})
end

local function enter(cid, def, tierKey)
	local ok, message = Dungeons.requestEnter(cid, def.key, tierKey)
	npcHandler:say(message, cid)
	talks[cid] = nil
	return ok
end

local function creatureSayCallback(cid, type, msg)
	if(not npcHandler:isFocused(cid)) then
		return false
	end

	local def = getDungeon()
	if(not def) then
		return false
	end

	msg = msg:lower():trim()
	local word = ALIASES[msg] or msg
	local talk = talks[cid]

	-- the answer to "do you want to go?"
	if(talk and talk.ask) then
		if(word == "yes") then
			enter(cid, def, "normal")
			return true
		elseif(word == "hard" or word == "nightmare") then
			if(def.tiers) then
				say(cid, TEXTS.onlyNormal)
			else
				enter(cid, def, word)
			end

			return true
		elseif(word == "no") then
			talks[cid] = nil
			say(cid, TEXTS.no)
			return true
		end
	end

	if(word == "help") then
		say(cid, TEXTS.help, {DUNGEON = def.name, LIMIT = Dungeons.dailyLimit})
		return true
	end

	if(word == "today") then
		sayToday(cid)
		return true
	end

	if(mentionsOtherDungeon(msg, def)) then
		say(cid, TEXTS.other, {DUNGEON = def.name})
		return true
	end

	if(word == "dungeon" or word == "enter" or msg:find(def.key, 1, true) or msg:find(def.name:lower(), 1, true)) then
		offer(cid, def)
		return true
	end

	if(word == "rewards") then
		rewards(cid, def)
		return true
	end

	if(word == "yes" or word == "no") then
		say(cid, TEXTS.pick, {DUNGEON = def.name})
		return true
	end

	return false
end

local function onFarewell(cid)
	talks[cid] = nil
	return true
end

-- greeting, farewell and walk away messages depend on the language of who is talking
local function onGreet(cid)
	talks[cid] = nil
	local def = getDungeon()
	npcHandler:setMessage(MESSAGE_GREET, def and text(cid, TEXTS.greet, {DUNGEON = def.name}) or text(cid, TEXTS.greetNone))
	npcHandler:setMessage(MESSAGE_FAREWELL, text(cid, TEXTS.farewell))
	npcHandler:setMessage(MESSAGE_WALKAWAY, text(cid, TEXTS.walkaway))
	return true
end

npcHandler:setCallback(CALLBACK_GREET, onGreet)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setCallback(CALLBACK_FAREWELL, onFarewell)
npcHandler:addModule(FocusModule:new())
