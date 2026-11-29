-- King Johnny: the promotion (same offer as data/npc/scripts/promotion.lua, with the tutorial step 11) and the titles of the character.
-- Titles (data/XML/titles.xml, src/titles.cpp): "titles" lists the ones the character has, "title <number or name>" wears one,
-- "remove title" takes it off. The worn title gives its bonus and appears when somebody looks at the player.
-- Texts have no accents on purpose (encoding of the files).
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

local node1 = keywordHandler:addKeyword({'promot'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'I can promote you for 20000 gold coins. Do you want me to promote you?'})
	node1:addChildKeyword({'yes'}, StdModule.promotePlayer, {npcHandler = npcHandler, cost = 20000, level = 20, promotion = 1, text = 'Congratulations! You are now promoted.'})
	node1:addChildKeyword({'no'}, StdModule.say, {npcHandler = npcHandler, onlyFocus = true, text = 'Alright then, come back when you are ready.', reset = true})

local TEXTS = {
	explain = {
		en = "A promotion raises your vocation to its higher form: a knight becomes an elite knight, a druid an elder druid, and so on. It needs level 20, a premium account and gold. I will make you the offer now.",
		pt = "Uma promocao eleva a sua vocacao a forma superior: um knight vira elite knight, um druid vira elder druid, e assim por diante. Ela exige nivel 20, conta premium e ouro. Vou lhe fazer a oferta agora."
	},
	benefits = {
		en = "The benefits: your life and mana grow faster with each level, your soul points go up and regenerate quicker, and you lose less when you die (30% less).",
		pt = "Os beneficios: sua vida e mana crescem mais rapido a cada nivel, seus soul points aumentam e regeneram mais rapido, e voce perde menos ao morrer (30% a menos)."
	},
	noTutorial = {
		en = "You are not in the tutorial. Say {promotion} to hear about the promotion.",
		pt = "Voce nao esta no tutorial. Diga {promocao} para saber sobre a promocao."
	},
	titlesHelp = {
		en = "Titles are earned by your own deeds: levels, skills and creatures slain. Wear one and its bonus is yours, and everybody who looks at you will see it. Say {titles} to see yours.",
		pt = "Titulos sao ganhos pelos seus proprios feitos: niveis, skills e criaturas derrotadas. Use um e o bonus e seu, e todos que olharem para voce o verao. Diga {titulos} para ver os seus."
	},
	titlesList = {
		en = "Your titles: TITLES. Say {title <number>} to wear one, or {remove title}. Use !titles to see all of them and how to get the ones you do not have.",
		pt = "Seus titulos: TITLES. Diga {titulo <numero>} para usar um, ou {remover titulo}. Use !titles para ver todos e como conseguir os que voce nao tem."
	},
	noTitles = {
		en = "You have no titles yet. Reach new levels and skills and hunt creatures, and they will come. Use !titles to see what is out there.",
		pt = "Voce ainda nao tem titulos. Alcance novos niveis e skills e cace criaturas, e eles virao. Use !titles para ver o que existe."
	},
	worn = {
		en = "From now on you wear the title NAME. Wear it with pride!",
		pt = "A partir de agora voce usa o titulo NAME. Use-o com orgulho!"
	},
	removed = {
		en = "Your title was taken off.",
		pt = "Seu titulo foi retirado."
	},
	notFound = {
		en = "You do not have such a title. Say {titles} to see the ones you have.",
		pt = "Voce nao tem esse titulo. Diga {titulos} para ver os que voce tem."
	},
	greet = {
		en = "Greetings, |PLAYERNAME|. I can offer you a {promotion}, and I let my subjects wear the {titles} they have earned.",
		pt = "Saudacoes, |PLAYERNAME|. Posso lhe oferecer uma {promocao}, e deixo meus subditos usarem os {titulos} que conquistaram."
	}
}

Language.alias({"promocao", "promover"}, "promotion")
Language.alias({"titulos", "titulo"}, "titles")

local function npcName()
	return getCreatureName(getNpcCid())
end

local function sayText(cid, texts, replacements)
	local text = Language.text(cid, texts)
	for key, value in pairs(replacements or {}) do
		text = text:gsub(key, (tostring(value):gsub("%%", "%%%%")))
	end

	npcHandler:say(text, cid)
end

-- "title 3", "titulo dragon slayer" -> "3", "dragon slayer" (nil when the message is not a title command)
local function getTitleArgument(said)
	for _, word in ipairs({"title", "titulo"}) do
		local argument = said:match("^" .. word .. "%s+(.+)$")
		if(argument) then
			return argument
		end
	end

	return nil
end

-- called before the keywords; returns false when the message was handled here
local function onPlayerSay(cid, class, msg)
	if(not npcHandler:isFocused(cid)) then
		return true
	end

	local said = msg:lower():trim()
	if(getPlayerTutorialQuestStep(cid) == 11 and said:find("promot")) then
		npcHandler:say(Language.text(cid, TEXTS.explain), cid)
		npcHandler:say(Language.text(cid, TEXTS.benefits), cid)
		doPlayerAdvanceTutorialQuest(cid, 11)
		return true
	end

	if(said == "titles" or said == "title" or said == "titulos" or said == "titulo") then
		local list = getPlayerTitlesText(cid)
		if(list == "") then
			sayText(cid, TEXTS.noTitles)
		else
			sayText(cid, TEXTS.titlesList, {TITLES = list})
		end

		return false
	end

	if(said == "remove title" or said == "remover titulo" or said == "title none") then
		doPlayerSetTitle(cid, "")
		sayText(cid, TEXTS.removed)
		return false
	end

	local argument = getTitleArgument(said)
	if(argument) then
		local name = doPlayerSetTitle(cid, argument)
		if(name and name ~= "") then
			sayText(cid, TEXTS.worn, {NAME = name})
		elseif(name) then
			sayText(cid, TEXTS.removed)
		else
			sayText(cid, TEXTS.notFound)
		end

		return false
	end

	return true
end

local function onDefaultMessage(cid, class, msg)
	local said = msg:lower():trim()
	if(npcHandler:isFocused(cid) and (said == "next" or said == "step")) then
		npcHandler:say(getPlayerTutorialHint(cid, npcName()) or Language.text(cid, TEXTS.noTutorial), cid)
		return true
	end

	return false
end

-- greets and tells the next step of the tutorial, if the player is in it
local function onGreet(cid)
	doNpcTutorialHintLater(npcHandler, cid, npcName())
	return true
end

npcHandler:setMessage(MESSAGE_GREET, "Greetings, |PLAYERNAME|. I can offer you a {promotion}, and I let my subjects wear the {titles} they have earned.")
npcHandler:setCallback(CALLBACK_GREET, onGreet)
npcHandler:setCallback(CALLBACK_CREATURE_SAY, onPlayerSay)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, onDefaultMessage)
npcHandler:addModule(FocusModule:new())

Language.add("Greetings, @. I can offer you a {promotion}, and I let my subjects wear the {titles} they have earned.", (TEXTS.greet.pt:gsub("|PLAYERNAME|", "%%1")))
Language.install()
