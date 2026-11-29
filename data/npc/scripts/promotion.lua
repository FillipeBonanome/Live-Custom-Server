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

-- Tutorial quest, step 11 (data/lib/201-tutorial.lua): the king explains the promotion. Asking about it ("promotion") finishes the quest,
-- then the normal offer below follows. Texts have no accents on purpose (encoding of the files).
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
	}
}

Language.alias({"promocao", "promover"}, "promotion")

local function npcName()
	return getCreatureName(getNpcCid())
end

-- called before the keywords (the offer is a keyword); returns true to keep processing the message
local function onPlayerSay(cid, class, msg)
	if(npcHandler:isFocused(cid) and getPlayerTutorialQuestStep(cid) == 11 and msg:lower():find("promot")) then
		npcHandler:say(Language.text(cid, TEXTS.explain), cid)
		npcHandler:say(Language.text(cid, TEXTS.benefits), cid)
		doPlayerAdvanceTutorialQuest(cid, 11)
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

-- tells the next step of the tutorial, if the player is in it
local function onGreet(cid)
	doNpcTutorialHintLater(npcHandler, cid, npcName())
	return true
end

npcHandler:setCallback(CALLBACK_GREET, onGreet)
npcHandler:setCallback(CALLBACK_CREATURE_SAY, onPlayerSay)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, onDefaultMessage)
npcHandler:addModule(FocusModule:new())

Language.install()
