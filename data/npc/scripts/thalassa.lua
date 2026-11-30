-- Thalassa, a mermaid (item look 5811): tells the story of the quara and explains how a player unlocks the secret Quara race
-- (the hidden achievement "quara_depths": slay 250 Quara Predators; data/XML/achievements.xml, data/lib/200-races.lua).
-- Speaks the language chosen by the player (data/lib/202-language.lua). Texts have no accents on purpose (encoding of the files).
-- The lore only hints (see the notes of the project): it never says who locked the creatures away.
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

local ACHIEVEMENT = "quara_depths"
local GOAL = 250

-- portuguese keyword -> english keyword
local ALIASES = {
	["historia"] = "story", ["lenda"] = "story", ["lore"] = "story", ["quaras"] = "quara", ["profissao"] = "job", ["nome"] = "name",
	["desbloquear"] = "unlock", ["liberar"] = "unlock", ["requisitos"] = "unlock", ["raca"] = "unlock", ["segredo"] = "unlock",
	["predador"] = "predator", ["predadores"] = "predator", ["sereia"] = "mermaid", ["mar"] = "sea", ["profundezas"] = "depths"
}

local TEXTS = {
	greet = {
		en = "The tide brought you, |NAME|. I am Thalassa, last singer of the shallows. Ask me about the {quara}, their {story} or how to {unlock} their blood.",
		pt = "A mare trouxe voce, |NAME|. Eu sou Thalassa, a ultima cantora dos baixios. Pergunte sobre os {quaras}, sua {historia} ou como {liberar} o sangue deles."
	},
	farewell = {
		en = "May the tide return you, |NAME|.",
		pt = "Que a mare te devolva, |NAME|."
	},
	walkaway = {
		en = "The sea is patient. Come back when you wish to listen.",
		pt = "O mar e paciente. Volte quando quiser ouvir."
	},
	name = {
		en = "Thalassa. Once I had a longer name, a sung one, but there is nobody left who could answer it.",
		pt = "Thalassa. Ja tive um nome mais longo, um nome cantado, mas nao resta ninguem que pudesse responde-lo."
	},
	job = {
		en = "I remember. It is a poor trade, but someone must keep the songs of the shallows now that the {sea} no longer sings them.",
		pt = "Eu lembro. E um oficio pobre, mas alguem precisa guardar as cancoes dos baixios agora que o {mar} nao as canta mais."
	},
	quara = {
		en = "The quara are the people of the lightless trenches. Cold, patient, they turn the drowning tide into a weapon and a shield. Ask for their {story}, or how to {unlock} their blood.",
		pt = "Os quaras sao o povo das fossas sem luz. Frios e pacientes, transformam a mare que afoga em arma e em escudo. Pergunte pela {historia} deles, ou como {liberar} o sangue deles."
	},
	story1 = {
		en = "The quara were not always of the trenches. Long ago they were a people of the shallows, singers of the tide, and they shared the coast with my kind.",
		pt = "Os quaras nem sempre foram das fossas. Ha muito tempo eram um povo dos baixios, cantores da mare, e dividiam a costa com a minha gente."
	},
	story2 = {
		en = "When the Nameless Night fell, the sea was not spared. Those who sank deepest forgot the light and learned to hunt. The hunters among them, the {predator}, are the ones who remember the old songs and hate to be reminded.",
		pt = "Quando a Noite sem Nome caiu, o mar nao foi poupado. Os que afundaram mais fundo esqueceram a luz e aprenderam a cacar. Os cacadores entre eles, os {predador}, sao os que lembram as velhas cancoes e odeiam ser lembrados."
	},
	story3 = {
		en = "The sea keeps count. Whoever lays low enough of the predators is no longer a stranger to the {depths}: the trench calls it respect, a debt, or a kinship. I have never been sure which.",
		pt = "O mar faz a conta. Quem abate predadores o bastante deixa de ser um estranho para as {profundezas}: a fossa chama isso de respeito, de divida, ou de parentesco. Eu nunca soube qual."
	},
	predator = {
		en = "The Quara Predators are the hunters of the deep, tall and clawed. Not the scouts, not the renegades, not the lesser quara: only the predators count for the {unlock}.",
		pt = "Os Quara Predators sao os cacadores das profundezas, altos e de garras. Nao os batedores, nem os renegados, nem os quaras menores: so os predadores contam para {liberar}."
	},
	depths = {
		en = "To be of the depths is to carry the trench in your blood: the drowning tide bows to you and the deep itself seems to carry your blows. Ask me how to {unlock} it.",
		pt = "Ser das profundezas e carregar a fossa no sangue: a mare que afoga se curva a voce e o proprio abismo parece levar seus golpes. Pergunte como {liberar}."
	},
	sea = {
		en = "The sea still speaks, but now only to those who go down to listen. The {quara} answer it.",
		pt = "O mar ainda fala, mas agora so com quem desce para ouvir. Os {quaras} respondem a ele."
	},
	mermaid = {
		en = "My people sang the ships home. There are few of us left, and fewer who sing.",
		pt = "Meu povo cantava os navios de volta para casa. Restam poucos de nos, e menos ainda que cantem."
	},
	unlock1 = {
		en = "To be able to choose the Quara blood you must slay 250 Quara Predators, with any character of your account. The sea counts them for the whole account.",
		pt = "Para poder escolher o sangue Quara voce precisa abater 250 Quara Predators, com qualquer personagem da sua conta. O mar conta por voce para a conta inteira."
	},
	unlock2 = {
		en = "When the last one falls, you hear the call and the achievement Child of the Depths is yours. Then speak to the Guardian of Origins or to Magister Cassian Vael and choose the Quara race. Changing it later has a cooldown.",
		pt = "Quando o ultimo cair, voce ouve o chamado e a conquista Child of the Depths e sua. Depois fale com o Guardian of Origins ou com o Magister Cassian Vael e escolha a raca Quara. Trocar depois tem um tempo de espera."
	},
	unlockDone = {
		en = "You already carry the call of the depths. Speak to the Guardian of Origins or to Magister Cassian Vael to choose the Quara race.",
		pt = "Voce ja carrega o chamado das profundezas. Fale com o Guardian of Origins ou com o Magister Cassian Vael para escolher a raca Quara."
	},
	unlockProgress = {
		en = "Quara Predators slain on your account: KILLS of 250.",
		pt = "Quara Predators abatidos na sua conta: KILLS de 250."
	},
	unknown = {
		en = "I know only the song of the {quara}. Ask me about their {story} or how to {unlock} their blood.",
		pt = "Eu so conheco a cancao dos {quaras}. Pergunte pela {historia} deles ou como {liberar} o sangue deles."
	}
}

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

local function creatureSayCallback(cid, type, msg)
	if(not npcHandler:isFocused(cid)) then
		return false
	end

	msg = msg:lower():trim()
	msg = ALIASES[msg] or msg

	if(msg == "name") then
		say(cid, TEXTS.name)
	elseif(msg == "job") then
		say(cid, TEXTS.job)
	elseif(msg == "quara" or msg == "quaras") then
		say(cid, TEXTS.quara)
	elseif(msg == "story") then
		say(cid, TEXTS.story1)
		say(cid, TEXTS.story2)
		say(cid, TEXTS.story3)
	elseif(msg == "predator") then
		say(cid, TEXTS.predator)
	elseif(msg == "depths") then
		say(cid, TEXTS.depths)
	elseif(msg == "sea") then
		say(cid, TEXTS.sea)
	elseif(msg == "mermaid") then
		say(cid, TEXTS.mermaid)
	elseif(msg == "unlock" or msg == "250") then
		if(hasPlayerAchievement(cid, ACHIEVEMENT)) then
			say(cid, TEXTS.unlockDone)
		else
			say(cid, TEXTS.unlock1)
			say(cid, TEXTS.unlock2)
			say(cid, TEXTS.unlockProgress, {KILLS = math.min(GOAL, getPlayerAchievementProgress(cid, ACHIEVEMENT) or 0)})
		end
	else
		say(cid, TEXTS.unknown)
	end

	return true
end

-- greeting, farewell and walk away messages depend on the language of who is talking
local function onGreet(cid)
	npcHandler:setMessage(MESSAGE_GREET, text(cid, TEXTS.greet))
	npcHandler:setMessage(MESSAGE_FAREWELL, text(cid, TEXTS.farewell))
	npcHandler:setMessage(MESSAGE_WALKAWAY, text(cid, TEXTS.walkaway))
	return true
end

npcHandler:setCallback(CALLBACK_GREET, onGreet)
npcHandler:setCallback(CALLBACK_MESSAGE_DEFAULT, creatureSayCallback)
npcHandler:addModule(FocusModule:new())
