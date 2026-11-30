-- Vorgath Wyrmbinder, the dragon knight master of the glyphs. Same system as Thalion Glyphweaver (data/lib/403-glyphs.lua, doc/sistemas/42-glifos.md).
-- The first glyph of a spell costs bestiary points; swapping to the other glyph costs only gold. Prices, levels and the rest are in config.lua.
-- This one only teaches the dragon knight spells (and the Dragon Sovereign ones; works for the staff, to test); the sorcerers talk to Thalion, the paladins to Lysander, the druids to Sylvara, the knights to Dorian, the clerics to Seraphine and the necromancers to Morwen and the assassins to Vesper and the berserkers to Korgan and the archers to Lyra.
-- Speaks the language chosen by the player (data/lib/202-language.lua). The names and descriptions of the glyphs are in english.
-- Texts have no accents on purpose (encoding of the files).
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

-- base vocation whose spells this master rewrites (1 = sorcerer, 2 = druid, 3 = paladin, 4 = knight, 9 = cleric, 11 = necromancer, 13 = assassin, 15 = berserker, 17 = archer, 19 = geomancer, 21 = blood mage, 23 = dragon knight); the staff talks to all of them
local MASTER_VOCATION = 23
local MASTER = {vocation = MASTER_VOCATION}

-- what each player is talking about: {spell = spell entry, letter = "A" | "B" | nil (when there is an offer to confirm)}
local talks = {}

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- portuguese keyword -> english keyword
local ALIASES = {
	["glifo"] = "glyph", ["glifos"] = "glyphs", ["basico"] = "basics", ["pontos"] = "points", ["ponto"] = "points",
	["lista"] = "list", ["magias"] = "list", ["nome"] = "name", ["profissao"] = "job", ["preco"] = "price",
	["precos"] = "price", ["lenda"] = "lore", ["historia"] = "lore", ["cavaleiros dragao"] = "dragon knights", ["cavaleiro dragao"] = "dragon knights",
	["desbloquear"] = "unlock", ["liberar"] = "unlock", ["requisitos"] = "unlock", ["segredo"] = "unlock", ["vinculo"] = "bond", ["dragoes"] = "dragon", ["troca"] = "swap", ["trocar"] = "swap", ["sim"] = "yes", ["nao"] = "no"
}

local TEXTS = {
	greet = {
		en = "Greetings, |NAME|. I am Vorgath Wyrmbinder. Every dragon carries a word of the First Word in its blood, and I can rewrite one of its syllables: a {glyph}. Ask about the {basics}, your {points}, the {lore} or how to {unlock} the path.",
		pt = "Saudacoes, |NAME|. Eu sou Vorgath Wyrmbinder. Todo dragao carrega uma palavra da Primeira Palavra no sangue, e eu posso reescrever uma de suas silabas: um {glifo}. Pergunte do {basico}, dos {pontos}, da {lenda} ou de como {liberar} o caminho."
	},
	farewell = {
		en = "May the First Word echo kindly in you, |NAME|.",
		pt = "Que a Primeira Palavra ecoe com bondade em ti, |NAME|."
	},
	walkaway = {
		en = "Silence is also a syllable. Come back when you wish to speak.",
		pt = "O silencio tambem e uma silaba. Volte quando quiser falar."
	},
	name = {
		en = "Vorgath Wyrmbinder, keeper of the syllables of the dragons. I hunted wyrms for thirty years before I understood that every roar was also a word.",
		pt = "Vorgath Wyrmbinder, guardiao das silabas dos dragoes. Cacei dragoes por trinta anos antes de entender que cada rugido tambem era uma palavra."
	},
	job = {
		en = "I rewrite spells. Each one has two glyphs, A and B, and you keep one of them. Say {basics} and I will explain.",
		pt = "Eu reescrevo magias. Cada uma tem dois glifos, A e B, e voce fica com um deles. Diga {basico} e eu explico."
	},
	lore1 = {
		en = "The old tales say the dragons were never beasts of hunger. They were the keepers of the First Word, and each element they breathe is one of its syllables: fire, ice, venom and the silence of the dead.",
		pt = "Os contos antigos dizem que os dragoes nunca foram bestas de fome. Eram os guardioes da Primeira Palavra, e cada elemento que sopram e uma de suas silabas: fogo, gelo, veneno e o silencio dos mortos."
	},
	lore2 = {
		en = "The dragon knights were knights who slew so many wyrms that the wyrms began to answer them. A dragon does not serve: it lends its blood.",
		pt = "Os cavaleiros dragao foram cavaleiros que mataram tantos dragoes que os dragoes comecaram a responder. Um dragao nao serve: ele empresta o proprio sangue."
	},
	lore3 = {
		en = "Some say it is a pact of respect. Others, that the dragons only recognize in us what we have taken from them. I have asked, and no dragon ever gave me the same answer twice. Ask me how to {unlock} the path, if you wish to walk it.",
		pt = "Alguns dizem que e um pacto de respeito. Outros, que os dragoes so reconhecem em nos o que tomamos deles. Eu perguntei, e nenhum dragao me deu a mesma resposta duas vezes. Pergunte como {liberar} o caminho, se quiser trilha-lo."
	},
	bond = {
		en = "The bond is chosen at level 20: Dragon Lord for fire, Frost Dragon for ice, Ghastly Dragon for venom and Undead Dragon for death. It changes the element, the effect and the shape of every spell.",
		pt = "O vinculo e escolhido no nivel 20: Dragon Lord para fogo, Frost Dragon para gelo, Ghastly Dragon para veneno e Undead Dragon para morte. Ele muda o elemento, o efeito e a forma de cada magia."
	},
	unlock1 = {
		en = "To walk the path you need two things on the same account: a {Knight} that reached level 50, and one hundred dragons slain by a Knight.",
		pt = "Para trilhar o caminho voce precisa de duas coisas na mesma conta: um {Knight} que chegou ao nivel 50, e cem dragoes mortos por um Knight."
	},
	unlock2 = {
		en = "When both marks exist, the pact is sealed in your account by itself, with a message.",
		pt = "Quando as duas marcas existirem, o pacto e selado na sua conta sozinho, com uma mensagem."
	},
	unlockDone = {
		en = "The pact is already sealed in your account. Create a Dragon Knight in the Account Manager.",
		pt = "O pacto ja esta selado na sua conta. Crie um Dragon Knight no Account Manager."
	},
	unlockProgress = {
		en = "Your account has: Knight level 50: LEVEL. Dragons slain: KILLS of 100.",
		pt = "Sua conta tem: Knight nivel 50: LEVEL. Dragoes mortos: KILLS de 100."
	},
	yesWord = {en = "yes", pt = "sim"},
	noWord = {en = "no", pt = "nao"},
	lore2b = {
		en = "The knight takes the {bond} of one of them, and carries its element in his sword and its patience in his wounds.",
		pt = "O cavaleiro assume o {vinculo} de um deles, e carrega seu elemento na espada e sua paciencia nas feridas."
	},
	bond2 = {
		en = "Without a bond your blows are only steel. At level 50, with your fury full, you may become the dragon you bonded to.",
		pt = "Sem vinculo seus golpes sao apenas aco. No nivel 50, com a furia cheia, voce pode se tornar o dragao ao qual se vinculou."
	},
	unlock1b = {
		en = "Not hatchlings, lords, frost or undead ones: the common dragons, the ones the old kings feared. They count only while you are a Knight.",
		pt = "Nao filhotes, lordes, nem os de gelo ou mortos-vivos: os dragoes comuns, os que os antigos reis temiam. Eles so contam enquanto voce e Knight."
	},
	unlock2b = {
		en = "Then, in the Account Manager, create a new character and choose Dragon Knight. He starts at level 8 and learns his spells as he grows.",
		pt = "Depois, no Account Manager, crie um personagem novo e escolha Dragon Knight. Ele comeca no nivel 8 e aprende suas magias ao crescer."
	},
	basics1 = {
		en = "Long ago Azuriel spoke the First Word, and every spell is an echo of it. A {glyph} rewrites one syllable of that echo, and the spell changes for good.",
		pt = "Ha muito tempo Azuriel pronunciou a Primeira Palavra, e toda magia e um eco dela. Um {glifo} reescreve uma silaba desse eco, e a magia muda para sempre."
	},
	basics2 = {
		en = "Each spell has two glyphs, A and B, and you may keep only one. The first one costs bestiary points: what you learned hunting is the ink. Say {points} to see yours, {list} for the spells.",
		pt = "Cada magia tem dois glifos, A e B, e voce so pode ficar com um. O primeiro custa pontos de bestiario: o que voce aprendeu cacando e a tinta. Diga {pontos} para ver os seus, {lista} para as magias."
	},
	basics3 = {
		en = "Swapping to the other glyph needs no points, only gold, and a lot of it: an erased syllable never sounds the same. Say the name of a spell, like {Draconic Strike}, and I will tell you what its glyphs do.",
		pt = "Trocar para o outro glifo nao exige pontos, so ouro, e muito: uma silaba apagada nunca soa igual. Diga o nome de uma magia, como {Draconic Strike}, e eu direi o que seus glifos fazem."
	},
	notSorcerer = {
		en = "I only know the syllables of the dragon knights and their bonds. Other masters will teach yours in time.",
		pt = "Eu so conheco as silabas dos cavaleiros dragao e de seus vinculos. Outros mestres ensinarao as suas com o tempo."
	},
	points = {
		en = "You have FREE bestiary points to spend (EARNED earned, SPENT spent). Hunt and learn about more creatures to earn more.",
		pt = "Voce tem FREE pontos de bestiario para gastar (EARNED ganhos, SPENT gastos). Cace e aprenda sobre mais criaturas para ganhar mais."
	},
	listIntro = {
		en = "Spells and what you need (level, points for the first glyph):",
		pt = "Magias e o que voce precisa (nivel, pontos do primeiro glifo):"
	},
	listMore = {
		en = "Say the name of a spell to hear its glyphs.",
		pt = "Diga o nome de uma magia para ouvir seus glifos."
	},
	spellIntro = {
		en = "SPELL needs level LEVEL. The first glyph costs PRICE bestiary points, swapping costs GOLD gold coins.",
		pt = "SPELL exige nivel LEVEL. O primeiro glifo custa PRICE pontos de bestiario, trocar custa GOLD moedas de ouro."
	},
	glyphLine = {
		en = "Glyph LETTER, NAME: DESCRIPTION",
		pt = "Glifo LETTER, NAME: DESCRIPTION"
	},
	glyphMissing = {
		en = "Glyph LETTER: I have not learned how to write it yet.",
		pt = "Glifo LETTER: ainda nao aprendi a escreve-lo."
	},
	spellChoose = {
		en = "Say {A} or {B} to choose.",
		pt = "Diga {A} ou {B} para escolher."
	},
	spellCurrent = {
		en = "You carry glyph CURRENT on it.",
		pt = "Voce tem o glifo CURRENT nela."
	},
	offerBuy = {
		en = "Carve glyph LETTER (NAME) into SPELL for PRICE bestiary points? You have FREE. {yes} or {no}.",
		pt = "Esculpir o glifo LETTER (NAME) em SPELL por PRICE pontos de bestiario? Voce tem FREE. {sim} ou {nao}."
	},
	offerSwap = {
		en = "Swap SPELL to glyph LETTER (NAME) for GOLD gold coins? The old syllable is lost. {yes} or {no}.",
		pt = "Trocar SPELL pelo glifo LETTER (NAME) por GOLD moedas de ouro? A silaba antiga se perde. {sim} ou {nao}."
	},
	declined = {
		en = "A word spoken in haste is hard to take back. Think it over.",
		pt = "Uma palavra dita com pressa e dificil de desdizer. Pense com calma."
	},
	unknown = {
		en = "I do not know that spell. Say {list} to hear the ones I can rewrite.",
		pt = "Eu nao conheco essa magia. Diga {lista} para ouvir as que posso reescrever."
	},
	pickFirst = {
		en = "Tell me the spell first, for example {Draconic Strike}.",
		pt = "Diga primeiro a magia, por exemplo {Draconic Strike}."
	},
	done = {
		en = "Done. The syllable is written: RESULT",
		pt = "Pronto. A silaba esta escrita: RESULT"
	},
	failed = {
		en = "I cannot do it: REASON",
		pt = "Nao posso fazer isso: REASON"
	}
}

-- the text of the language of cid with |NAME| replaced and the markers (SPELL, PRICE...) filled with the values
local function text(cid, texts, replaces)
	local value = Language.text(cid, texts):gsub("|NAME|", function() return getCreatureName(cid) end)
	for key, replace in pairs(replaces or {}) do
		value = value:gsub(key, function() return tostring(replace) end)
	end

	return value
end

local function say(cid, texts, replaces)
	npcHandler:say(text(cid, texts, replaces), cid)
end

local function isPt(cid)
	return Language.get(cid) == LANGUAGE_PORTUGUESE
end

-- says "prefix" and the entries, splitting in several messages to keep each one short
local function sayList(cid, prefix, entries)
	local part = prefix
	for _, entry in ipairs(entries) do
		if(#part + #entry + 2 > 200) then
			npcHandler:say(part, cid)
			part = ""
		end

		part = part .. " " .. entry
	end

	npcHandler:say(part, cid)
end

-- the failure messages of Glyphs.choose (english) in the language of the player
local function translateError(cid, message)
	if(not isPt(cid)) then
		return message
	end

	if(message == "Choose glyph A or B.") then
		return "Escolha o glifo A ou B."
	elseif(message == "The glyph system is disabled.") then
		return "O sistema de glifos esta desligado."
	elseif(message == "Your vocation cannot use the glyphs of this spell.") then
		return "Sua vocacao nao pode usar os glifos desta magia."
	elseif(message == "This glyph is not available yet.") then
		return "Este glifo ainda nao esta disponivel."
	elseif(message == "You already have this glyph.") then
		return "Voce ja tem este glifo."
	end

	local level, spell = message:match("^You need level (%d+) to use a glyph of (.+)%.$")
	if(level) then
		return "Voce precisa de nivel " .. level .. " para usar um glifo de " .. spell .. "."
	end

	local needed, have = message:match("^You need (%d+) bestiary points %(you have (%d+)%)%.$")
	if(needed) then
		return "Voce precisa de " .. needed .. " pontos de bestiario (voce tem " .. have .. ")."
	end

	local swapSpell, gold = message:match("^Swapping the glyph of (.+) costs (%d+) gold coins%.$")
	if(swapSpell) then
		return "Trocar o glifo de " .. swapSpell .. " custa " .. gold .. " moedas de ouro."
	end

	return message
end

local function pointsText(cid)
	return text(cid, TEXTS.points, {FREE = Glyphs.freePoints(cid), EARNED = Glyphs.earnedPoints(cid), SPENT = Glyphs.spentPoints(cid)})
end

local function spellEntries(cid)
	local entries = {}
	for _, spell in ipairs(Glyphs.spells) do
	if(spell.vocation == MASTER_VOCATION) then
		local mark = ""
		local letter = Glyphs.chosenLetter(cid, spell)
		if(letter) then
			mark = " [" .. letter .. "]"
		end

		table.insert(entries, "{" .. spell.name .. "} (" .. Glyphs.requiredLevel(spell) .. ", " .. Glyphs.cost(spell) .. ")" .. mark .. ",")
	end
	end

	return entries
end

local function explainSpell(cid, spell)
	say(cid, TEXTS.spellIntro, {SPELL = spell.name, LEVEL = Glyphs.requiredLevel(spell), PRICE = Glyphs.cost(spell), GOLD = Glyphs.swapGold(spell)})
	for _, letter in ipairs({"A", "B"}) do
		local glyph = spell.glyphs[letter]
		if(glyph) then
			say(cid, TEXTS.glyphLine, {LETTER = letter, NAME = glyph.name, DESCRIPTION = Glyphs.description(cid, glyph)})
		else
			say(cid, TEXTS.glyphMissing, {LETTER = letter})
		end
	end

	local current = Glyphs.chosenLetter(cid, spell)
	if(current) then
		say(cid, TEXTS.spellCurrent, {CURRENT = current})
	end

	say(cid, TEXTS.spellChoose)
	talks[cid] = {spell = spell}
end

local function offer(cid, spell, letter)
	local glyph = spell.glyphs[letter]
	if(not glyph) then
		say(cid, TEXTS.glyphMissing, {LETTER = letter})
		return
	end

	local current = Glyphs.chosenLetter(cid, spell)
	if(current == letter) then
		npcHandler:say(translateError(cid, "You already have this glyph."), cid)
		return
	end

	talks[cid] = {spell = spell, letter = letter}
	if(current) then
		say(cid, TEXTS.offerSwap, {SPELL = spell.name, LETTER = letter, NAME = glyph.name, GOLD = Glyphs.swapGold(spell)})
	else
		say(cid, TEXTS.offerBuy, {SPELL = spell.name, LETTER = letter, NAME = glyph.name, PRICE = Glyphs.cost(spell), FREE = Glyphs.freePoints(cid)})
	end
end

local function creatureSayCallback(cid, type, msg)
	if(not npcHandler:isFocused(cid)) then
		return false
	end

	msg = msg:lower():trim()
	msg = ALIASES[msg] or msg

	-- "next": what comes next in the tutorial quest (nothing is said when the player is not in it)
	if(msg == "next" or msg == "step") then
		local hint = getPlayerTutorialHint(cid, getCreatureName(getNpcCid()))
		if(hint) then
			npcHandler:say(hint, cid)
			return true
		end
	end

	-- the lore and the way to unlock the vocation are for everyone (the Knights are the ones who need them)
	if(msg == "lore" or msg == "dragon knights" or msg == "dragon knight" or msg == "dragon" or msg == "dragons" or msg == "history") then
		say(cid, TEXTS.lore1)
		say(cid, TEXTS.lore2)
		say(cid, TEXTS.lore2b)
		say(cid, TEXTS.lore3)
		return true
	elseif(msg == "bond" or msg == "bonds") then
		say(cid, TEXTS.bond)
		say(cid, TEXTS.bond2)
		return true
	elseif(msg == "unlock" or msg == "secret" or msg == "requirements" or msg == "become" or msg == "pact" or msg == "knight") then
		if(hasPlayerAchievement(cid, "dragon_bond_pact")) then
			say(cid, TEXTS.unlockDone)
		else
			say(cid, TEXTS.unlock1)
			say(cid, TEXTS.unlock1b)
			say(cid, TEXTS.unlock2)
			say(cid, TEXTS.unlock2b)
			say(cid, TEXTS.unlockProgress, {
				LEVEL = hasPlayerAchievement(cid, "dragon_req_knight") and Language.text(cid, TEXTS.yesWord) or Language.text(cid, TEXTS.noWord),
				KILLS = math.min(100, getPlayerAchievementProgress(cid, "dragon_req_slayer") or 0)
			})
		end

		return true
	end

	if(not Glyphs.canUse(cid, MASTER)) then
		say(cid, TEXTS.notSorcerer)
		return true
	end

	-- answering an offer
	local talk = talks[cid]
	if(talk and talk.letter) then
		if(msg == "yes") then
			talks[cid] = nil
			local ok, result = Glyphs.choose(cid, talk.spell, talk.letter)
			if(ok) then
				say(cid, TEXTS.done, {RESULT = result})
				doSendMagicEffect(getCreaturePosition(cid), CONST_ME_FIREWORK_YELLOW)
			else
				say(cid, TEXTS.failed, {REASON = translateError(cid, result)})
			end

			return true
		elseif(msg == "no") then
			talks[cid] = nil
			say(cid, TEXTS.declined)
			return true
		end
	end

	if(msg == "name" or msg == "korgan") then
		say(cid, TEXTS.name)
	elseif(msg == "job" or msg == "occupation" or msg == "profession" or msg == "bloodbinder") then
		say(cid, TEXTS.job)
	elseif(msg == "basics" or msg == "glyph" or msg == "glyphs" or msg == "help" or msg == "swap" or msg == "price") then
		say(cid, TEXTS.basics1)
		say(cid, TEXTS.basics2)
		say(cid, TEXTS.basics3)
		-- step 9 of the tutorial quest: the glyph master of the vocation of the player explained the glyphs
		doNpcTutorialAdvance(npcHandler, cid, 9, getCreatureName(getNpcCid()))
	elseif(msg == "points" or msg == "bestiary") then
		npcHandler:say(pointsText(cid), cid)
	elseif(msg == "list" or msg == "spells") then
		sayList(cid, text(cid, TEXTS.listIntro), spellEntries(cid))
		say(cid, TEXTS.listMore)
	elseif((msg == "a" or msg == "b") and talk) then
		offer(cid, talk.spell, msg:upper())
	else
		-- the name of a spell, optionally followed by the glyph: "flame strike" or "flame strike a"
		local name, letter = msg:match("^(.-)%s+([ab])$")
		local spell = Glyphs.spell(name or msg)
		if(not spell and name) then
			spell, letter = Glyphs.spell(msg), nil
		end

		if(spell and spell.vocation ~= MASTER_VOCATION) then
			spell = nil
		end

		if(not spell) then
			if(msg == "a" or msg == "b") then
				say(cid, TEXTS.pickFirst)
				return true
			end

			return false
		end

		if(letter) then
			offer(cid, spell, letter:upper())
		else
			explainSpell(cid, spell)
		end
	end

	return true
end

local function onFarewell(cid)
	talks[cid] = nil
	return true
end

-- greeting, farewell and walk away messages depend on the language of who is talking
local function onGreet(cid)
	npcHandler:setMessage(MESSAGE_GREET, text(cid, TEXTS.greet))
	npcHandler:setMessage(MESSAGE_FAREWELL, text(cid, TEXTS.farewell))
	npcHandler:setMessage(MESSAGE_WALKAWAY, text(cid, TEXTS.walkaway))
	doNpcTutorialHintLater(npcHandler, cid, getCreatureName(getNpcCid())) -- tells the next step of the tutorial, if the player is in it
	return true
end

npcHandler:setCallback(CALLBACK_GREET, onGreet)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setCallback(CALLBACK_FAREWELL, onFarewell)
npcHandler:addModule(FocusModule:new())
