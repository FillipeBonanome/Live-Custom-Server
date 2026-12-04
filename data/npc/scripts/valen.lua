-- Master Valen of the Silent Blades (look type 131): explains the secret Spiritblade vocation (ids 31/32), how to unlock it (the hidden achievement
-- "spiritblade_pact": reach sword fighting 60 with any character; data/XML/achievements.xml, vocations.xml secret="spiritblade_pact") and is the MASTER OF
-- THE GLYPHS of the spiritblades (same system as Vorgath Wyrmbinder; data/lib/403-glyphs.lua, doc/sistemas/42-glifos.md): the first glyph of a spell
-- costs bestiary points, swapping to the other glyph costs only gold (prices, levels and the rest are in config.lua).
-- Speaks the language chosen by the player (data/lib/202-language.lua). The names and descriptions of the glyphs are in english.
-- Texts have no accents on purpose (encoding of the files).
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local ACHIEVEMENT = "spiritblade_pact"
local GOAL = 60

-- base vocation whose spells this master rewrites (31 = spiritblade); the staff talks to all of them
local MASTER_VOCATION = 31
local MASTER = {vocation = MASTER_VOCATION}

-- what each player is talking about: {spell = spell entry, letter = "A" | "B" | nil (when there is an offer to confirm)}
local talks = {}

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- portuguese keyword -> english keyword
local ALIASES = {
	["espadachim"] = "spiritblade", ["espiritual"] = "spiritblade", ["classe"] = "spiritblade", ["vocacao"] = "spiritblade", ["vocation"] = "spiritblade", ["spirit blade"] = "spiritblade", ["spiritblades"] = "spiritblade",
	["lamina"] = "ki", ["laminas"] = "ki", ["blade"] = "ki", ["blades"] = "ki",
	["magias"] = "spells", ["glifo"] = "glyph", ["glifos"] = "glyphs", ["basico"] = "basics", ["pontos"] = "points", ["ponto"] = "points", ["lista"] = "list", ["preco"] = "price", ["precos"] = "price", ["troca"] = "swap", ["trocar"] = "swap", ["sim"] = "yes", ["nao"] = "no", ["spell"] = "spells", ["magia"] = "spells",
	["golpeiam"] = "combo", ["golpear"] = "combo", ["strike"] = "combo", ["strikes"] = "combo", ["comandos"] = "combo", ["commands"] = "combo",
	["consagrar"] = "stance", ["consecrate"] = "stance", ["surge"] = "stance", ["soulbind"] = "stance", ["holy"] = "stance",
	["espada"] = "fists", ["sword"] = "fists", ["escudo"] = "fists", ["shield"] = "fists",
	["espiritos"] = "order", ["spirits"] = "order", ["spirit"] = "order", ["espirito"] = "order",
	["desbloquear"] = "unlock", ["liberar"] = "unlock", ["requisitos"] = "unlock", ["segredo"] = "unlock", ["60"] = "unlock",
	["historia"] = "story", ["lenda"] = "story", ["lore"] = "story", ["profissao"] = "job", ["nome"] = "name",
	["soulsworn"] = "promotion", ["promocao"] = "promotion", ["promotion"] = "promotion"
}

local TEXTS = {
	greet = {
		en = "Well met, |NAME|. I am Master Valen of the Silent Blades. Ask me about the {spiritblade}, the {blades}, how they {strike}, their {spells}, their {glyph}s or how to {unlock} the path.",
		pt = "Bem-vindo, |NAME|. Eu sou o Mestre Valen das Laminas Silenciosas. Pergunte sobre o {espadachim}, as {laminas}, como elas {golpeiam}, as {magias} dele, os {glifos} ou como {liberar} o caminho."
	},
	farewell = {
		en = "Keep your edge, |NAME|.",
		pt = "Mantenha o seu fio, |NAME|."
	},
	walkaway = {
		en = "A blade waits without complaint. Come back when you are ready to draw.",
		pt = "Uma lamina espera sem reclamar. Volte quando estiver pronto para sacar."
	},
	name = {
		en = "Valen. The rest of the name is carved on a blade I no longer carry, and the {spirits} keep it.",
		pt = "Valen. O resto do nome esta gravado em uma lamina que nao carrego mais, e os {espiritos} guardam."
	},
	job = {
		en = "I teach the sword to those who are willing to share it with the {spirits}, and I keep the {story} of the blades.",
		pt = "Ensino a espada a quem aceita divide-la com os {espiritos}, e guardo a {historia} das laminas."
	},
	monk = {
		en = "The Spiritblade swings a sword and is followed by {blades} that strike on their own. His spells command them: they fly, pierce, spin and burst. Ask also about the {spells} and the {promotion}.",
		pt = "O Espadachim Espiritual empunha uma espada e e seguido por {laminas} que golpeiam sozinhas. As magias dele as comandam: elas voam, atravessam, giram e explodem. Pergunte tambem pelas {magias} e pela {promocao}."
	},
	ki = {
		en = "He keeps up to 3 spirit blades around him. Every blade strikes your target, or the nearest enemy, every 2 seconds, without you doing anything. A blade that is gone comes back by itself after 8 seconds. They are not creatures: nothing can hit them.",
		pt = "Ele mantem ate 3 laminas espirituais ao redor. Cada lamina golpeia o seu alvo, ou o inimigo mais proximo, a cada 2 segundos, sem voce fazer nada. Uma lamina que se foi volta sozinha depois de 8 segundos. Elas nao sao criaturas: nada consegue atingi-las."
	},
	combo = {
		en = "Spirit Slash and Piercing Flurry are the sword and the blades together. Blade Volley, Spirit Lance and Blade Dance send the blades out. Shatter spends them all for a burst. Orbit Guard and Sheathe turn them into defense and healing.",
		pt = "Spirit Slash e Piercing Flurry sao a espada e as laminas juntas. Blade Volley, Spirit Lance e Blade Dance enviam as laminas. Shatter gasta todas em uma explosao. Orbit Guard e Sheathe as transformam em defesa e cura."
	},
	stance = {
		en = "With Consecrate the blades and the spells deal holy damage instead of physical. With Spirit Surge you deal 20% more and the blades strike twice as fast. Soulbind lends a blade to an ally of the party.",
		pt = "Com Consecrate as laminas e as magias causam dano holy em vez de fisico. Com Spirit Surge voce causa 20% a mais e as laminas golpeiam duas vezes mais rapido. Soulbind empresta uma lamina a um aliado da party."
	},
	fists = {
		en = "A sword is all he needs, and any sword will do: the skill of the sword and the attack of the weapon in his hand are the strength of the blades. A shield is allowed.",
		pt = "Uma espada e tudo o que ele precisa, e qualquer espada serve: a skill de espada e o ataque da arma na mao dele sao a forca das laminas. Escudo e permitido."
	},
	spells = {
		en = "Spirit Slash, Cleaving Arc and Piercing Flurry are of the sword. Bind Blade, Blade Volley, Spirit Lance, Blade Dance, Consecrate, Sheathe, Shatter and the Spectral Legion are of the blades. Orbit Guard, Soulbind and Spirit Surge are of the spirit.",
		pt = "Spirit Slash, Cleaving Arc e Piercing Flurry sao da espada. Bind Blade, Blade Volley, Spirit Lance, Blade Dance, Consecrate, Sheathe, Shatter e Spectral Legion sao das laminas. Orbit Guard, Soulbind e Spirit Surge sao do espirito."
	},
	promotion = {
		en = "With premium the Spiritblade becomes a Soulsworn: 5 blades instead of 3, a little more damage in the blades, and 5 extra blades in the Spectral Legion. He uses every spell of the Spiritblade.",
		pt = "Com premium o Espadachim vira um Soulsworn: 5 laminas em vez de 3, um pouco mais de dano nas laminas, e 5 laminas extras no Spectral Legion. Ele usa todas as magias do Espadachim."
	},
	story1 = {
		en = "A sword remembers every hand that held it. The old swordsmen believed that, if you swung it long enough, something of those hands answered. The {spirits} are what answered.",
		pt = "Uma espada lembra de cada mao que a empunhou. Os antigos espadachins acreditavam que, se voce a balancasse por tempo o bastante, algo daquelas maos respondia. Os {espiritos} sao o que respondeu."
	},
	story2 = {
		en = "Whoever trains the sword far enough starts to see them. I have never been sure whether they follow us, or we follow them.",
		pt = "Quem treina a espada por tempo o bastante comeca a enxerga-los. Nunca soube se eles nos seguem, ou se nos os seguimos."
	},
	order = {
		en = "Only the sword counts for the {unlock}: your sword fighting skill. It does not matter which vocation trained it.",
		pt = "So a espada conta para {liberar}: a sua skill de sword fighting. Nao importa qual vocacao a treinou."
	},
	unlock1 = {
		en = "To be able to choose the Spiritblade path you must reach sword fighting 60, with any character of your account (any vocation). It is kept for the whole account.",
		pt = "Para poder escolher o caminho do Espadachim Espiritual voce precisa chegar a 60 de sword fighting, com qualquer personagem da sua conta (qualquer vocacao). Vale para a conta inteira."
	},
	unlock2 = {
		en = "When you reach it, the achievement Blade of the Spirit is yours. Then create a new character: the Spiritblade will be offered to you in the Account Manager.",
		pt = "Quando chegar la, a conquista Blade of the Spirit e sua. Depois crie um novo personagem: o Espadachim Espiritual sera oferecido a voce no Account Manager."
	},
	unlockDone = {
		en = "The blades already know you. Create a new character and choose the Spiritblade in the Account Manager.",
		pt = "As laminas ja conhecem voce. Crie um novo personagem e escolha o Espadachim Espiritual no Account Manager."
	},
	unlockProgress = {
		en = "Your best sword fighting: KILLS of 60.",
		pt = "Seu melhor sword fighting: KILLS de 60."
	},
	unknown = {
		en = "I only speak of the sword. Ask me about the {spiritblade}, the {blades}, how they {strike}, their {spells} or how to {unlock} the path.",
		pt = "So falo da espada. Pergunte sobre o {espadachim}, as {laminas}, como elas {golpeiam}, as {magias} dele ou como {liberar} o caminho."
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
		en = "Swapping to the other glyph needs no points, only gold, and a lot of it: the body forgets nothing it has practiced. Say the name of a spell, like {Spirit Slash}, and I will tell you what its glyphs do.",
		pt = "Trocar para o outro glifo nao exige pontos, so ouro, e muito: o corpo nao esquece o que praticou. Diga o nome de uma magia, como {Spirit Slash}, e eu direi o que seus glifos fazem."
	},
	notMonk = {
		en = "I only know the forms of the spiritblades. Other masters will teach yours in time.",
		pt = "Eu so conheco as formas dos espadachins espirituais. Outros mestres ensinarao as suas com o tempo."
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
		en = "Tell me the spell first, for example {Spirit Slash}.",
		pt = "Diga primeiro a magia, por exemplo {Spirit Slash}."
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
	elseif(msg == "spiritblade") then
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
