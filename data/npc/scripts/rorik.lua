-- Huntsman Rorik (look type 129), the PET KEEPER and master of the Hunter (secret vocation ids 33/34, doc/sistemas/72-hunter.md). Next to the temple.
--  * explains the Hunter and how to unlock it (the hidden achievement "hunter_pact": reach distance fighting 50 with any character; data/XML/achievements.xml,
--    vocations.xml secret="hunter_pact");
--  * keeps the pets of the Hunter: lists them ("pets"), changes the active one ("activate"), releases one ("release") and revives a fainted one for gold
--    ("revive"). The pets live in the table player_pets (data/lib/389-hunter-pets.lua). The pet has to be away (spell Call Pet) for the active one to change;
--  * is the MASTER OF THE GLYPHS of the hunters (same system as Master Valen; data/lib/403-glyphs.lua, doc/sistemas/42-glifos.md).
-- Speaks the language chosen by the player (data/lib/202-language.lua). Texts have no accents on purpose (encoding of the files).
local keywordHandler = KeywordHandler:new()
local npcHandler = NpcHandler:new(keywordHandler)
NpcSystem.parseParameters(npcHandler)

local ACHIEVEMENT = "hunter_pact"
local GOAL = 50

-- base vocation whose spells this master rewrites (33 = hunter); the staff talks to all of them
local MASTER_VOCATION = 33
local MASTER = {vocation = MASTER_VOCATION}

-- what each player is talking about: {spell = spell entry, letter = "A" | "B" | nil (when there is an offer to confirm)}
local talks = {}

function onCreatureAppear(cid)			npcHandler:onCreatureAppear(cid)			end
function onCreatureDisappear(cid)		npcHandler:onCreatureDisappear(cid)			end
function onCreatureSay(cid, type, msg)		npcHandler:onCreatureSay(cid, type, msg)		end
function onThink()				npcHandler:onThink()					end

-- portuguese keyword -> english keyword
local ALIASES = {
	["cacador"] = "hunter", ["classe"] = "hunter", ["vocacao"] = "hunter", ["vocation"] = "hunter", ["hunters"] = "hunter", ["wildmaster"] = "promotion",
	["armadilha"] = "traps", ["armadilhas"] = "traps", ["trap"] = "traps", ["snare"] = "traps",
	["marca"] = "mark", ["presa"] = "mark", ["prey"] = "mark", ["focus"] = "mark", ["foco"] = "mark",
	["animal"] = "pet", ["animais"] = "pet", ["bicho"] = "pet", ["domar"] = "tame", ["domesticar"] = "tame", ["tame"] = "tame",
	["lista"] = "list", ["listar"] = "pets", ["meus pets"] = "pets", ["my pets"] = "pets", ["list pets"] = "pets",
	["ativar"] = "activate", ["trocar pet"] = "activate", ["change"] = "activate", ["swap pet"] = "activate",
	["soltar"] = "release", ["liberar pet"] = "release", ["free"] = "release", ["reviver"] = "revive", ["curar"] = "revive",
	["magias"] = "spells", ["glifo"] = "glyph", ["glifos"] = "glyphs", ["basico"] = "basics", ["pontos"] = "points", ["ponto"] = "points", ["preco"] = "price", ["precos"] = "price", ["troca"] = "swap", ["trocar"] = "swap", ["sim"] = "yes", ["nao"] = "no", ["spell"] = "spells", ["magia"] = "spells",
	["desbloquear"] = "unlock", ["liberar"] = "unlock", ["requisitos"] = "unlock", ["segredo"] = "unlock",
	["historia"] = "story", ["lenda"] = "story", ["lore"] = "story", ["profissao"] = "job", ["nome"] = "name", ["promocao"] = "promotion", ["promotion"] = "promotion"
}

local TEXTS = {
	greet = {
		en = "Well met, |NAME|. I am Huntsman Rorik, keeper of the {pets}. Ask me about the {hunter}, the {traps}, the {mark}, the {pet}, how to {tame} one, the {spells}, the {glyph}s or how to {unlock} the path.",
		pt = "Bem-vindo, |NAME|. Eu sou o Cacador Rorik, guardiao dos {pets}. Pergunte sobre o {cacador}, as {armadilhas}, a {marca}, o {animal}, como {domar} um, as {magias}, os {glifos} ou como {liberar} o caminho."
	},
	farewell = {
		en = "Good hunting, |NAME|.",
		pt = "Boa cacada, |NAME|."
	},
	walkaway = {
		en = "The prey does not wait, and neither do I. Come back when you are ready.",
		pt = "A presa nao espera, e eu tambem nao. Volte quando estiver pronto."
	},
	name = {
		en = "Rorik. I have been called worse by things I kept in cages.",
		pt = "Rorik. Ja me chamaram de coisa pior as criaturas que mantive em jaulas."
	},
	job = {
		en = "I keep the {pets} of the hunters, and teach the old way: the {traps}, the {mark} and the {pet}.",
		pt = "Eu guardo os {pets} dos cacadores, e ensino o caminho antigo: as {armadilhas}, a {marca} e o {animal}."
	},
	hunter = {
		en = "The Hunter does not out-shoot the prey: he out-thinks it. He lays {traps}, puts a {mark} on one creature and fights beside ONE tamed {pet}. Bows, crossbows and spears. Ask also about the {spells} and the {promotion}.",
		pt = "O Cacador nao atira mais rapido que a presa: ele pensa antes dela. Ele arma {armadilhas}, poe uma {marca} em uma criatura e luta ao lado de UM {animal} domado. Arcos, bestas e lancas. Pergunte tambem pelas {magias} e pela {promocao}."
	},
	traps = {
		en = "Each trap spell throws 2 traps to random free tiles around you. They arm in a second, last 10 seconds and spring when a MONSTER steps on them. Snare, Spike, Frost, Fire, Poison, Shock, Lure and Blast. You keep 4 at a time; the oldest one gives way. Field Dressing and Healing Salve patch you up.",
		pt = "Cada magia de armadilha joga 2 armadilhas em tiles livres aleatorios ao seu redor. Elas armam em um segundo, duram 10 segundos e disparam quando um MONSTRO pisa nelas. Snare, Spike, Frost, Fire, Poison, Shock, Lure e Blast. Voce mantem 4 por vez; a mais velha da lugar. Field Dressing e Healing Salve curam voce."
	},
	mark = {
		en = "Mark Prey makes one creature take 10% more damage from everybody for 15 seconds. Hitting a marked prey builds Focus (up to 5): your big shots, Impaling Shot, Hail of Bolts and Kill Shot, spend it for 10% more damage each. When the prey dies you recover mana.",
		pt = "Mark Prey faz uma criatura receber 10% a mais de dano de todos por 15 segundos. Acertar uma presa marcada cria Foco (ate 5): seus tiros fortes, Impaling Shot, Hail of Bolts e Kill Shot, gastam o Foco por 10% a mais de dano cada. Quando a presa morre voce recupera mana."
	},
	pet = {
		en = "You keep ONE pet in the field. Weaken a monster below 30% of its health and cast {tame}. The pet grows to level 50 (never above yours), gets part of the experience of what it helps to kill and learns 3 abilities (Pet Skill 1, 2 and 3, at pet levels 1, 20 and 40). If it falls it rests for 5 minutes, or I can {revive} it. Say {pets} to see yours.",
		pt = "Voce mantem UM pet em campo. Enfraqueca um monstro abaixo de 30% da vida e use {domar}. O pet cresce ate o nivel 50 (nunca acima do seu), ganha parte da experiencia do que ajuda a matar e aprende 3 habilidades (Pet Skill 1, 2 e 3, nos niveis 1, 20 e 40). Se ele cair, descansa 5 minutos, ou eu posso {reviver} ele. Diga {pets} para ver os seus."
	},
	tame = {
		en = "Tame works on a monster below 30% of its health: the chance is 30% there and goes up to 100% near death. Not bosses, not summons, and not a monster stronger than your level. The first pet becomes your active one; for the others come to me.",
		pt = "Tame funciona em um monstro abaixo de 30% da vida: a chance e de 30% ali e sobe a 100% perto da morte. Nao vale para bosses, nem summons, nem monstro mais forte que o seu nivel. O primeiro pet vira o seu ativo; para os outros venha falar comigo."
	},
	spells = {
		en = "Shots: Swift Shot, Mark Prey, Impaling Shot, Hail of Bolts, Kill Shot, Eagle Eye. Heals: Field Dressing and Healing Salve. Traps: Snare, Spike, Frost, Fire, Poison, Shock, Lure and Blast. Pet: Tame, Call Pet, Pet Attack, Pet Heel, Pet Skill 1, 2 and 3, Pet Heal, Pack Tactics and Wild Bond.",
		pt = "Tiros: Swift Shot, Mark Prey, Impaling Shot, Hail of Bolts, Kill Shot, Eagle Eye. Curas: Field Dressing e Healing Salve. Armadilhas: Snare, Spike, Frost, Fire, Poison, Shock, Lure e Blast. Pet: Tame, Call Pet, Pet Attack, Pet Heel, Pet Skill 1, 2 e 3, Pet Heal, Pack Tactics e Wild Bond."
	},
	promotion = {
		en = "With premium the Hunter becomes a Wildmaster: 6 traps instead of 4 and 2 marks at once. He uses every spell of the Hunter.",
		pt = "Com premium o Cacador vira um Wildmaster: 6 armadilhas em vez de 4 e 2 marcas ao mesmo tempo. Ele usa todas as magias do Cacador."
	},
	story1 = {
		en = "Every beast in these lands was somebody's hunt once, and every hunter was somebody's prey. The old trappers learned to tell which one they were at the moment.",
		pt = "Toda fera destas terras ja foi a cacada de alguem, e todo cacador ja foi a presa de alguem. Os velhos armadores aprenderam a saber qual dos dois eram no momento."
	},
	story2 = {
		en = "A pet is not a weapon. It is the one that stays when the trap is empty.",
		pt = "Um pet nao e uma arma. E aquele que fica quando a armadilha esta vazia."
	},
	unlock1 = {
		en = "To be able to choose the Hunter path you must reach distance fighting 50, with any character of your account (any vocation). It is kept for the whole account.",
		pt = "Para poder escolher o caminho do Cacador voce precisa chegar a 50 de distance fighting, com qualquer personagem da sua conta (qualquer vocacao). Vale para a conta inteira."
	},
	unlock2 = {
		en = "When you reach it, the achievement Call of the Wild is yours. Then create a new character: the Hunter will be offered to you in the Account Manager.",
		pt = "Quando chegar la, a conquista Call of the Wild e sua. Depois crie um novo personagem: o Cacador sera oferecido a voce no Account Manager."
	},
	unlockDone = {
		en = "The wild already knows you. Create a new character and choose the Hunter in the Account Manager.",
		pt = "A mata ja conhece voce. Crie um novo personagem e escolha o Cacador no Account Manager."
	},
	unlockProgress = {
		en = "Your best distance fighting: KILLS of 50.",
		pt = "Seu melhor distance fighting: KILLS de 50."
	},
	unknown = {
		en = "I only speak of the hunt. Ask me about the {hunter}, the {traps}, the {mark}, the {pet}, how to {tame} one, the {spells} or how to {unlock} the path. Or say {pets}.",
		pt = "So falo da cacada. Pergunte sobre o {cacador}, as {armadilhas}, a {marca}, o {animal}, como {domar} um, as {magias} ou como {liberar} o caminho. Ou diga {pets}."
	},
	notHunter = {
		en = "Only the hunters keep pets with me. Unlock the path first: say {unlock}.",
		pt = "So os cacadores guardam pets comigo. Libere o caminho primeiro: diga {liberar}."
	},
	petsNone = {
		en = "You have no pets. Weaken a monster below 30% of its health and cast Tame.",
		pt = "Voce nao tem pets. Enfraqueca um monstro abaixo de 30% da vida e use Tame."
	},
	petsIntro = {
		en = "Your pets (COUNT of MAX). Say the number to choose one:",
		pt = "Seus pets (COUNT de MAX). Diga o numero para escolher um:"
	},
	petInfo = {
		en = "NUMBER: SPECIES, level LEVEL, XP/NEXT experience, ARCHETYPE.STATE",
		pt = "NUMBER: SPECIES, nivel LEVEL, XP/NEXT de experiencia, ARCHETYPE.STATE"
	},
	petAbilities = {
		en = "Abilities: ABILITIES.",
		pt = "Habilidades: ABILITIES."
	},
	petOptions = {
		en = "Say {activate} to make it your active pet, {revive} to wake it, or {release} to let it go.",
		pt = "Diga {ativar} para torna-lo o seu pet ativo, {reviver} para acorda-lo, ou {soltar} para libera-lo."
	},
	petActive = {
		en = " It is your active pet.",
		pt = " E o seu pet ativo."
	},
	petFainted = {
		en = " It is resting for MIN more minute(s).",
		pt = " Esta descansando por mais MIN minuto(s)."
	},
	pickPet = {
		en = "Tell me first which pet: say {pets}, then its number.",
		pt = "Diga primeiro qual pet: diga {pets} e depois o numero dele."
	},
	badNumber = {
		en = "You have no pet with that number. Say {pets}.",
		pt = "Voce nao tem um pet com esse numero. Diga {pets}."
	},
	sendAway = {
		en = "Send your pet away first (spell Call Pet) and come back.",
		pt = "Mande o seu pet embora primeiro (magia Call Pet) e volte."
	},
	activated = {
		en = "Done. SPECIES (level LEVEL) is your active pet now. Cast Call Pet.",
		pt = "Pronto. SPECIES (nivel LEVEL) e o seu pet ativo agora. Use Call Pet."
	},
	alreadyActive = {
		en = "It already is your active pet.",
		pt = "Ele ja e o seu pet ativo."
	},
	notFainted = {
		en = "It is not resting. There is nothing to revive.",
		pt = "Ele nao esta descansando. Nao ha o que reviver."
	},
	reviveOffer = {
		en = "I can wake it now for GOLD gold coins. {yes} or {no}.",
		pt = "Posso acorda-lo agora por GOLD moedas de ouro. {sim} ou {nao}."
	},
	revived = {
		en = "Up on your feet. It is ready.",
		pt = "De pe. Ele esta pronto."
	},
	noGold = {
		en = "You do not have GOLD gold coins with you.",
		pt = "Voce nao tem GOLD moedas de ouro com voce."
	},
	releaseOffer = {
		en = "Let SPECIES (level LEVEL) go for good? You will not get it back. {yes} or {no}.",
		pt = "Soltar SPECIES (nivel LEVEL) para sempre? Voce nao o tera de volta. {sim} ou {nao}."
	},
	released = {
		en = "It is free. Go easy on the next one.",
		pt = "Esta livre. Pegue leve com o proximo."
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
		en = "Swapping to the other glyph needs no points, only gold, and a lot of it: the body forgets nothing it has practiced. Say the name of a spell, like {Swift Shot}, and I will tell you what its glyphs do.",
		pt = "Trocar para o outro glifo nao exige pontos, so ouro, e muito: o corpo nao esquece o que praticou. Diga o nome de uma magia, como {Swift Shot}, e eu direi o que seus glifos fazem."
	},
	notMonk = {
		en = "I only know the forms of the hunters. Other masters will teach yours in time.",
		pt = "Eu so conheco as formas dos cacadores. Outros mestres ensinarao as suas com o tempo."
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
		en = "Tell me the spell first, for example {Swift Shot}.",
		pt = "Diga primeiro a magia, por exemplo {Swift Shot}."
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


-- Pets ------------------------------------------------------------------------------------------------------------------------------

-- the pet of the player that is in the field right now (a summon marked by HunterPets.storage), or nil
local function petInField(cid)
	for _, sid in ipairs(getCreatureSummons(cid) or {}) do
		if(isCreature(sid) and getCreatureStorage(sid, HunterPets.storage) > 0) then
			return sid
		end
	end

	return nil
end

local function petState(cid, row)
	local state = ""
	if(row.active == 1) then
		state = state .. text(cid, TEXTS.petActive)
	end

	if(row.revive > os.time()) then
		state = state .. text(cid, TEXTS.petFainted, {MIN = math.ceil((row.revive - os.time()) / 60)})
	end

	return state
end

local function showPet(cid, number, row)
	local species = HunterPets.speciesOf(row.monster)
	local archetype = species and HunterPets.archetype(species)
	local nextXp = row.level >= HunterPets.maxLevel and "max" or tostring(HunterPets.xpFor(row.level + 1))
	say(cid, TEXTS.petInfo, {NUMBER = number, SPECIES = row.monster, LEVEL = row.level, XP = row.xp, NEXT = nextXp, ARCHETYPE = archetype and archetype.label or "?", STATE = petState(cid, row)})
	if(archetype) then
		local names = {}
		for index, ability in ipairs(archetype.abilities) do
			table.insert(names, ability.name .. " (pet level " .. HunterPets.abilityLevel(index) .. ")")
		end

		say(cid, TEXTS.petAbilities, {ABILITIES = table.concat(names, ", ")})
	end

	say(cid, TEXTS.petOptions)
end

-- everything about the pets: msg = "pets" | "activate" | "release" | "revive" | "yes" | "no" | a number (pet n of the list)
function petTalk(cid, msg, number)
	local talk = talks[cid]
	local rows = HunterPets.list(cid)

	if(msg == "pets") then
		if(#rows == 0) then
			say(cid, TEXTS.petsNone)
			return true
		end

		local entries = {}
		for index, row in ipairs(rows) do
			table.insert(entries, index .. " " .. row.monster .. " (" .. row.level .. ")" .. (row.active == 1 and "*" or "") .. ",")
		end

		sayList(cid, text(cid, TEXTS.petsIntro, {COUNT = #rows, MAX = HunterPets.maxPets}), entries)
		talks[cid] = {pets = rows}
		return true
	end

	if(number) then
		local row = rows[number]
		if(not row) then
			say(cid, TEXTS.badNumber)
			return true
		end

		talks[cid] = {pets = rows, selected = row.id}
		showPet(cid, number, row)
		return true
	end

	-- yes / no to a confirmation
	if(msg == "yes" or msg == "no") then
		local confirm = talk and talk.confirm
		if(not confirm) then
			return true
		end

		talks[cid] = {pets = rows, selected = talk.selected}
		if(msg == "no") then
			say(cid, TEXTS.declined)
			return true
		end

		local row = HunterPets.get(cid, talk.selected)
		if(not row) then
			say(cid, TEXTS.badNumber)
			return true
		end

		if(confirm == "release") then
			if(row.active == 1 and petInField(cid)) then
				say(cid, TEXTS.sendAway)
				return true
			end

			HunterPets.release(cid, row.id)
			talks[cid] = {pets = {}}
			say(cid, TEXTS.released)
		elseif(confirm == "revive") then
			local cost = HunterPets.reviveCost(row)
			if(getPlayerMoney(cid) < cost or not doPlayerRemoveMoney(cid, cost)) then
				say(cid, TEXTS.noGold, {GOLD = cost})
				return true
			end

			row.revive = 0
			HunterPets.save(row)
			say(cid, TEXTS.revived)
			doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
		end

		return true
	end

	-- activate / release / revive need a chosen pet
	local row = talk and talk.selected and HunterPets.get(cid, talk.selected)
	if(not row) then
		say(cid, TEXTS.pickPet)
		return true
	end

	if(msg == "activate") then
		if(row.active == 1) then
			say(cid, TEXTS.alreadyActive)
		elseif(petInField(cid)) then
			say(cid, TEXTS.sendAway)
		else
			HunterPets.setActive(cid, row.id)
			say(cid, TEXTS.activated, {SPECIES = row.monster, LEVEL = row.level})
		end
	elseif(msg == "release") then
		if(row.active == 1 and petInField(cid)) then
			say(cid, TEXTS.sendAway)
		else
			talk.confirm = "release"
			say(cid, TEXTS.releaseOffer, {SPECIES = row.monster, LEVEL = row.level})
		end
	elseif(msg == "revive") then
		if(row.revive <= os.time()) then
			say(cid, TEXTS.notFainted)
		else
			talk.confirm = "revive"
			say(cid, TEXTS.reviveOffer, {GOLD = HunterPets.reviveCost(row)})
		end
	end

	return true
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
	elseif(msg == "hunter" or msg == "traps" or msg == "mark" or msg == "pet" or msg == "tame" or msg == "spells" or msg == "promotion") then
		say(cid, TEXTS[msg])
		return true
	elseif(msg == "story") then
		say(cid, TEXTS.story1)
		say(cid, TEXTS.story2)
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

	-- the pets
	local petNumber = msg:match("^pet%s+#?(%d+)$") or msg:match("^#?(%d+)$")
	if(msg == "pets" or msg == "activate" or msg == "release" or msg == "revive" or petNumber or (msg == "yes" and talks[cid] and talks[cid].confirm) or (msg == "no" and talks[cid] and talks[cid].confirm)) then
		if(not isHunter(cid) and getPlayerAccess(cid) < 4) then
			say(cid, TEXTS.notHunter)
			return true
		end

		return petTalk(cid, msg, petNumber and tonumber(petNumber))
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
