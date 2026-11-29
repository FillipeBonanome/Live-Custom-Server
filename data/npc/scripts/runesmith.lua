-- Durnok Runebrand, the runesmith. Carves the enchantment runes (blank rune + gold + gems, see lib/399-runecarving.lua).
-- Tier 1 runes for everybody; the next tiers need the respect of the NPC, earned delivering the items of his missions.
-- Speaks the language chosen by the player (data/lib/202-language.lua). Names of runes, items, tiers and ranks are not translated.
-- Texts have no accents on purpose (encoding of the files).
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

-- what each player is being asked: {name = "Flaming"}
local talks = {}

-- topics of step 3 of the tutorial (all must be heard)
local RUNE_NODES = {"rune", "enchantment", "blank", "respect"}
-- topics of step 10 (second visit, before the king): runes again, rarity and unique items
local ITEM_NODES = {"rune", "enchantment", "rarity", "unique"}
local STEP_NODES = {[3] = RUNE_NODES, [10] = ITEM_NODES}

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- portuguese keyword -> english keyword
local ALIASES = {
	["proximo"] = "next", ["proxima"] = "next", ["etapa"] = "next", ["passo"] = "next", ["proximo passo"] = "next", ["proxima etapa"] = "next",
	["nome"] = "name", ["basico"] = "basics", ["encantamento"] = "enchantment", ["encantamentos"] = "enchantments",
	["profissao"] = "profession", ["ferreiro"] = "runesmith", ["runa em branco"] = "blank rune", ["runa"] = "runes",
	["runas"] = "runes", ["raridade"] = "rarity", ["raridades"] = "rarity", ["unico"] = "unique", ["unicos"] = "unique", ["uniques"] = "unique", ["item unico"] = "unique", ["itens unicos"] = "unique", ["esculpir"] = "carve", ["respeito"] = "respect", ["missao"] = "mission", ["missoes"] = "missions",
	["tarefa"] = "task", ["entregar"] = "deliver", ["pronto"] = "done", ["lista"] = "list", ["preco"] = "price",
	["precos"] = "prices", ["custo"] = "cost", ["gema"] = "gems", ["gemas"] = "gems", ["geomante"] = "gems",
	["gema violeta"] = "violet gem", ["gema amarela"] = "yellow gem", ["gema verde"] = "green gem", ["gema vermelha"] = "red gem",
	["gema azul"] = "blue gem", ["violeta"] = "violet", ["amarela"] = "yellow", ["verde"] = "green", ["vermelha"] = "red", ["azul"] = "blue", ["sim"] = "yes", ["nao"] = "no"
}

local TEXTS = {
	greet = {
		en = "Ha! Another pair of hands that wants the stone to sing, |NAME|? I am Durnok Runebrand. Bring me a {blank rune}, gold and gems and I will {carve} you a rune. Or earn my {respect} and I will teach you the old, mighty ones. New to the craft? Ask me what a {rune} really is. I also sell {gems} for geomancers.",
		pt = "Ha! Mais um par de maos que quer fazer a pedra cantar, |NAME|? Eu sou Durnok Runebrand. Traga-me uma {runa em branco}, ouro e gemas e eu {esculpirei} uma runa para ti. Ou ganhe o meu {respeito} e eu te ensinarei as antigas e poderosas. Novo no oficio? Pergunte o que uma {runa} realmente e. Tambem vendo {gemas} para geomantes."
	},
	farewell = {
		en = "Strike true and stand tall, |NAME|! The mountain remembers those who do not flinch.",
		pt = "Golpeie com firmeza e erga-se, |NAME|! A montanha lembra dos que nao recuam."
	},
	walkaway = {
		en = "Even the finest chisel rests sometimes. Come back when you are ready.",
		pt = "Ate o melhor cinzel descansa as vezes. Volte quando estiver pronto."
	},
	carved = {
		en = "Hah! Listen to it hum. A {RUNE} rune, fresh from the anvil. Use it on gear with a free slot, and make the enemy regret it!",
		pt = "Hah! Ouca-a zumbir. Uma runa {RUNE}, fresquinha da bigorna. Use-a em um equipamento com slot livre, e faca o inimigo se arrepender!"
	},
	comeBack = {
		en = " Come back when you have it all, I am not going anywhere.",
		pt = " Volte quando tiver tudo, eu nao vou a lugar nenhum."
	},
	declined = {
		en = "No shame in thinking twice. A rushed rune is a broken rune.",
		pt = "Nao ha vergonha em pensar duas vezes. Runa apressada e runa quebrada."
	},
	name = {
		en = "Durnok Runebrand, last keeper of the Brand-Forge. My beard is older than this city's walls, and my chisel is older than my beard.",
		pt = "Durnok Runebrand, ultimo guardiao da Forja-Brand. Minha barba e mais velha que as muralhas desta cidade, e meu cinzel e mais velho que minha barba."
	},
	runeNode = {
		en = "Hear me, young one. Runes here are not spells: nobody casts them anymore. A rune is an {enchantment} carved in stone, and once it sits on a piece of gear, it stays there forever.",
		pt = "Escute, jovem. As runas aqui nao sao magias: ninguem mais as conjura. Uma runa e um {encantamento} esculpido na pedra, e uma vez posta em um equipamento, la fica para sempre."
	},
	enchantNode = {
		en = "Gear with a rarity, from uncommon to legendary, has free slots: the higher the rarity, the more slots. Use a carved rune on the item and a slot is filled with a permanent bonus. But a rune does not make itself. It starts as a {blank rune}.",
		pt = "Equipamentos com raridade, de uncommon a legendary, tem slots livres: quanto maior a raridade, mais slots. Use uma runa esculpida no item e um slot e preenchido com um bonus permanente. Mas a runa nao se faz sozinha. Ela comeca como uma {runa em branco}."
	},
	blankNode = {
		en = "The rune merchants sell blank ones. Bring one to me with gold and gems of the element, say the name of the rune you want, like {Flaming}, and I will explain it and carve it for you. The simple runes are for everybody. The mighty ones, only for those who earn my {respect}.",
		pt = "Os mercadores de runas vendem as em branco. Traga uma a mim com ouro e gemas do elemento, diga o nome da runa que quer, como {Flaming}, e eu a explicarei e a esculpirei para ti. As runas simples sao para todos. As poderosas, so para quem ganha o meu {respeito}."
	},
	respectNode = {
		en = "Respect is earned with {missions}: I ask for goods, you bring them, and the mountain takes note. Say {list} to hear what I carve for you now, {price} for what it costs.",
		pt = "O respeito se ganha com {missoes}: eu peco mercadorias, voce as traz, e a montanha toma nota. Diga {lista} para ouvir o que esculpo para ti agora, {preco} para o que custa."
	},
	questDone = {
		en = "Quest log updated: now speak with Huntmaster Kael, who stands to the left of the temple (not inside it), and ask him what gives a hunter an advantage.",
		pt = "Quest log atualizado: agora fale com Huntmaster Kael, que fica a esquerda do templo (nao dentro dele), e pergunte a ele o que da vantagem a um cacador."
	},
	questDone10 = {
		en = "Quest log updated: now go back up and speak with King Johnny, at the temple, about the promotion.",
		pt = "Quest log atualizado: agora suba e fale com o Rei Johnny, no templo, sobre a promocao."
	},
	basicsEnd10 = {
		en = "That is all a runesmith can tell you about gear. Now go back up: King Johnny waits at the temple to speak of the {promotion}.",
		pt = "Isso e tudo que um ferreiro de runas pode dizer sobre equipamentos. Agora suba: o Rei Johnny espera no templo para falar da {promocao}."
	},
	rune10 = {
		en = "Back so soon, young one? Good. Remember: a rune is an {enchantment} carved in stone, and it never leaves the gear it was set on. Now you have seen the monsters and the gold, so listen closely.",
		pt = "Ja de volta, jovem? Otimo. Lembre-se: uma runa e um {encantamento} esculpido na pedra, e nunca sai do equipamento em que foi posta. Agora voce ja viu os monstros e o ouro, entao escute bem."
	},
	enchant10 = {
		en = "To enchant: get a {blank rune} from the rune merchants, bring it to me with gold and gems, and I carve the rune you name. Then USE the carved rune on a piece of gear with a free slot and the bonus is yours for good. Gear with no free slot cannot take it, and that is where {rarity} comes in.",
		pt = "Para encantar: pegue uma {runa em branco} com os mercadores de runas, traga-a com ouro e gemas e eu esculpo a runa que voce nomear. Depois USE a runa esculpida em um equipamento com slot livre e o bonus e seu para sempre. Equipamento sem slot livre nao a aceita, e e ai que entra a {raridade}."
	},
	rarityNode = {
		en = "Items dropped by creatures may come with a rarity: Uncommon, Rare, Epic and Legendary, from the most common to the rarest. The higher the rarity, the stronger its bonuses and the more free slots for runes. Ordinary gear has none. Hunters keep an eye out for any glow on the corpse. But there is something above them all: the {unique} items.",
		pt = "Itens dropados por criaturas podem vir com raridade: Uncommon, Rare, Epic e Legendary, do mais comum ao mais raro. Quanto maior a raridade, mais fortes os bonus e mais slots livres para runas. Equipamento comum nao tem nenhuma. Cacadores ficam de olho em qualquer brilho no corpo. Mas existe algo acima de todas: os itens {unicos}."
	},
	uniqueNode = {
		en = "A unique item has its own name and its own bonuses, made by no forge, and there is only that one kind of it. The bosses of the invasions carry them, and some creatures drop them rarely. If you ever find one, keep it close: it is worth more than gold.",
		pt = "Um item unico tem nome proprio e bonus proprios, nao feitos por nenhuma forja, e existe so aquele tipo. Os chefes das invasoes os carregam, e algumas criaturas os dropam raramente. Se algum dia achar um, guarde bem: vale mais que ouro."
	},
	noTutorial = {
		en = "You are not in the tutorial, young one. Ask me what a {rune} is, or about a {blank rune}.",
		pt = "Voce nao esta no tutorial, jovem. Pergunte o que e uma {runa}, ou sobre uma {runa em branco}."
	},
	basicsEnd = {
		en = "Now you know what the stone asks. But a rune is worth little if you do not know what you hunt: go to Huntmaster Kael, who stands to the left of the temple (not inside it), and ask him what gives a hunter an {advantage}.",
		pt = "Agora voce sabe o que a pedra pede. Mas uma runa vale pouco se voce nao sabe o que caca: va ate Huntmaster Kael, que fica a esquerda do templo (nao dentro dele), e pergunte a ele o que da {vantagem} a um cacador."
	},
	job = {
		en = "I wake the sleeping power in blank stone. Anyone can swing a sword, but a rune carries a piece of the mountain's heart. That is craft!",
		pt = "Eu desperto o poder adormecido na pedra em branco. Qualquer um balanca uma espada, mas uma runa carrega um pedaco do coracao da montanha. Isso e oficio!"
	},
	blank = {
		en = "Bring me a {blank rune} (the rune merchants sell them), some gold and gems of the element, and say the name of the rune you want, I will tell you what it does. Say {list} to hear which ones I know.",
		pt = "Traga-me uma {runa em branco} (os mercadores de runas as vendem), um pouco de ouro e gemas do elemento, e diga o nome da runa que quer, eu direi o que ela faz. Diga {lista} para ouvir quais eu conheco."
	},
	respectText = {
		en = "Your rank is {RANK} with RESPECT respect. I carve {TIER} runes and the ones below.",
		pt = "Seu rank e {RANK} com RESPECT de respeito. Eu esculpo runas {TIER} e as abaixo dela."
	},
	respectNext = {
		en = " MISSING more respect and I will carve TIER runes for you.",
		pt = " Mais MISSING de respeito e eu esculpirei runas TIER para ti."
	},
	respectMax = {
		en = " There is nothing left I can teach you, the stone itself bows to you.",
		pt = " Nao ha mais nada que eu possa te ensinar, a propria pedra se curva a ti."
	},
	noMissions = {
		en = "You have delivered everything I asked. I have no more missions, only respect for you.",
		pt = "Voce entregou tudo o que pedi. Nao tenho mais missoes, apenas respeito por ti."
	},
	missionTail = {
		en = " Say {deliver} when you have them. It is worth RESPECT respect.",
		pt = " Diga {entregar} quando os tiver. Vale RESPECT de respeito."
	},
	deliverOk = {
		en = "Now THAT is quality! You earned {GAINED respect}.",
		pt = "Agora ISSO e qualidade! Voce ganhou {GAINED de respeito}."
	},
	deliverRank = {
		en = " From today you are {RANK}, and the stronger runes are yours to command. Say {list} to see them!",
		pt = " A partir de hoje voce e {RANK}, e as runas mais fortes sao suas para comandar. Diga {lista} para ve-las!"
	},
	listTier = {
		en = "TIER runes:",
		pt = "Runas TIER:"
	},
	listMore = {
		en = "There are mightier runes, but you have not earned my {respect} for them yet.",
		pt = "Existem runas mais poderosas, mas voce ainda nao ganhou o meu {respeito} para elas."
	},
	price = {
		en = "The price of a rune: LINES The gem depends on the element.",
		pt = "O preco de uma runa: LINES A gema depende do elemento."
	},
	priceLine = {
		en = "TIER: GOLD gold, GEMS gems.",
		pt = "TIER: GOLD de ouro, GEMS gemas."
	},
	runeIntro = {
		en = "The {RUNE} rune, TIER work. DESCRIPTION",
		pt = "A runa {RUNE}, trabalho TIER. DESCRIPTION"
	},
	needRespect = {
		en = "But I do not hand such power to someone who has not earned my {respect}. Ask me for a {mission}!",
		pt = "Mas nao entrego tal poder a quem nao ganhou o meu {respeito}. Peca-me uma {missao}!"
	},
	offer = {
		en = "I need 1 blank rune, GEMS ITEMs and GOLD gold coins. Shall I start? {yes} or {no}.",
		pt = "Preciso de 1 blank rune, GEMS ITEMs e GOLD moedas de ouro. Devo comecar? {sim} ou {nao}."
	},
	errBlank = {
		en = "You need a blank rune.",
		pt = "Voce precisa de uma blank rune."
	},
	errNoRune = {
		en = "There is no rune with this name.",
		pt = "Nao existe runa com esse nome."
	},
	errRoom = {
		en = "You have no room (or capacity) for the rune.",
		pt = "Voce nao tem espaco (ou capacidade) para a runa."
	},
	errNeedGold = {
		en = "You need AMOUNT gold coins.",
		pt = "Voce precisa de AMOUNT moedas de ouro."
	},
	errNeedItem = {
		en = "You need AMOUNT ITEM.",
		pt = "Voce precisa de AMOUNT ITEM."
	},
	gems = {
		en = "I sell the big gems the geomancers wear in the ammo slot: GEMS. Each one costs PRICE gold coins. Say {trade} to see them, or say the color to buy one.",
		pt = "Eu vendo as gemas grandes que os geomantes usam no slot da flecha: GEMS. Cada uma custa PRICE moedas de ouro. Diga {trade} para ve-las, ou diga a cor para comprar uma."
	},
	gemOffer = {
		en = "A GEM for PRICE gold coins. It turns half of the damage of a geomancer into ELEMENT. Shall I sell it? {yes} or {no}.",
		pt = "Uma GEM por PRICE moedas de ouro. Ela transforma metade do dano de um geomante em ELEMENT. Devo vende-la? {sim} ou {nao}."
	},
	gemSold = {
		en = "Here it is, a GEM. Put it in the ammo slot and feel the stone answer!",
		pt = "Aqui esta, uma GEM. Ponha-a no slot da flecha e sinta a pedra responder!"
	},
	errRoomGem = {
		en = "You have no room (or capacity) for the gem.",
		pt = "Voce nao tem espaco (ou capacidade) para a gema."
	},
	errNoGem = {
		en = "There is no gem with this name.",
		pt = "Nao existe gema com esse nome."
	},
	errNoMissions = {
		en = "You have no missions left.",
		pt = "Voce nao tem mais missoes."
	}
}

-- the missions of lib/399-runecarving.lua, by position (the english text is in the lib). Item names are not translated
local MISSIONS_PT = {
	"Minhas botas estao gastas de andar na pedra fria. Traga-me {30 minotaur leathers} e as consertarei.",
	"Uma boa ferramenta de esculpir precisa de um cabo escamado. Traga-me {30 lizard scales} dos pantanos.",
	"O inverno esta chegando e a forja esta fria. Traga-me {40 wolf paws}, farei amuletos com elas.",
	"Uma runa deve ser atada com seda que nunca rompe. Traga-me {25 giant spider silks}.",
	"Preciso de olhos que vejam o que a pedra esconde. Traga-me {20 beholder eyes}.",
	"O fogo de dragao tempera os melhores cinzeis. Traga-me {10 red dragon scales}.",
	"Meu estandarte queimou no ultimo incendio. Traga-me {15 red pieces of cloth}.",
	"Agora o trabalho de verdade. Os poderes antigos se escondem no osso de demonio. Traga-me {10 demon horns}.",
	"Runas lendarias bebem essencia. Traga-me {30 demonic essences}.",
	"So as feras mais fortes deixam tais trofeus. Traga-me {5 perfect behemoth fangs}.",
	"A maior prova de todas: mate o senhor das chamas e traga-me {3 Morgaroth's hearts}.",
	"Uma ultima coisa, e entao a propria montanha conhecera o seu nome: {10 soul orbs}."
}

-- what each enchantment does, in portuguese (the english ones are in the lib)
local DESCRIPTIONS_PT = {
	["Venomous"] = "Seus golpes envenenam o inimigo com um pouco de dano de terra (armas).",
	["Blight"] = "Seus ataques perfuram a resistencia a terra (elmo, armadura, calcas, botas).",
	["Stoneskin"] = "Endurece seu equipamento com +2 de armadura (elmo, armadura, calcas, botas, escudo).",
	["Flaming"] = "Seus golpes queimam com um pouco de dano de fogo (armas).",
	["Inferno"] = "Seus ataques perfuram a resistencia a fogo (elmo, armadura, calcas, botas).",
	["Fireball"] = "+4 de ataque (espadas, clavas, machados).",
	["Shocking"] = "Seus golpes chocam com um pouco de dano de energia (armas).",
	["Storm"] = "Seus ataques perfuram a resistencia a energia (elmo, armadura, calcas, botas).",
	["Frost"] = "Seus golpes gelam com um pouco de dano de gelo (armas).",
	["Glacial"] = "Seus ataques perfuram a resistencia a gelo (elmo, armadura, calcas, botas).",
	["Clearing"] = "Pes leves: +20 de velocidade (botas).",
	["Holy"] = "Seus golpes carregam dano sagrado (armas).",
	["Purity"] = "Uma pequena chance de esquiva (elmo, armadura, calcas, botas, escudo).",
	["Vitality"] = "+40 de vida maxima (elmo, armadura, calcas, botas).",
	["Piercing"] = "Seus tiros perfuram a resistencia fisica (armas de distancia e varinhas).",
	["Toxic"] = "Veneno mais forte nos golpes e alguma penetracao de terra (armas).",
	["Earthen"] = "+2 de armadura bonus e +30 de vida maxima (elmo, armadura, calcas, botas, escudo).",
	["Overgrowth"] = "+25 de vida maxima e +1 de defesa bonus (elmo, armadura, calcas, botas).",
	["Scorching"] = "Fogo mais forte nos golpes e alguma penetracao de fogo (armas).",
	["Soulburn"] = "Rouba mana e da +30 de mana maxima (colar, anel).",
	["Overload"] = "Energia mais forte nos golpes e alguma penetracao de energia (armas).",
	["Thunder"] = "Golpes de energia com chance de critico (varinhas e armas de distancia).",
	["Warding"] = "+3 de defesa e bloqueia mais um golpe (escudo, armadura).",
	["Charm"] = "Um bonus na experiencia que voce ganha (colar, anel).",
	["Necrotic"] = "Rouba vida do inimigo (armas).",
	["Disintegrating"] = "Seus ataques perfuram a resistencia fisica (espadas, clavas, machados).",
	["Chameleon"] = "Mais chance de esquiva (elmo, armadura, calcas).",
	["Heavy Piercing"] = "Penetracao fisica mais forte e +3 de ataque (armas de distancia e varinhas).",
	["Explosive"] = "Mais chance de golpes criticos (espadas, clavas, machados, distancia).",
	["Meteor"] = "+7 de ataque e +5 de dano critico (espadas, clavas, machados).",
	["Combustion"] = "Fogo forte nos golpes e um pouco de chance de critico (armas).",
	["Lightning"] = "Energia forte nos golpes e +1 de skill de distancia (armas de distancia e varinhas).",
	["Prison"] = "Bloqueia mais 2 golpes (escudo, armadura, calcas).",
	["Rejuvenating"] = "+80 de vida maxima e mais cura critica (elmo, armadura, calcas, botas).",
	["Paralyzing"] = "Mais chance de critico e um pouco de esquiva (espadas, clavas, machados, distancia).",
	["Drunken"] = "+2 de skill de clava e machado (clavas, machados).",
	["Deadly"] = "Dano de morte nos golpes e +10 de dano critico (armas).",
	["Shadow"] = "Maior esquiva e +20 de velocidade (elmo, armadura, calcas, botas).",
	["Arcane"] = "+1 de nivel magico (varinhas, colar, anel)."
}

-- the text of the language of cid with |NAME| replaced and the markers (RUNE, TIER...) filled with the values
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

-- the failure messages of the lib (english) in the language of the player
local function translateError(cid, message)
	if(not isPt(cid)) then
		return message
	end

	if(message == "You need a blank rune.") then
		return text(cid, TEXTS.errBlank)
	elseif(message == "There is no rune with this name.") then
		return text(cid, TEXTS.errNoRune)
	elseif(message == "You have no room (or capacity) for the rune.") then
		return text(cid, TEXTS.errRoom)
	elseif(message == "You have no room (or capacity) for the gem.") then
		return text(cid, TEXTS.errRoomGem)
	elseif(message == "There is no gem with this name.") then
		return text(cid, TEXTS.errNoGem)
	elseif(message == "You have no missions left.") then
		return text(cid, TEXTS.errNoMissions)
	end

	local amount = message:match("^You need (%d+) gold coins%.$")
	if(amount) then
		return text(cid, TEXTS.errNeedGold, {AMOUNT = amount})
	end

	local count, item = message:match("^You need (%d+) (.+)%.$")
	if(count) then
		return text(cid, TEXTS.errNeedItem, {AMOUNT = count, ITEM = item})
	end

	return message
end

local function respectText(cid)
	local respect = RuneCarving.getRespect(cid)
	local rank = RuneCarving.getRank(cid)
	local value = text(cid, TEXTS.respectText, {RANK = RuneCarving.ranks[rank].name, RESPECT = respect, TIER = RuneCarving.tiers[rank].name})
	local nextRank = RuneCarving.ranks[rank + 1]
	if(nextRank) then
		return value .. text(cid, TEXTS.respectNext, {MISSING = nextRank.respect - respect, TIER = RuneCarving.tiers[rank + 1].name})
	end

	return value .. text(cid, TEXTS.respectMax)
end

local function missionText(cid)
	local index = RuneCarving.currentMission(cid)
	if(not index) then
		return text(cid, TEXTS.noMissions)
	end

	local mission = RuneCarving.missions[index]
	local description = mission.text
	if(isPt(cid) and MISSIONS_PT[index]) then
		description = MISSIONS_PT[index]
	end

	return description .. text(cid, TEXTS.missionTail, {RESPECT = mission.respect})
end

local function runesOfTier(tierIndex)
	local names = {}
	for name, data in pairs(RuneCarving.recipes) do
		if(data[2] == tierIndex) then
			table.insert(names, name)
		end
	end

	table.sort(names)
	for index, name in ipairs(names) do
		names[index] = "{" .. name .. "},"
	end

	return names
end

local function runeDescription(cid, name)
	if(isPt(cid) and DESCRIPTIONS_PT[name]) then
		return DESCRIPTIONS_PT[name]
	end

	return RuneCarving.description(name)
end

-- one topic of the explanation of the runes (step 3 of the tutorial quest, see data/lib/201-tutorial.lua). Each topic ends with the
-- word that opens the next one, and the quest moves on after the player heard all of them.
local function hearNode(cid, node, texts)
	say(cid, texts)
	local step = getPlayerTutorialQuestStep(cid)
	local nodes = STEP_NODES[step]
	if(not nodes) then
		return
	end

	doPlayerTutorialHear(cid, step, node)
	local done = (step == 3) and TEXTS.questDone or TEXTS.questDone10
	if(hasPlayerTutorialHeardAll(cid, step, nodes) and doPlayerAdvanceTutorialQuest(cid, step, done)) then
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_FIREWORK_YELLOW)
		say(cid, (step == 3) and TEXTS.basicsEnd or TEXTS.basicsEnd10)
	end
end

local function creatureSayCallback(cid, type, msg)
	if(not npcHandler:isFocused(cid)) then
		return false
	end

	msg = msg:lower():trim()
	msg = ALIASES[msg] or msg

	-- answering an offer
	local talk = talks[cid]
	if(talk) then
		if(msg == "yes") then
			talks[cid] = nil
			if(talk.gem) then
				local ok, result = RuneCarving.buyGem(cid, talk.gem)
				if(ok) then
					say(cid, TEXTS.gemSold, {GEM = result.name})
				else
					npcHandler:say(translateError(cid, result) .. text(cid, TEXTS.comeBack), cid)
				end

				return true
			end

			local ok, reason = RuneCarving.carve(cid, talk.name)
			if(ok) then
				say(cid, TEXTS.carved, {RUNE = talk.name})
			else
				npcHandler:say(translateError(cid, reason) .. text(cid, TEXTS.comeBack), cid)
			end

			return true
		elseif(msg == "no") then
			talks[cid] = nil
			say(cid, TEXTS.declined)
			return true
		end
	end

	if(msg == "next" or msg == "step") then
		-- next step of the tutorial quest
		local hint = getPlayerTutorialHint(cid, "Durnok Runebrand")
		npcHandler:say(hint or text(cid, TEXTS.noTutorial), cid)
	elseif(msg == "name" or msg == "durnok") then
		say(cid, TEXTS.name)
	elseif(msg == "runes" or msg == "rune" or msg == "basics" or msg == "tutorial") then
		hearNode(cid, "rune", getPlayerTutorialQuestStep(cid) == 10 and TEXTS.rune10 or TEXTS.runeNode)
	elseif(msg == "rarity" and getPlayerTutorialQuestStep(cid) == 10) then
		hearNode(cid, "rarity", TEXTS.rarityNode)
	elseif(msg == "enchantment" or msg == "enchantments" or msg == "slot" or msg == "slots" or msg == "rarity") then
		hearNode(cid, "enchantment", getPlayerTutorialQuestStep(cid) == 10 and TEXTS.enchant10 or TEXTS.enchantNode)
	elseif(msg == "unique") then
		hearNode(cid, "unique", TEXTS.uniqueNode)
	elseif(msg == "job" or msg == "occupation" or msg == "profession" or msg == "runesmith") then
		say(cid, TEXTS.job)
	elseif(msg == "blank rune" or msg == "blank" or msg == "carve") then
		hearNode(cid, "blank", TEXTS.blankNode)
	elseif((msg == "respect" or msg == "rank" or msg == "status") and getPlayerTutorialQuestStep(cid) == 3 and not hasPlayerTutorialHeard(cid, 3, "respect")) then
		hearNode(cid, "respect", TEXTS.respectNode)
	elseif(msg == "respect" or msg == "rank" or msg == "status") then
		npcHandler:say(respectText(cid), cid)
	elseif(msg == "mission" or msg == "missions" or msg == "task") then
		npcHandler:say(missionText(cid), cid)
	elseif(msg == "deliver" or msg == "done" or msg == "finish" or msg == "complete") then
		local ok, gained, newRank = RuneCarving.deliver(cid)
		if(ok) then
			doSendMagicEffect(getThingPosition(cid), CONST_ME_FIREWORK_YELLOW)
			local value = text(cid, TEXTS.deliverOk, {GAINED = gained})
			if(newRank) then
				value = value .. text(cid, TEXTS.deliverRank, {RANK = newRank})
			else
				value = value .. " " .. missionText(cid)
			end

			npcHandler:say(value, cid)
		else
			npcHandler:say(translateError(cid, gained) .. " " .. (RuneCarving.currentMission(cid) and missionText(cid) or ""), cid)
		end
	elseif(msg == "gem" or msg == "gems" or msg == "geomancer" or msg == "geomancers") then
		local names = {}
		for _, color in ipairs(RuneCarving.gemOrder) do
			table.insert(names, "{" .. color .. " gem}")
		end

		say(cid, TEXTS.gems, {GEMS = table.concat(names, ", "), PRICE = RuneCarving.gems.violet.price})
	elseif(RuneCarving.gem(msg)) then
		local gem = RuneCarving.gem(msg)
		talks[cid] = {gem = gem.color}
		say(cid, TEXTS.gemOffer, {GEM = gem.name, PRICE = gem.price, ELEMENT = gem.element})
	elseif(msg == "list" or msg == "rune list") then
		local rank = RuneCarving.getRank(cid)
		for index = 1, rank do
			sayList(cid, text(cid, TEXTS.listTier, {TIER = RuneCarving.tiers[index].name}), runesOfTier(index))
		end

		if(rank < #RuneCarving.tiers) then
			say(cid, TEXTS.listMore)
		end
	elseif(msg == "price" or msg == "prices" or msg == "cost") then
		local lines = {}
		for _, tier in ipairs(RuneCarving.tiers) do
			table.insert(lines, text(cid, TEXTS.priceLine, {TIER = tier.name, GOLD = tier.gold, GEMS = tier.gems}))
		end

		say(cid, TEXTS.price, {LINES = table.concat(lines, " ")})
	else
		-- the name of a rune
		local recipe = RuneCarving.recipe(msg)
		if(not recipe) then
			return false
		end

		-- every rune is explained on its own before the offer
		say(cid, TEXTS.runeIntro, {RUNE = recipe.name, TIER = recipe.tier, DESCRIPTION = runeDescription(cid, recipe.name)})

		local tierIndex = RuneCarving.recipes[recipe.name][2]
		if(tierIndex > RuneCarving.getRank(cid)) then
			say(cid, TEXTS.needRespect)
			return true
		end

		talks[cid] = {name = recipe.name}
		say(cid, TEXTS.offer, {GEMS = recipe.gems, ITEM = getItemNameById(recipe.material), GOLD = recipe.gold})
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
	doNpcTutorialHintLater(npcHandler, cid, "Durnok Runebrand") -- tells the next step of the tutorial, if the player is in it
	return true
end

npcHandler:setCallback(CALLBACK_GREET, onGreet)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:setCallback(CALLBACK_FAREWELL, onFarewell)
npcHandler:addModule(FocusModule:new())
