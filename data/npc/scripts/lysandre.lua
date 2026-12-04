-- Maestro Lysandre, a bard (look type 130): explains the secret Bard vocation (ids 29/30), how to unlock it (the hidden achievement "bard_pact":
-- reach magic level 50 with any character; data/XML/achievements.xml, vocations.xml secret="bard_pact") and is the MASTER OF THE GLYPHS of the bards
-- (same system as Vorgath Wyrmbinder; data/lib/403-glyphs.lua, doc/sistemas/42-glifos.md): the first glyph of a spell costs bestiary points,
-- swapping to the other glyph costs only gold (prices, levels and the rest are in config.lua).
-- Speaks the language chosen by the player (data/lib/202-language.lua). The names and descriptions of the glyphs are in english.
-- Texts have no accents on purpose (encoding of the files).
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local ACHIEVEMENT = "bard_pact"
local GOAL = 50

-- base vocation whose spells this master rewrites (29 = bard); the staff talks to all of them
local MASTER_VOCATION = 29
local MASTER = {vocation = MASTER_VOCATION}

-- what each player is talking about: {spell = spell entry, letter = "A" | "B" | nil (when there is an offer to confirm)}
local talks = {}

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- portuguese keyword -> english keyword
local ALIASES = {
	["bardo"] = "bard", ["classe"] = "bard", ["vocacao"] = "bard", ["vocation"] = "bard",
	["cancao"] = "ki", ["cancoes"] = "ki", ["songs"] = "ki", ["song"] = "ki", ["musica"] = "ki", ["music"] = "ki",
	["magias"] = "spells", ["glifo"] = "glyph", ["glifos"] = "glyphs", ["basico"] = "basics", ["pontos"] = "points", ["ponto"] = "points", ["lista"] = "list", ["preco"] = "price", ["precos"] = "price", ["troca"] = "swap", ["trocar"] = "swap", ["sim"] = "yes", ["nao"] = "no", ["spell"] = "spells", ["magia"] = "spells",
	["tempo"] = "combo", ["ritmo"] = "combo", ["crescendo"] = "combo",
	["estrofes"] = "stance", ["estrofe"] = "stance", ["verses"] = "stance", ["verse"] = "stance",
	["instrumento"] = "fists", ["instrumentos"] = "fists", ["instrument"] = "fists", ["instruments"] = "fists", ["flauta"] = "fists",
	["arcano"] = "order", ["arcane"] = "order", ["magic level"] = "order", ["ml"] = "order",
	["desbloquear"] = "unlock", ["liberar"] = "unlock", ["requisitos"] = "unlock", ["segredo"] = "unlock", ["50"] = "unlock",
	["historia"] = "story", ["lenda"] = "story", ["lore"] = "story", ["profissao"] = "job", ["nome"] = "name",
	["maestro"] = "promotion", ["promocao"] = "promotion", ["promotion"] = "promotion"
}

local TEXTS = {
	greet = {
		en = "Welcome, |NAME|. I am Maestro Lysandre. Ask me about the {bard}, the {song}s, the {tempo}, the {verses}, their {spells}, their {glyph}s or how to {unlock} the path.",
		pt = "Bem-vindo, |NAME|. Eu sou o Maestro Lysandre. Pergunte sobre o {bardo}, as {cancoes}, o {tempo}, as {estrofes}, as {magias} dele, os {glifos} ou como {liberar} o caminho."
	},
	farewell = {
		en = "May your song never go out of tune, |NAME|.",
		pt = "Que a sua cancao nunca desafine, |NAME|."
	},
	walkaway = {
		en = "Silence is part of the music. Come back when you wish to play.",
		pt = "O silencio faz parte da musica. Volte quando quiser tocar."
	},
	name = {
		en = "Lysandre. The rest of the name was a verse I forgot, and the {arcane} keeps it.",
		pt = "Lysandre. O resto do nome era um verso que eu esqueci, e o {arcano} guarda."
	},
	job = {
		en = "I teach the song that the {arcane} hid inside magic, and I keep its {story}.",
		pt = "Ensino a cancao que o {arcano} escondeu dentro da magia, e guardo a {historia} dela."
	},
	monk = {
		en = "The Bard is a support that sings. He plays a {song} that lifts his allies and hurts his enemies, builds {tempo} while it lasts, and answers with {verses} of physical, holy and death damage. His {instrument} is a wand. Ask also about the {spells} and the {promotion}.",
		pt = "O Bardo e um suporte que canta. Ele toca uma {cancao} que fortalece os aliados e fere os inimigos, acumula {tempo} enquanto ela dura, e responde com {estrofes} de dano fisico, holy e death. O {instrumento} dele e uma varinha. Pergunte tambem pelas {magias} e pela {promocao}."
	},
	ki = {
		en = "A song is switched on by casting it and off by casting it again. It costs mana every second. The allies close to you get its gift, and every 2 seconds it strikes the enemies near you with a pulse. There are four: War March, Lullaby, Ballad of Iron and Dissonant Chant. Alone, the gift is half again as strong.",
		pt = "Uma cancao liga quando voce a conjura e desliga quando conjura de novo. Ela custa mana a cada segundo. Os aliados perto de voce recebem o dom dela, e a cada 2 segundos ela golpeia os inimigos por perto com um pulso. Sao quatro: War March, Lullaby, Ballad of Iron e Dissonant Chant. Sozinho, o dom e metade mais forte."
	},
	combo = {
		en = "Each second a song plays gives 1 point of Tempo, up to 10. Every point makes your pulses and your verses 3% stronger. If you stop the song, the Tempo is lost. The Crescendo spends it all for a burst around you.",
		pt = "Cada segundo de cancao tocando da 1 ponto de Tempo, ate 10. Cada ponto deixa seus pulsos e suas estrofes 3% mais fortes. Se voce parar a cancao, o Tempo se perde. O Crescendo gasta tudo em uma explosao ao seu redor."
	},
	stance = {
		en = "The verses are the spells you cast between the notes: Discordant Note, Resonance (physical), Radiant Hymn, Choir of Light (holy), Dirge and Funeral March (death). The Soothing Verse, the Rally, the Quickstep, the Silencing Chord and the Encore help instead of hurting.",
		pt = "As estrofes sao as magias que voce lanca entre as notas: Discordant Note, Resonance (fisico), Radiant Hymn, Choir of Light (holy), Dirge e Funeral March (death). Soothing Verse, Rally, Quickstep, Silencing Chord e Encore ajudam em vez de ferir."
	},
	fists = {
		en = "A bard does not need a sword. A flute, a lyre, a lute or a horn is enough: in his hands an instrument is a wand, and the better the instrument, the harder it sings.",
		pt = "Um bardo nao precisa de espada. Uma flauta, uma lira, um alaude ou uma trompa bastam: nas maos dele o instrumento e uma varinha, e quanto melhor o instrumento, mais forte ele canta."
	},
	spells = {
		en = "Songs: War March, Lullaby, Ballad of Iron and Dissonant Chant. Verses that hurt: Discordant Note, Resonance, Radiant Hymn, Choir of Light, Dirge and Funeral March. Verses that help: Soothing Verse, Rally, Quickstep, Silencing Chord and Encore. And the Crescendo and the Requiem to end.",
		pt = "Cancoes: War March, Lullaby, Ballad of Iron e Dissonant Chant. Estrofes que ferem: Discordant Note, Resonance, Radiant Hymn, Choir of Light, Dirge e Funeral March. Estrofes que ajudam: Soothing Verse, Rally, Quickstep, Silencing Chord e Encore. E o Crescendo e o Requiem para fechar."
	},
	promotion = {
		en = "With premium the Bard becomes a Maestro: two songs at once (the second at half strength), a wider radius and up to 12 points of Tempo. He uses every spell of the Bard.",
		pt = "Com premium o Bardo vira um Maestro: duas cancoes ao mesmo tempo (a segunda com metade da forca), um raio maior e ate 12 pontos de Tempo. Ele usa todas as magias do Bardo."
	},
	story1 = {
		en = "The {arcane} never taught that magic is a language. They taught it as a force, a weight to be thrown. But every word of power has a pitch, and every pitch can be sung.",
		pt = "O {arcano} nunca ensinou que a magia e uma lingua. Ensinou como forca, um peso a ser arremessado. Mas toda palavra de poder tem uma altura, e toda altura pode ser cantada."
	},
	story2 = {
		en = "Whoever walks the road of magic far enough starts to hear it. I have never been sure whether it is a gift or a warning.",
		pt = "Quem anda longe o bastante pela estrada da magia comeca a ouvi-la. Nunca soube se e um presente ou um aviso."
	},
	order = {
		en = "Only magic counts for the {unlock}: your magic level. It does not matter if you got it with a sorcerer, a druid or a cleric.",
		pt = "So a magia conta para {liberar}: o seu magic level. Nao importa se voce o conseguiu com um sorcerer, um druid ou um cleric."
	},
	unlock1 = {
		en = "To be able to choose the Bard path you must reach magic level 50, with any character of your account (any vocation). It is kept for the whole account.",
		pt = "Para poder escolher o caminho do Bardo voce precisa chegar a 50 de magic level, com qualquer personagem da sua conta (qualquer vocacao). Vale para a conta inteira."
	},
	unlock2 = {
		en = "When you reach it, the achievement Song of the Arcane is yours. Then create a new character: the Bard will be offered to you in the Account Manager.",
		pt = "Quando chegar la, a conquista Song of the Arcane e sua. Depois crie um novo personagem: o Bardo sera oferecido a voce no Account Manager."
	},
	unlockDone = {
		en = "The music already knows you. Create a new character and choose the Bard in the Account Manager.",
		pt = "A musica ja conhece voce. Crie um novo personagem e escolha o Bardo no Account Manager."
	},
	unlockProgress = {
		en = "Your best magic level: KILLS of 50.",
		pt = "Seu melhor magic level: KILLS de 50."
	},
	unknown = {
		en = "I only speak of music. Ask me about the {bard}, the {song}s, the {tempo}, the {verses}, their {spells} or how to {unlock} the path.",
		pt = "So falo de musica. Pergunte sobre o {bardo}, as {cancoes}, o {tempo}, as {estrofes}, as {magias} dele ou como {liberar} o caminho."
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
		en = "Swapping to the other glyph needs no points, only gold, and a lot of it: the body forgets nothing it has practiced. Say the name of a spell, like {Discordant Note}, and I will tell you what its glyphs do.",
		pt = "Trocar para o outro glifo nao exige pontos, so ouro, e muito: o corpo nao esquece o que praticou. Diga o nome de uma magia, como {Discordant Note}, e eu direi o que seus glifos fazem."
	},
	notMonk = {
		en = "I only know the verses of the bards. Other masters will teach yours in time.",
		pt = "Eu so conheco as estrofes dos bardos. Outros mestres ensinarao as suas com o tempo."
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
		en = "Tell me the spell first, for example {Discordant Note}.",
		pt = "Diga primeiro a magia, por exemplo {Discordant Note}."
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
	elseif(msg == "bard") then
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
