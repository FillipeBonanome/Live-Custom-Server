-- Master Kaoru of the Open Hand, a monk (look type 57): explains the secret Monk vocation (ids 27/28), how to unlock it (the hidden achievement
-- "monk_pact": reach fist fighting 50; data/XML/achievements.xml, vocations.xml secret="monk_pact") and is the MASTER OF THE GLYPHS of the monks (same
-- system as Vorgath Wyrmbinder; data/lib/403-glyphs.lua, doc/sistemas/42-glifos.md): the first glyph of a spell costs bestiary points, swapping to
-- the other glyph costs only gold (prices, levels and the rest are in config.lua).
-- Speaks the language chosen by the player (data/lib/202-language.lua). The names and descriptions of the glyphs are in english.
-- Texts have no accents on purpose (encoding of the files).
-- The lore only hints (see the notes of the project): it never says who locked the creatures away.
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local ACHIEVEMENT = "monk_pact"
local GOAL = 50

-- base vocation whose spells this master rewrites (27 = monk); the staff talks to all of them
local MASTER_VOCATION = 27
local MASTER = {vocation = MASTER_VOCATION}

-- what each player is talking about: {spell = spell entry, letter = "A" | "B" | nil (when there is an offer to confirm)}
local talks = {}

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- portuguese keyword -> english keyword
local ALIASES = {
	["monge"] = "monk", ["classe"] = "monk", ["vocacao"] = "monk", ["vocation"] = "monk",
	["ki"] = "ki", ["energia"] = "ki", ["foco"] = "ki",
	["magias"] = "spells", ["glifo"] = "glyph", ["glifos"] = "glyphs", ["basico"] = "basics", ["pontos"] = "points", ["ponto"] = "points", ["lista"] = "list", ["preco"] = "price", ["precos"] = "price", ["troca"] = "swap", ["trocar"] = "swap", ["sim"] = "yes", ["nao"] = "no", ["spell"] = "spells", ["magia"] = "spells",
	["combos"] = "combo", ["sequencia"] = "combo", ["golpes"] = "combo", ["ritmo"] = "combo",
	["stances"] = "stance", ["postura"] = "stance", ["posturas"] = "stance", ["tigre"] = "stance", ["tiger"] = "stance", ["garca"] = "stance", ["crane"] = "stance", ["dragao"] = "stance", ["dragon"] = "stance",
	["punhos"] = "fists", ["punho"] = "fists", ["fist"] = "fists", ["maos"] = "fists", ["luta"] = "fists",
	["ordem"] = "order", ["monges"] = "order", ["monks"] = "order", ["monastery"] = "order", ["mosteiro"] = "order",
	["desbloquear"] = "unlock", ["liberar"] = "unlock", ["requisitos"] = "unlock", ["segredo"] = "unlock", ["50"] = "unlock",
	["historia"] = "story", ["lenda"] = "story", ["lore"] = "story", ["profissao"] = "job", ["nome"] = "name",
	["grandmaster"] = "promotion", ["promocao"] = "promotion", ["promotion"] = "promotion"
}

local TEXTS = {
	greet = {
		en = "Peace, |NAME|. I am Master Kaoru of the Open Hand. Ask me about the {monk}, the {combo}, the {stance}s, their {spells}, their {glyph}s or how to {unlock} the path.",
		pt = "Paz, |NAME|. Eu sou o Mestre Kaoru da Mao Aberta. Pergunte sobre o {monge}, o {combo}, as {posturas}, as {magias} dele, os {glifos} ou como {liberar} o caminho."
	},
	farewell = {
		en = "Walk with a quiet breath, |NAME|.",
		pt = "Ande com a respiracao calma, |NAME|."
	},
	walkaway = {
		en = "Patience is also a technique. Come back when you are ready to learn.",
		pt = "A paciencia tambem e uma tecnica. Volte quando estiver pronto para aprender."
	},
	name = {
		en = "Kaoru. The rest of the names were left at the gate of the {order}.",
		pt = "Kaoru. O resto dos nomes ficou no portao da {ordem}."
	},
	job = {
		en = "I teach the empty hand to those who can hold still long enough to learn it, and I keep the {story} of the {order}.",
		pt = "Ensino a mao vazia a quem consegue ficar parado o bastante para aprende-la, e guardo a {historia} da {ordem}."
	},
	monk = {
		en = "The Monk carries no weapon: his {fists} are the weapon. He strikes in a {combo}, changes {stance} to fit the fight, and pays with {ki}. Ask also about the {spells} and the {promotion}.",
		pt = "O Monge nao carrega arma: os {punhos} sao a arma. Ele golpeia em {combo}, muda de {postura} conforme a luta, e paga com {ki}. Pergunte tambem pelas {magias} e pela {promocao}."
	},
	ki = {
		en = "Ki is what is left in a body that stopped wasting itself. A monk spends it in short strikes, and the {combo} decides how much of it becomes damage.",
		pt = "Ki e o que sobra num corpo que parou de se desperdicar. O monge gasta em golpes curtos, e o {combo} decide quanto dele vira dano."
	},
	combo = {
		en = "Every strike builds a Combo point, up to 5, but only if it is not the same strike as the last: rotate them. After 4 seconds without striking the points fade. The finishers, Dragon Fist and Hundred Fists, spend them all: each point adds 25% damage.",
		pt = "Cada golpe soma um ponto de Combo, ate 5, mas so se nao for o mesmo golpe do anterior: alterne. Depois de 4 segundos sem golpear os pontos somem. Os finalizadores, Dragon Fist e Hundred Fists, gastam todos: cada ponto soma 25% de dano."
	},
	stance = {
		en = "There are three stances and you hold one at a time. Tiger: more damage, the strikes push and the Combo lasts 3 seconds. Crane: less damage, less damage taken, and a shield after a finisher. Dragon: the finishers heal you and the Combo lasts 5 seconds.",
		pt = "Sao tres posturas e voce mantem uma por vez. Tigre: mais dano, os golpes empurram e o Combo dura 3 segundos. Garca: menos dano, menos dano recebido, e um escudo depois de um finalizador. Dragao: os finalizadores curam voce e o Combo dura 5 segundos."
	},
	fists = {
		en = "A monk fights with bare hands, no sword, no axe, no shield. Hands that train do not need steel: the fist skill is his weapon skill, and the claws and martial weapons of the world only sharpen it.",
		pt = "O monge luta de maos nuas, sem espada, sem machado, sem escudo. Maos treinadas nao precisam de aco: a skill de fist e a skill de arma dele, e as garras e armas marciais do mundo so a afiam."
	},
	spells = {
		en = "Jab, Cross, Uppercut, Palm Wave, Whirling Kick and Pressure Point are the strikes that build the {combo}. Flying Step closes the distance. The three {stance}s are cast as spells. Meditation heals, Inner Focus gives ki, and Dragon Fist and Hundred Fists finish.",
		pt = "Jab, Cross, Uppercut, Palm Wave, Whirling Kick e Pressure Point sao os golpes que montam o {combo}. Flying Step fecha a distancia. As tres {posturas} sao conjuradas como magias. Meditation cura, Inner Focus da ki, e Dragon Fist e Hundred Fists finalizam."
	},
	promotion = {
		en = "With premium the Monk becomes a Grandmaster: the same path, deeper. He holds 6 Combo points instead of 5 and uses every spell of the Monk.",
		pt = "Com premium o Monge vira um Grandmaster: o mesmo caminho, mais fundo. Ele guarda 6 pontos de Combo em vez de 5 e usa todas as magias do Monge."
	},
	story1 = {
		en = "The {order} was never a place, it was a promise: to learn without taking. They kept something, I will not say what, and the ones who came to take it found only open hands.",
		pt = "A {ordem} nunca foi um lugar, foi uma promessa: aprender sem tomar. Eles guardavam algo, nao direi o que, e quem veio tomar encontrou apenas maos abertas."
	},
	story2 = {
		en = "The monks are still out there, in the roads and the ruins. Whoever hardens their bare hands enough is shown the way they stood. I have never been sure whether it is a gift or a debt.",
		pt = "Os monges ainda estao la fora, nas estradas e nas ruinas. Quem endurece as proprias maos o bastante aprende como eles ficavam de pe. Nunca soube se e um presente ou uma divida."
	},
	order = {
		en = "Only fist fighting counts for the {unlock}: train it with bare hands or with a claw. Other skills do not count.",
		pt = "So a skill fist conta para {liberar}: treine com as maos nuas ou com uma garra. As outras skills nao contam."
	},
	unlock1 = {
		en = "To be able to choose the Monk path you must reach fist fighting 50, with any character of your account (any vocation). It is kept for the whole account.",
		pt = "Para poder escolher o caminho do Monge voce precisa chegar a 50 de fist fighting, com qualquer personagem da sua conta (qualquer vocacao). Vale para a conta inteira."
	},
	unlock2 = {
		en = "When the last one falls, the achievement Path of the Open Hand is yours. Then create a new character: the Monk will be offered to you in the Account Manager.",
		pt = "Quando o ultimo cair, a conquista Path of the Open Hand e sua. Depois crie um novo personagem: o Monge sera oferecido a voce no Account Manager."
	},
	unlockDone = {
		en = "The path already knows you. Create a new character and choose the Monk in the Account Manager.",
		pt = "O caminho ja conhece voce. Crie um novo personagem e escolha o Monge no Account Manager."
	},
	unlockProgress = {
		en = "Your best fist fighting: KILLS of 50.",
		pt = "Seu melhor fist fighting: KILLS de 50."
	},
	unknown = {
		en = "I only speak of the open hand. Ask me about the {monk}, the {combo}, the {stance}s, their {spells} or how to {unlock} the path.",
		pt = "So falo da mao aberta. Pergunte sobre o {monge}, o {combo}, as {posturas}, as {magias} dele ou como {liberar} o caminho."
	},
	yesWord = {en = "yes", pt = "sim"},
	noWord = {en = "no", pt = "nao"},
	basics1 = {
		en = "The order keeps the old forms of every technique. A {glyph} rewrites one of them, and the spell changes for good.",
		pt = "A ordem guarda as formas antigas de cada tecnica. Um {glifo} reescreve uma delas, e a magia muda para sempre."
	},
	basics2 = {
		en = "Each spell has two glyphs, A and B, and you may keep only one. The first one costs bestiary points: what you learned hunting is the ink. Say {points} to see yours, {list} for the spells.",
		pt = "Cada magia tem dois glifos, A e B, e voce so pode ficar com um. O primeiro custa pontos de bestiario: o que voce aprendeu cacando e a tinta. Diga {pontos} para ver os seus, {lista} para as magias."
	},
	basics3 = {
		en = "Swapping to the other glyph needs no points, only gold, and a lot of it: the body forgets nothing it has practiced. Say the name of a spell, like {Jab}, and I will tell you what its glyphs do.",
		pt = "Trocar para o outro glifo nao exige pontos, so ouro, e muito: o corpo nao esquece o que praticou. Diga o nome de uma magia, como {Jab}, e eu direi o que seus glifos fazem."
	},
	notMonk = {
		en = "I only know the forms of the monks. Other masters will teach yours in time.",
		pt = "Eu so conheco as formas dos monges. Outros mestres ensinarao as suas com o tempo."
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
		en = "Swap SPELL to glyph LETTER (NAME) for GOLD gold coins? The old form is lost. {yes} or {no}.",
		pt = "Trocar SPELL pelo glifo LETTER (NAME) por GOLD moedas de ouro? A forma antiga se perde. {sim} ou {nao}."
	},
	declined = {
		en = "A word spoken in haste is hard to take back. Think it over.",
		pt = "Uma palavra dita com pressa e dificil de desdizer. Pense com calma."
	},
	pickFirst = {
		en = "Tell me the spell first, for example {Jab}.",
		pt = "Diga primeiro a magia, por exemplo {Jab}."
	},
	done = {
		en = "Done. The form is written: RESULT",
		pt = "Pronto. A forma esta escrita: RESULT"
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
	elseif(msg == "monk") then
		say(cid, TEXTS.monk)
		return true
	elseif(msg == "ki") then
		say(cid, TEXTS.ki)
		return true
	elseif(msg == "combo") then
		say(cid, TEXTS.combo)
		return true
	elseif(msg == "stance") then
		say(cid, TEXTS.stance)
		return true
	elseif(msg == "fists") then
		say(cid, TEXTS.fists)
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
	elseif(msg == "order") then
		say(cid, TEXTS.order)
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

	-- from here on it is the glyph master: only the monks (and the staff)
	local isGlyphTalk = (msg == "basics" or msg == "glyph" or msg == "glyphs" or msg == "help" or msg == "swap" or msg == "price" or msg == "points"
		or msg == "bestiary" or msg == "list" or msg == "yes" or msg == "no" or msg == "a" or msg == "b" or Glyphs.spell(msg) ~= nil
		or msg:match("^.-%s+[ab]$") ~= nil)
	if(not isGlyphTalk) then
		say(cid, TEXTS.unknown)
		return true
	end

	if(not Glyphs.canUse(cid, MASTER)) then
		say(cid, TEXTS.notMonk)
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
