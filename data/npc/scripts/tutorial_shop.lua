-- Merchants of the temple that are also steps of the tutorial quest (data/lib/201-tutorial.lua): Rashid (step 7) and Yasir (step 8).
-- They are normal shop NPCs (module_shop, items in the xml of the NPC). The quest moves forward when the player says "trade" to them:
-- the shop window opens as always, then the NPC teaches a part of the autoloot (data/talkactions/scripts/autoloot.lua) and tells the next step:
--   Rashid: the list of items (!autoloot add / remove / list / clear)
--   Yasir:  the filters of rarity and unique, and the teleport at TUTORIAL_TELEPORT_POSITION (marked on the map of the player)
-- Each lesson can be heard again later by saying "autoloot" (Yasir also: "rarity", "unique").
-- Texts have no accents on purpose (encoding of the files).
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

-- name of this NPC (read when needed: the script is loaded before the NPC exists in the world)
local function npcName()
	return getCreatureName(getNpcCid())
end

-- step of the quest that is finished by talking to each merchant
local STEPS = {["Rashid"] = 7, ["Yasir"] = 8}

local TEXTS = {
	noTutorial = {
		en = "You are not in the tutorial. Say {trade} to see what I buy.",
		pt = "Voce nao esta no tutorial. Diga {negociar} para ver o que eu compro."
	},
	-- lessons: a list of lines (each one {en, pt}) said one after the other
	["Rashid"] = {
		{
			en = "Carrying loot is tiring, so let the autoloot do it. Type !autoloot add <item> in the chat (for example !autoloot add gold coin) and that item goes from the corpse to your backpack by itself.",
			pt = "Carregar loot cansa, entao deixe o autoloot fazer isso. Digite !autoloot add <item> no chat (por exemplo !autoloot add gold coin) e esse item vai do corpo para a sua mochila sozinho."
		},
		{
			en = "!autoloot remove <item> takes an item off your list, !autoloot list shows it and !autoloot clear empties it. Helmets, armors and weapons are good ones to list: I buy them.",
			pt = "!autoloot remove <item> tira um item da sua lista, !autoloot list mostra a lista e !autoloot clear a esvazia. Elmos, armaduras e armas sao bons itens para listar: eu os compro."
		}
	},
	["Yasir"] = {
		{
			en = "Your list is not the only way. !autoloot rarity epic takes every item of rarity epic or better, even if it is not on your list. Say !autoloot rarity off to turn it off.",
			pt = "A sua lista nao e o unico jeito. !autoloot rarity epic pega todo item de raridade epic ou melhor, mesmo que ele nao esteja na lista. Diga !autoloot rarity off para desligar."
		},
		{
			en = "!autoloot unique on takes every unique, the special named items. And !autoloot ignore add <item> makes sure you never take something. !autoloot filters shows all your filters.",
			pt = "!autoloot unique on pega todo unique, os itens especiais com nome. E !autoloot ignore add <item> garante que voce nunca pegue algo. !autoloot filters mostra todos os seus filtros."
		}
	},
	teleport = {
		en = "When you are ready to hunt, step into the teleport at the temple (143, 52, 7). I marked it on your map.",
		pt = "Quando estiver pronto para cacar, entre no teleport do templo (143, 52, 7). Eu o marquei no seu mapa."
	}
}

Language.alias({"raridade"}, "rarity")
Language.alias({"unico", "unicos", "uniques"}, "unique")

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- says the lines one after the other (half a second apart) and returns the delay after the last one
local function sayLines(cid, lines)
	local delay = 0
	for _, line in ipairs(lines) do
		delay = delay + 500
		addEvent(function()
			if(isPlayer(cid) and npcHandler:isFocused(cid)) then
				npcHandler:say(Language.text(cid, line), cid)
			end
		end, delay)
	end

	return delay
end

-- Rashid and Yasir after "trade" finished the step: the lesson, (Yasir) the teleport and then the next step
local function afterStep(cid)
	local name = npcName()
	local lines = {}
	for _, line in ipairs(TEXTS[name]) do
		table.insert(lines, line)
	end

	if(name == "Yasir") then
		doPlayerMarkTutorialTeleport(cid)
		table.insert(lines, TEXTS.teleport)
	end

	local delay = sayLines(cid, lines)
	addEvent(function()
		if(isPlayer(cid) and npcHandler:isFocused(cid)) then
			local hint = getPlayerTutorialHint(cid, name)
			if(hint) then
				npcHandler:say(hint, cid)
			end
		end
	end, delay + 500)
end

-- called before the keywords: "trade" finishes the step (and the shop opens as usual). Returns true to keep processing the message.
local function onPlayerSay(cid, class, msg)
	if(npcHandler:isFocused(cid) and msg:lower():trim() == "trade") then
		if(doPlayerAdvanceTutorialQuest(cid, STEPS[npcName()])) then
			afterStep(cid)
		end
	end

	return true
end

-- "next": what comes next in the tutorial quest. The lessons can be heard again
local function onDefaultMessage(cid, class, msg)
	if(not npcHandler:isFocused(cid)) then
		return false
	end

	local said = msg:lower():trim()
	if(said == "next" or said == "step") then
		npcHandler:say(getPlayerTutorialHint(cid, npcName()) or Language.text(cid, TEXTS.noTutorial), cid)
		return true
	end

	local name = npcName()
	if(said == "autoloot" or said == "loot" or (name == "Yasir" and (said == "rarity" or said == "unique"))) then
		sayLines(cid, TEXTS[name])
		return true
	end

	if(name == "Yasir" and said == "teleport") then
		npcHandler:say(Language.text(cid, TEXTS.teleport), cid)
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
