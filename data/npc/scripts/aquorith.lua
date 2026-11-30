-- Aquorith the Tidebinder, a massive water elemental (look type 11): explains the secret Hydromancer vocation (ids 25/26), how to unlock it
-- (the hidden achievement "sea_serpent_pact": slay 250 Sea Serpents; data/XML/achievements.xml, vocations.xml secret="sea_serpent_pact") and is
-- the MASTER OF THE GLYPHS of the hydromancers (same system as Vorgath Wyrmbinder; data/lib/403-glyphs.lua, doc/sistemas/42-glifos.md): the first
-- glyph of a spell costs bestiary points, swapping to the other glyph costs only gold (prices, levels and the rest are in config.lua).
-- Speaks the language chosen by the player (data/lib/202-language.lua). The names and descriptions of the glyphs are in english.
-- Texts have no accents on purpose (encoding of the files).
-- The lore only hints (see the notes of the project): it never says who locked the creatures away.
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local ACHIEVEMENT = "sea_serpent_pact"
local GOAL = 250

-- base vocation whose spells this master rewrites (25 = hydromancer); the staff talks to all of them
local MASTER_VOCATION = 25
local MASTER = {vocation = MASTER_VOCATION}

-- what each player is talking about: {spell = spell entry, letter = "A" | "B" | nil (when there is an offer to confirm)}
local talks = {}

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- portuguese keyword -> english keyword
local ALIASES = {
	["hidromante"] = "hydromancer", ["hydromante"] = "hydromancer", ["hidromancer"] = "hydromancer", ["classe"] = "hydromancer", ["vocacao"] = "hydromancer", ["vocation"] = "hydromancer",
	["mare"] = "tide", ["agua"] = "tide", ["water"] = "tide",
	["magias"] = "spells", ["glifo"] = "glyph", ["glifos"] = "glyphs", ["basico"] = "basics", ["pontos"] = "points", ["ponto"] = "points", ["lista"] = "list", ["preco"] = "price", ["precos"] = "price", ["troca"] = "swap", ["trocar"] = "swap", ["sim"] = "yes", ["nao"] = "no", ["spell"] = "spells", ["magia"] = "spells",
	["afogamento"] = "drown", ["drowning"] = "drown", ["afogar"] = "drown",
	["controle"] = "control", ["controlar"] = "control", ["empurrar"] = "control", ["puxar"] = "control", ["exhaust"] = "control",
	["cura"] = "heal", ["curar"] = "heal", ["healing"] = "heal", ["suporte"] = "heal", ["support"] = "heal",
	["serpente"] = "serpent", ["serpentes"] = "serpent", ["serpents"] = "serpent", ["sea serpent"] = "serpent", ["sea serpents"] = "serpent",
	["desbloquear"] = "unlock", ["liberar"] = "unlock", ["requisitos"] = "unlock", ["segredo"] = "unlock", ["250"] = "unlock",
	["historia"] = "story", ["lenda"] = "story", ["lore"] = "story", ["profissao"] = "job", ["nome"] = "name",
	["tidecaller"] = "promotion", ["promocao"] = "promotion", ["promotion"] = "promotion"
}

local TEXTS = {
	greet = {
		en = "The water remembers you, |NAME|. I am Aquorith the Tidebinder. Ask me about the {hydromancer}, the {tide}, their {spells}, their {glyph}s or how to {unlock} the path.",
		pt = "A agua se lembra de voce, |NAME|. Eu sou Aquorith, o Amarrador de Mares. Pergunte sobre o {hidromante}, a {mare}, as {magias} dele, os {glifos} ou como {liberar} o caminho."
	},
	farewell = {
		en = "May the tide carry you, |NAME|.",
		pt = "Que a mare te carregue, |NAME|."
	},
	walkaway = {
		en = "Water is patient. Come back when you wish to listen.",
		pt = "A agua e paciente. Volte quando quiser ouvir."
	},
	name = {
		en = "Aquorith. The tide gave me the rest, a {tide} has no need of a long name.",
		pt = "Aquorith. A mare me deu o resto, uma {mare} nao precisa de um nome longo."
	},
	job = {
		en = "I am what remains of a wave that refused to break. I teach those who listen how to lead the {tide}, and I keep its {story}.",
		pt = "Sou o que sobrou de uma onda que se recusou a quebrar. Ensino quem escuta a conduzir a {mare}, e guardo a {historia} dela."
	},
	hydromancer = {
		en = "The Hydromancer does not fight the enemy: it moves the battlefield. It is a {control} caster of the water, the only one that wounds by {drown}ing, and it also soothes allies with a light {heal}. Ask also about the {spells} and the {promotion}.",
		pt = "O Hidromante nao enfrenta o inimigo: ele move o campo de batalha. E um conjurador de {controle} da agua, o unico que fere por {afogamento}, e tambem alivia aliados com uma {cura} leve. Pergunte tambem pelas {magias} e pela {promocao}."
	},
	tide = {
		en = "The tide gives and takes. A hydromancer learns its rhythm: it pushes, it pulls, it carries. Nothing stands where the water does not allow it. Ask about {control}, {drown} or the {heal}.",
		pt = "A mare da e toma. O hidromante aprende o ritmo dela: ela empurra, puxa, carrega. Nada fica de pe onde a agua nao permite. Pergunte sobre {controle}, {afogamento} ou a {cura}."
	},
	control = {
		en = "Control is the heart of the path: the tide shoves enemies away from the weak, drags them into the strong, drifts them where the party needs them, and chokes whole groups of spells with {exhaust}: an enemy that cannot cast is an enemy that cannot hurt.",
		pt = "Controle e o coracao do caminho: a mare afasta inimigos dos fracos, arrasta eles para os fortes, os leva para onde o grupo precisa, e sufoca grupos inteiros de magias com {exhaust}: um inimigo que nao conjura e um inimigo que nao fere."
	},
	drown = {
		en = "Drowning is a wound that grows: each cast adds a stack to the target, and each stack makes the water inside it heavier. Only the hydromancer wounds by {drown}ing, it is a damage nothing else in this world carries.",
		pt = "O afogamento e uma ferida que cresce: cada magia soma uma carga no alvo, e cada carga deixa a agua dentro dele mais pesada. So o hidromante fere por afogamento, e um dano que nada mais neste mundo carrega."
	},
	heal = {
		en = "The hydromancer is a support, not a healer: its water closes small wounds of allies, a light mending. Its strength is in making sure nobody needs a big one.",
		pt = "O hidromante e um suporte, nao um curandeiro: sua agua fecha pequenas feridas de aliados, uma cura leve. A forca dele esta em garantir que ninguem precise de uma grande."
	},
	spells = {
		en = "Tidal Lash and Undertow Wave bring the {drown}ing. Tidal Shove, Crashing Surge and Maelstrom push, and Drag Down pulls. Ebb and Flow swaps places. Silencing Brine and Waterlogged are the {exhaust}. Soothing Tide and Healing Rain mend lightly, and Riptide Burst and Abyssal Torrent spend the drowning. Bosses are too heavy to be moved or silenced. Each spell has two {glyph}s.",
		pt = "Tidal Lash e Undertow Wave trazem o {afogamento}. Tidal Shove, Crashing Surge e Maelstrom empurram, e Drag Down puxa. Ebb and Flow troca de lugar. Silencing Brine e Waterlogged sao o {exhaust}. Soothing Tide e Healing Rain curam de leve, e Riptide Burst e Abyssal Torrent gastam o afogamento. Chefes sao pesados demais para serem movidos ou silenciados. Cada magia tem dois {glifos}."
	},
	promotion = {
		en = "With premium the Hydromancer becomes a Tidecaller: the same water, but deeper. It uses every spell of the Hydromancer.",
		pt = "Com premium o Hidromante vira um Tidecaller: a mesma agua, mas mais funda. Ele usa todas as magias do Hidromante."
	},
	story1 = {
		en = "Long ago the sea answered to no one, and the {serpent} that rode it were not hunters but its voice. Whoever learned the voice could ask the water for favors.",
		pt = "Ha muito tempo o mar nao respondia a ninguem, e as {serpentes} que o cavalgavam nao eram cacadoras, mas a voz dele. Quem aprendia a voz podia pedir favores a agua."
	},
	story2 = {
		en = "Those who walk the shores forgot it. The serpents are slain and the water is silent. But whoever lays enough of them low is heard again, I have never been sure whether as a friend or as a debtor.",
		pt = "Os que andam nas margens esqueceram. As serpentes sao abatidas e a agua se cala. Mas quem abate o bastante delas volta a ser ouvido, eu nunca soube se como amigo ou como devedor."
	},
	serpent = {
		en = "The Sea Serpents are the old riders of the tide, long and cold. Only them count for the {unlock}: not the young ones, not the lesser sea creatures.",
		pt = "As Sea Serpents sao as antigas cavaleiras da mare, longas e frias. So elas contam para {liberar}: nao as jovens, nem as criaturas menores do mar."
	},
	unlock1 = {
		en = "To be able to choose the Hydromancer path you must slay 250 Sea Serpents, with any character of your account. The water counts them for the whole account.",
		pt = "Para poder escolher o caminho do Hidromante voce precisa abater 250 Sea Serpents, com qualquer personagem da sua conta. A agua conta por voce para a conta inteira."
	},
	unlock2 = {
		en = "When the last one falls, the tide calls you and the achievement Voice of the Tides is yours. Then create a new character: the Hydromancer will be offered to you in the Account Manager.",
		pt = "Quando a ultima cair, a mare te chama e a conquista Voice of the Tides e sua. Depois crie um novo personagem: o Hidromante sera oferecido a voce no Account Manager."
	},
	unlockDone = {
		en = "The tide already knows your voice. Create a new character and choose the Hydromancer in the Account Manager.",
		pt = "A mare ja conhece a sua voz. Crie um novo personagem e escolha o Hidromante no Account Manager."
	},
	unlockProgress = {
		en = "Sea Serpents slain on your account: KILLS of 250.",
		pt = "Sea Serpents abatidas na sua conta: KILLS de 250."
	},
	unknown = {
		en = "I only know the language of the water. Ask me about the {hydromancer}, the {tide}, their {spells} or how to {unlock} the path.",
		pt = "Eu so conheco a lingua da agua. Pergunte sobre o {hidromante}, a {mare}, as {magias} dele ou como {liberar} o caminho."
	},
	yesWord = {en = "yes", pt = "sim"},
	noWord = {en = "no", pt = "nao"},
	basics1 = {
		en = "The tide keeps the old syllables of every spell. A {glyph} rewrites one of them, and the spell changes for good.",
		pt = "A mare guarda as silabas antigas de cada magia. Um {glifo} reescreve uma delas, e a magia muda para sempre."
	},
	basics2 = {
		en = "Each spell has two glyphs, A and B, and you may keep only one. The first one costs bestiary points: what you learned hunting is the ink. Say {points} to see yours, {list} for the spells.",
		pt = "Cada magia tem dois glifos, A e B, e voce so pode ficar com um. O primeiro custa pontos de bestiario: o que voce aprendeu cacando e a tinta. Diga {pontos} para ver os seus, {lista} para as magias."
	},
	basics3 = {
		en = "Swapping to the other glyph needs no points, only gold, and a lot of it: water forgets nothing it has carried. Say the name of a spell, like {Tidal Lash}, and I will tell you what its glyphs do.",
		pt = "Trocar para o outro glifo nao exige pontos, so ouro, e muito: a agua nao esquece o que carregou. Diga o nome de uma magia, como {Tidal Lash}, e eu direi o que seus glifos fazem."
	},
	notHydromancer = {
		en = "I only know the syllables of the hydromancers. Other masters will teach yours in time.",
		pt = "Eu so conheco as silabas dos hidromantes. Outros mestres ensinarao as suas com o tempo."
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
	pickFirst = {
		en = "Tell me the spell first, for example {Tidal Lash}.",
		pt = "Diga primeiro a magia, por exemplo {Tidal Lash}."
	},
	done = {
		en = "Done. The syllable is written: RESULT",
		pt = "Pronto. A silaba esta escrita: RESULT"
	},
	failed = {
		en = "I cannot do it: REASON",
		pt = "Nao posso fazer isso: REASON"
	},
	unknownSpell = {
		en = "I do not know that spell. Say {list} to hear the ones I can rewrite.",
		pt = "Eu nao conheco essa magia. Diga {lista} para ouvir as que posso reescrever."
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

	-- the lore and the way to unlock the vocation are for everyone
	if(msg == "name") then
		say(cid, TEXTS.name)
		return true
	elseif(msg == "job") then
		say(cid, TEXTS.job)
		return true
	elseif(msg == "hydromancer") then
		say(cid, TEXTS.hydromancer)
		return true
	elseif(msg == "tide") then
		say(cid, TEXTS.tide)
		return true
	elseif(msg == "control" or msg == "exhaust") then
		say(cid, TEXTS.control)
		return true
	elseif(msg == "drown") then
		say(cid, TEXTS.drown)
		return true
	elseif(msg == "heal") then
		say(cid, TEXTS.heal)
		return true
	elseif(msg == "spells") then
		say(cid, TEXTS.spells)
		return true
	elseif(msg == "promotion") then
		say(cid, TEXTS.promotion)
		return true
	elseif(msg == "story") then
		say(cid, TEXTS.story1)
		say(cid, TEXTS.story2)
		return true
	elseif(msg == "serpent") then
		say(cid, TEXTS.serpent)
		return true
	elseif(msg == "unlock") then
		if(hasPlayerAchievement(cid, ACHIEVEMENT)) then
			say(cid, TEXTS.unlockDone)
		else
			say(cid, TEXTS.unlock1)
			say(cid, TEXTS.unlock2)
			say(cid, TEXTS.unlockProgress, {KILLS = math.min(GOAL, getPlayerAchievementProgress(cid, ACHIEVEMENT) or 0)})
		end

		return true
	end

	-- from here on it is the glyph master: only the hydromancers (and the staff)
	local isGlyphTalk = (msg == "basics" or msg == "glyph" or msg == "glyphs" or msg == "help" or msg == "swap" or msg == "price" or msg == "points"
		or msg == "bestiary" or msg == "list" or msg == "yes" or msg == "no" or msg == "a" or msg == "b" or Glyphs.spell(msg) ~= nil
		or msg:match("^.-%s+[ab]$") ~= nil)
	if(not isGlyphTalk) then
		say(cid, TEXTS.unknown)
		return true
	end

	if(not Glyphs.canUse(cid, MASTER)) then
		say(cid, TEXTS.notHydromancer)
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
				doSendMagicEffect(getCreaturePosition(cid), CONST_ME_FIREWORK_BLUE)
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

	if(msg == "basics" or msg == "glyph" or msg == "glyphs" or msg == "help" or msg == "swap" or msg == "price") then
		say(cid, TEXTS.basics1)
		say(cid, TEXTS.basics2)
		say(cid, TEXTS.basics3)
		-- step 9 of the tutorial quest: the glyph master of the vocation of the player explained the glyphs
		doNpcTutorialAdvance(npcHandler, cid, 9, getCreatureName(getNpcCid()))
	elseif(msg == "points" or msg == "bestiary") then
		npcHandler:say(pointsText(cid), cid)
	elseif(msg == "list") then
		sayList(cid, text(cid, TEXTS.listIntro), spellEntries(cid))
		say(cid, TEXTS.listMore)
	elseif((msg == "a" or msg == "b") and talk) then
		offer(cid, talk.spell, msg:upper())
	else
		-- the name of a spell, optionally followed by the glyph: "tidal lash" or "tidal lash a"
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
			else
				say(cid, TEXTS.unknownSpell)
			end

			return true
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
