-- Skill trees of the 13 Bard spells (keys "bard/discordant note" ... "bard/crescendo"; the Maestro shares them; the four songs and the Requiem have no glyphs, so no trees). Same layout as the others:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Bard different: TEMPO (the points that the songs build and make the verses stronger), the SONGS (a song playing makes the verses stronger), the PARTY (the
-- ensemble: heal, ward, haste, mana) and the verses that repeat (Encore). The nodes write the GENERIC fields described in data/lib/403-bard.lua; the scripts call Bard.cast / Bard.strike.
-- Dynamic nodes (Glyphs.multiplier is extended below, for the kind "damage", and for "healing" in the ensemble):
--   cadence = {percent}          +percent% for each point of Tempo you have
--   accompany = {percent}        +percent% while a song plays
--   ensemble = {percent, max}    +percent% damage and healing for each other ally within the radius of the songs
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "healing", "cadence", "accompany", "ensemble", "breaker", "tempoGain", "tempoMax", "thrift", "selfMend", "purge", "aegis", "rush", "lengthen",
	"partyMend", "partyWard", "partyHaste", "partyMana", "slowAll", "stunAll", "manaHit", "sede", "slain", "rallyGuard", "finale", "replayPlus",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"pierce", "tempo", "wide", "shock", "mend", "twin", "grand", "heal", "linger", "siphon", "mournful", "echo", "lifeline", "shared", "long", "cry", "gust", "heavy", "strong",
	"double"}) do
	SpellTree.knownFields[name] = true
end

local bardKeys = {}
for _, key in ipairs({"discordant note", "resonance", "radiant hymn", "choir of light", "dirge", "funeral march", "soothing verse", "grand verse", "rally", "quickstep",
	"silencing chord", "encore", "crescendo"}) do
	bardKeys["bard/" .. key] = true
end

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(bardKeys[key] and (kind == "damage" or kind == "healing")) then
		local glyph = Glyphs.get(cid, key)
		if(glyph and glyph.ensemble) then
			value = value * (1 + glyph.ensemble.percent / 100 * math.min(glyph.ensemble.max, Bard.companions(cid)))
		end

		if(kind == "damage" and glyph and glyph.cadence) then
			value = value * (1 + glyph.cadence.percent / 100 * Bard.tempo(cid))
		end

		if(kind == "damage" and glyph and glyph.accompany and #Bard.songs(cid) > 0) then
			value = value * (1 + glyph.accompany.percent / 100)
		end
	end

	return value
end

local function node(slot, id, icon, name, tier, cost, en, pt, apply, extra)
	local n = {slot = slot, id = id, icon = icon, name = name, tier = tier, cost = cost, description = en, descriptionPt = pt, apply = apply}
	for field, value in pairs(extra or {}) do
		n[field] = value
	end

	return n
end

local function branch(letter, slot, id, icon, name, en, pt, apply, keystone)
	return node(slot, id, icon, name, 4, keystone and 100 or 40, en, pt, apply, {glyph = letter, keystone = keystone or nil})
end

-- helpers for the apply functions: they always REPLACE tables (the glyph tables are shared by every player)
local function mult(t, factor) t.damage = (t.damage or 1) * factor end
local function heals(t, factor) t.healing = (t.healing or 1) * factor end
local function add(t, field, value) t[field] = (t[field] or 0) + value end
local function lengthen(t) t.lengthen = (t.lengthen or 1) + 0.25 end

local function stun(t, chance, ms)
	t.stunAll = {chance = math.max(t.stunAll and t.stunAll.chance or 0, chance), ms = math.max(t.stunAll and t.stunAll.ms or 0, ms)}
end

local function slowAll(t, percent, seconds)
	t.slowAll = {percent = math.max(t.slowAll and t.slowAll.percent or 0, percent), duration = math.max(t.slowAll and t.slowAll.duration or 0, seconds * 1000)}
end

local function aegis(t, percent, seconds)
	t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + percent, duration = seconds * 1000}
end

local function partyWard(t, percent, seconds)
	t.partyWard = {percent = (t.partyWard and t.partyWard.percent or 0) + percent, duration = math.max(t.partyWard and t.partyWard.duration or 0, seconds * 1000)}
end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "flame", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.", function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.heal(slot, name)
	return node(slot, "heal", "drop", name, 1, 10, "+8% healing per rank.", "+8% de cura por rank.", function(t, rank) heals(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.thrift(slot, name)
	return node(slot, "thrift", "shield", name, 1, 15, "25% of the mana cost of the spell comes back.", "25% da mana gasta na magia volta.", function(t) add(t, "thrift", 25) end)
end

function g.sede(slot, name)
	return node(slot, "sede", "drop", name, 1, 15, "You recover 1.5% of your maximum health for each enemy hit (up to 3).", "Voce recupera 1,5% da sua vida maxima por inimigo atingido (ate 3).",
		function(t) t.sede = {percent = 1.5, targets = 3} end)
end

function g.manaHit(slot, name)
	return node(slot, "manahit", "star", name, 1, 15, "You recover 1% of your maximum mana for each enemy hit (up to 3).", "Voce recupera 1% da sua mana maxima por inimigo atingido (ate 3).",
		function(t) t.manaHit = {percent = 1, targets = 3} end)
end

function g.selfMend(slot, name, percent, tier)
	return node(slot, "selfmend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", percent) end)
end

function g.purge(slot, name)
	return node(slot, "purge", "star", name, 1, 15, "The spell cleans your harmful conditions when you cast it.", "A magia limpa suas condicoes nocivas ao ser usada.", function(t) t.purge = true end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The effects of the spell last 25% longer.", "Os efeitos da magia duram 25% mais.", function(t) lengthen(t) end)
end

-- Tempo and the songs
function g.tempoGain(slot, name, tier)
	local points = tier == 2 and 2 or 1
	return node(slot, "tempogain", "burst", name, tier or 1, tier == 2 and 30 or 15, "With a song playing, the spell gives " .. points .. " more point" .. (points > 1 and "s" or "") .. " of Tempo.",
		"Com uma cancao tocando, a magia da " .. points .. " ponto" .. (points > 1 and "s" or "") .. " de Tempo a mais.", function(t) add(t, "tempoGain", points) end)
end

function g.cadence(slot, name)
	return node(slot, "cadence", "burst", name, 2, 30, "+2% damage for each point of Tempo you have (on top of the 3% of the Tempo).", "+2% de dano por ponto de Tempo que voce tiver (alem dos 3% do Tempo).",
		function(t) t.cadence = {percent = 2} end)
end

function g.accompany(slot, name)
	return node(slot, "accompany", "star", name, 2, 30, "+8% damage while a song plays.", "+8% de dano enquanto uma cancao tocar.", function(t) t.accompany = {percent = 8} end)
end

function g.ensemble(slot, name)
	return node(slot, "ensemble", "spread", name, 2, 30, "+4% damage and healing for each other ally within the radius of your songs (up to 5).", "+4% de dano e cura por outro aliado no raio das suas cancoes (ate 5).",
		function(t) t.ensemble = {percent = 4, max = 5} end)
end

function g.breaker(slot, name)
	return node(slot, "breaker", "skull", name, 2, 30, "+30% damage against a target with 30% health or less.", "+30% de dano em alvo com 30% de vida ou menos.", function(t) t.breaker = {below = 30, damage = 1.3} end)
end

function g.slain(slot, name)
	return node(slot, "slain", "skull", name, 2, 30, "Each kill with the spell (up to 3) gives back 3% of your maximum mana and heals you 3% of your maximum health.",
		"Cada morte com a magia (ate 3) devolve 3% da sua mana maxima e cura 3% da sua vida maxima.", function(t) t.slain = {mana = 3, heal = 3} end)
end

function g.stun(slot, name)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a 20% chance to be stopped for 1 second (not bosses).", "Cada inimigo atingido tem 20% de chance de ficar parado por 1 segundo (nao vale para bosses).",
		function(t) stun(t, 20, 1000) end)
end

-- the ensemble
function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.", function(t) aegis(t, percent, seconds) end)
end

function g.partyMend(slot, name, percent)
	return node(slot, "partymend", "drop", name, 2, 30, "You and the allies within the radius of your songs recover " .. percent .. "% of their health when you cast it.",
		"Voce e os aliados no raio das suas cancoes recuperam " .. percent .. "% da vida ao usar a magia.", function(t) add(t, "partyMend", percent) end)
end

function g.partyWard(slot, name, percent, seconds)
	return node(slot, "partyward", "shield", name, 2, 30, "You and the allies within the radius of your songs take " .. percent .. "% less damage from every element for " .. seconds .. " seconds.",
		"Voce e os aliados no raio das suas cancoes recebem " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos.", function(t) partyWard(t, percent, seconds) end)
end

function g.partyHaste(slot, name, seconds)
	return node(slot, "partyhaste", "wing", name, 2, 30, "You and the allies within the radius of your songs gain haste for " .. seconds .. " seconds.",
		"Voce e os aliados no raio das suas cancoes ganham haste por " .. seconds .. " segundos.", function(t) t.partyHaste = math.max(t.partyHaste or 0, seconds * 1000) end)
end

function g.partyMana(slot, name, percent)
	return node(slot, "partymana", "star", name, 2, 30, "You and the allies within the radius of your songs recover " .. percent .. "% of their maximum mana when you cast it.",
		"Voce e os aliados no raio das suas cancoes recuperam " .. percent .. "% da mana maxima ao usar a magia.", function(t) add(t, "partyMana", percent) end)
end

-- =============================================================== SPELLS ========================================================================

-- --- 1. Discordant Note (spam verse) ----------------------------------------------------------------------------------------------------------
-- glyph A Piercing Note (pierce), glyph B Tempo Note (tempo)
SpellTree.define("bard/discordant note", {
	g.edge(1, "Sharp Note"), g.thrift(2, "Thrifty Note"), g.sede(3, "Note Siphon"),
	g.cadence(4, "Rising Note"), g.accompany(5, "Accompanied Note"), g.breaker(6, "Finishing Note"),

	branch("A", 7, "piercemore", "spread", "Wider Pierce", "The chance of hitting a second enemy is 15% bigger.", "A chance de atingir um segundo inimigo e 15% maior.", function(t) t.pierce = {chance = t.pierce.chance + 15, mult = t.pierce.mult} end),
	branch("A", 8, "piercehard", "flame", "Harder Pierce", "The second enemy takes 20% more of the damage.", "O segundo inimigo leva 20% a mais do dano.", function(t) t.pierce = {chance = t.pierce.chance, mult = t.pierce.mult + 0.2} end),
	branch("A", 9, "arpeggio", "star", "Arpeggio", "The chance is 20% bigger and the second enemy takes 20% more of the damage.", "A chance e 20% maior e o segundo inimigo leva 20% a mais do dano.",
		function(t) t.pierce = {chance = t.pierce.chance + 20, mult = t.pierce.mult + 0.2} end, true),

	branch("B", 10, "tempomore", "burst", "Deeper Tempo", "The note gives 1 more point of Tempo.", "A nota da 1 ponto de Tempo a mais.", function(t) t.tempo = {points = t.tempo.points + 1} end),
	branch("B", 11, "tempocap", "wing", "Longer Measure", "You can have 2 more points of Tempo while casting it.", "Voce pode ter 2 pontos de Tempo a mais ao usar a magia.", function(t) add(t, "tempoMax", 2) end),
	branch("B", 12, "metronome", "star", "Metronome", "The note gives 1 more point of Tempo and you can have 2 more points.", "A nota da 1 ponto de Tempo a mais e voce pode ter 2 pontos a mais.",
		function(t) t.tempo = {points = t.tempo.points + 1} add(t, "tempoMax", 2) end, true)
}, {icon = "burst"})

-- --- 2. Resonance -----------------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Chord (wide), glyph B Shockwave (shock)
SpellTree.define("bard/resonance", {
	g.edge(1, "Loud Wave"), g.thrift(2, "Thrifty Wave"), g.sede(3, "Wave Siphon"),
	g.cadence(4, "Rising Wave"), g.accompany(5, "Accompanied Wave"), g.stun(6, "Stunning Wave"),

	branch("A", 7, "widedmg", "flame", "Louder Chord", "The wave deals 10% more damage.", "A onda causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "wideslow", "push", "Binding Chord", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "wall", "star", "Wall of Sound", "The wave deals 15% more damage and each enemy has a 20% chance to be stopped for 1 second.", "A onda causa 15% a mais de dano e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) mult(t, 1.15) stun(t, 20, 1000) end, true),

	branch("B", 10, "shockdmg", "flame", "Harder Shock", "The wave deals 10% more damage.", "A onda causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 11, "shocktempo", "burst", "Resonant Shock", "With a song playing, the wave gives 1 point of Tempo.", "Com uma cancao tocando, a onda da 1 ponto de Tempo.", function(t) add(t, "tempoGain", 1) end),
	branch("B", 12, "quake", "star", "Sonic Quake", "The wave deals 15% more damage and gives 1 more point of Tempo.", "A onda causa 15% a mais de dano e da 1 ponto de Tempo a mais.",
		function(t) mult(t, 1.15) add(t, "tempoGain", 1) end, true)
}, {icon = "spread"})

-- --- 3. Radiant Hymn --------------------------------------------------------------------------------------------------------------------------
-- glyph A Healing Hymn (mend), glyph B Twin Hymn (twin)
SpellTree.define("bard/radiant hymn", {
	g.edge(1, "Bright Hymn"), g.thrift(2, "Thrifty Hymn"), g.sede(3, "Hymn Siphon"),
	g.cadence(4, "Rising Hymn"), g.accompany(5, "Accompanied Hymn"), g.ensemble(6, "Hymn of the Host"),

	branch("A", 7, "mendmore", "drop", "Deeper Mending", "The ally is healed 15% more of the damage.", "O aliado e curado em 15% a mais do dano.", function(t) t.mend = {percent = t.mend.percent + 15} end),
	branch("A", 8, "mendhymn", "drop", "Warm Hymn", "The hymn deals 10% more damage.", "O hino causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "sanctuary", "star", "Sanctuary Hymn", "The ally is healed 20% more of the damage and you and your allies recover 3% of their health.", "O aliado e curado em 20% a mais do dano e voce e seus aliados recuperam 3% da vida.",
		function(t) t.mend = {percent = t.mend.percent + 20} add(t, "partyMend", 3) end, true),

	branch("B", 10, "twinhard", "flame", "Harder Twin", "The second hymn deals 20% more of the damage.", "O segundo hino causa 20% a mais do dano.", function(t) t.twin = {mult = t.twin.mult + 0.2, delay = t.twin.delay} end),
	branch("B", 11, "twinfast", "wing", "Faster Twin", "The second hymn comes 100 ms earlier.", "O segundo hino vem 100 ms antes.", function(t) t.twin = {mult = t.twin.mult, delay = math.max(150, t.twin.delay - 100)} end),
	branch("B", 12, "canon", "star", "Canon", "The second hymn deals 30% more of the damage and the hymn deals 10% more.", "O segundo hino causa 30% a mais do dano e o hino causa 10% a mais.",
		function(t) t.twin = {mult = t.twin.mult + 0.3, delay = t.twin.delay} mult(t, 1.1) end, true)
}, {icon = "star"})

-- --- 4. Choir of Light ------------------------------------------------------------------------------------------------------------------------
-- glyph A Grand Choir (grand), glyph B Healing Choir (heal)
SpellTree.define("bard/choir of light", {
	g.edge(1, "Bright Choir"), g.thrift(2, "Thrifty Choir"), g.sede(3, "Choir Siphon"),
	g.cadence(4, "Rising Choir"), g.ensemble(5, "Choir of the Host"), g.partyWard(6, "Choir Ward", 8, 6),

	branch("A", 7, "granddmg", "flame", "Louder Choir", "The choir deals 10% more damage.", "O coro causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "grandhaste", "wing", "Rushing Choir", "You and the allies within the radius of your songs gain haste for 3 seconds.", "Voce e os aliados no raio das suas cancoes ganham haste por 3 segundos.", function(t) t.partyHaste = math.max(t.partyHaste or 0, 3000) end),
	branch("A", 9, "cathedral", "star", "Cathedral", "The choir deals 15% more damage and you and your allies take 8% less damage for 6 seconds.", "O coro causa 15% a mais de dano e voce e seus aliados recebem 8% menos dano por 6 segundos.",
		function(t) mult(t, 1.15) partyWard(t, 8, 6) end, true),

	branch("B", 10, "healmore", "drop", "Deeper Choir", "You and the allies are healed 15% more of the damage.", "Voce e os aliados sao curados em 15% a mais do dano.", function(t) t.heal = {percent = t.heal.percent + 15} end),
	branch("B", 11, "healmana", "star", "Flowing Choir", "You and your allies recover 2% of their maximum mana when you cast it.", "Voce e seus aliados recuperam 2% da mana maxima ao usar a magia.", function(t) add(t, "partyMana", 2) end),
	branch("B", 12, "hosanna", "star", "Hosanna", "You and the allies are healed 20% more of the damage and recover 4% of their health.", "Voce e os aliados sao curados em 20% a mais do dano e recuperam 4% da vida.",
		function(t) t.heal = {percent = t.heal.percent + 20} add(t, "partyMend", 4) end, true)
}, {icon = "drop"})

-- --- 5. Dirge ---------------------------------------------------------------------------------------------------------------------------------
-- glyph A Lingering Dirge (linger), glyph B Soul Siphon (siphon)
SpellTree.define("bard/dirge", {
	g.edge(1, "Dark Dirge"), g.thrift(2, "Thrifty Dirge"), g.sede(3, "Dirge Siphon"),
	g.cadence(4, "Rising Dirge"), g.breaker(5, "Finishing Dirge"), g.slain(6, "Dirge of Spoils"),

	branch("A", 7, "lingermore", "skull", "Deeper Lingering", "The lingering damage is 15% of the hit bigger.", "O dano que fica e 15% do golpe maior.", function(t) t.linger = {percent = t.linger.percent + 15, ticks = t.linger.ticks} end),
	branch("A", 8, "lingerlong", "wing", "Longer Lingering", "The lingering damage lasts 1 second longer.", "O dano que fica dura 1 segundo a mais.", function(t) t.linger = {percent = t.linger.percent, ticks = t.linger.ticks + 1} end),
	branch("A", 9, "requiemdirge", "star", "Endless Dirge", "The lingering damage is 20% of the hit bigger and lasts 1 second longer.", "O dano que fica e 20% do golpe maior e dura 1 segundo a mais.",
		function(t) t.linger = {percent = t.linger.percent + 20, ticks = t.linger.ticks + 1} end, true),

	branch("B", 10, "siphonmore", "drop", "Deeper Siphon", "You are healed 10% more of the damage of the hit.", "Voce e curado em 10% a mais do dano do golpe.", function(t) t.siphon = {percent = t.siphon.percent + 10} end),
	branch("B", 11, "siphonmend", "drop", "Soothing Siphon", "You heal 3% of your maximum health when you cast it.", "Voce cura 3% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 3) end),
	branch("B", 12, "soulfeast", "star", "Soul Feast", "You are healed 15% more of the damage and take 10% less damage for 6 seconds.", "Voce e curado em 15% a mais do dano e recebe 10% menos dano por 6 segundos.",
		function(t) t.siphon = {percent = t.siphon.percent + 15} aegis(t, 10, 6) end, true)
}, {icon = "skull"})

-- --- 6. Funeral March -------------------------------------------------------------------------------------------------------------------------
-- glyph A Mournful March (mournful), glyph B Grave Echo (echo)
SpellTree.define("bard/funeral march", {
	g.edge(1, "Dark March"), g.thrift(2, "Thrifty March"), g.sede(3, "March Siphon"),
	g.cadence(4, "Rising March"), g.accompany(5, "Accompanied March"), g.slain(6, "March of Spoils"),

	branch("A", 7, "mournmore", "push", "Heavier Steps", "The slow is 10% bigger.", "A lentidao e 10% maior.", function(t) t.mournful = {percent = math.min(80, t.mournful.percent + 10), duration = t.mournful.duration} end),
	branch("A", 8, "mournlong", "wing", "Longer March", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.", function(t) t.mournful = {percent = t.mournful.percent, duration = t.mournful.duration + 2000} end),
	branch("A", 9, "deathmarch", "star", "Death March", "The slow is 15% bigger for 2 seconds longer and each enemy has a 20% chance to be stopped for 1 second.", "A lentidao e 15% maior por 2 segundos a mais e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.mournful = {percent = math.min(85, t.mournful.percent + 15), duration = t.mournful.duration + 2000} stun(t, 20, 1000) end, true),

	branch("B", 10, "echodmg", "flame", "Louder Echo", "The march deals 10% more damage.", "A marcha causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 11, "echotempo", "burst", "Echoing Tempo", "With a song playing, the march gives 1 point of Tempo.", "Com uma cancao tocando, a marcha da 1 ponto de Tempo.", function(t) add(t, "tempoGain", 1) end),
	branch("B", 12, "graveyard", "star", "Graveyard Echo", "The march deals 15% more damage and gives 1 more point of Tempo.", "A marcha causa 15% a mais de dano e da 1 ponto de Tempo a mais.",
		function(t) mult(t, 1.15) add(t, "tempoGain", 1) end, true)
}, {icon = "meteor"})

-- --- 7. Soothing Verse ------------------------------------------------------------------------------------------------------------------------
-- glyph A Lifeline Verse (lifeline), glyph B Shared Verse (shared)
SpellTree.define("bard/soothing verse", {
	g.heal(1, "Deeper Verse"), g.thrift(2, "Thrifty Verse"), g.purge(3, "Cleansing Verse"),
	g.partyWard(4, "Verse Ward", 8, 6), g.partyMana(5, "Flowing Verse", 2), g.ensemble(6, "Verse of the Host"),

	branch("A", 7, "lifemore", "drop", "Stronger Lifeline", "The heal on a weak target is 15% bigger.", "A cura em alvo fraco e 15% maior.", function(t) t.lifeline = {percent = t.lifeline.percent, heal = t.lifeline.heal + 0.15} end),
	branch("A", 8, "lifewide", "skull", "Wider Lifeline", "The bonus counts on a target below 60% health.", "O bonus vale em alvo abaixo de 60% de vida.", function(t) t.lifeline = {percent = t.lifeline.percent + 10, heal = t.lifeline.heal} end),
	branch("A", 9, "rescue", "star", "Rescue Verse", "The heal on a weak target is 20% bigger and the bonus counts below 70% health.", "A cura em alvo fraco e 20% maior e o bonus vale abaixo de 70% de vida.",
		function(t) t.lifeline = {percent = t.lifeline.percent + 20, heal = t.lifeline.heal + 0.2} end, true),

	branch("B", 10, "sharedmore", "drop", "Deeper Sharing", "You recover 25% more of the heal you give.", "Voce recupera 25% a mais da cura que da.", function(t) t.shared = {self = t.shared.self + 0.25} end),
	branch("B", 11, "sharedheal", "drop", "Warm Sharing", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 12, "duet", "star", "Duet", "You recover 25% more of the heal and you and your allies recover 4% of their health.", "Voce recupera 25% a mais da cura e voce e seus aliados recuperam 4% da vida.",
		function(t) t.shared = {self = t.shared.self + 0.25} add(t, "partyMend", 4) end, true)
}, {icon = "drop"})

-- --- 8. Grand Verse ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Lifeline Grand Verse (lifeline), glyph B Shared Grand Verse (shared)
SpellTree.define("bard/grand verse", {
	g.heal(1, "Deeper Grand Verse"), g.thrift(2, "Thrifty Grand Verse"), g.purge(3, "Cleansing Grand Verse"),
	g.partyWard(4, "Grand Ward", 8, 6), g.partyHaste(5, "Grand Rush", 3), g.ensemble(6, "Grand Verse of the Host"),

	branch("A", 7, "lifemore", "drop", "Stronger Lifeline", "The heal on a weak target is 15% bigger.", "A cura em alvo fraco e 15% maior.", function(t) t.lifeline = {percent = t.lifeline.percent, heal = t.lifeline.heal + 0.15} end),
	branch("A", 8, "lifewide", "skull", "Wider Lifeline", "The bonus counts on a target below 60% health.", "O bonus vale em alvo abaixo de 60% de vida.", function(t) t.lifeline = {percent = t.lifeline.percent + 10, heal = t.lifeline.heal} end),
	branch("A", 9, "rescue", "star", "Rescue Anthem", "The heal on a weak target is 20% bigger and the bonus counts below 70% health.", "A cura em alvo fraco e 20% maior e o bonus vale abaixo de 70% de vida.",
		function(t) t.lifeline = {percent = t.lifeline.percent + 20, heal = t.lifeline.heal + 0.2} end, true),

	branch("B", 10, "sharedmore", "drop", "Deeper Sharing", "You recover 25% more of the heal you give.", "Voce recupera 25% a mais da cura que da.", function(t) t.shared = {self = t.shared.self + 0.25} end),
	branch("B", 11, "sharedheal", "drop", "Warm Sharing", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 12, "anthem", "star", "Anthem", "You recover 25% more of the heal and you and your allies recover 5% of their health.", "Voce recupera 25% a mais da cura e voce e seus aliados recuperam 5% da vida.",
		function(t) t.shared = {self = t.shared.self + 0.25} add(t, "partyMend", 5) end, true)
}, {icon = "drop"})

-- --- 9. Rally ---------------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Rally (long), glyph B Rally Cry (cry)
SpellTree.define("bard/rally", {
	g.thrift(1, "Thrifty Rally"), g.lengthen(2, "Lasting Rally"), g.selfMend(3, "Mending Rally", 4),
	g.partyMend(4, "Rally of Mercy", 5), g.partyHaste(5, "Rushing Rally", 3), g.partyMana(6, "Flowing Rally", 2),

	branch("A", 7, "longmore", "wing", "Longer Shield", "The shield lasts 2 seconds longer.", "O escudo dura 2 segundos a mais.", function(t) t.long = {duration = t.long.duration + 2000} end),
	branch("A", 8, "longguard", "shield", "Thicker Shield", "The shield blocks 5% more damage.", "O escudo bloqueia 5% a mais de dano.", function(t) add(t, "rallyGuard", 5) end),
	branch("A", 9, "bulwark", "star", "Bulwark", "The shield lasts 3 seconds longer and blocks 5% more damage.", "O escudo dura 3 segundos a mais e bloqueia 5% a mais de dano.",
		function(t) t.long = {duration = t.long.duration + 3000} add(t, "rallyGuard", 5) end, true),

	branch("B", 10, "cryguard", "shield", "Louder Cry", "The shield blocks 5% more damage.", "O escudo bloqueia 5% a mais de dano.", function(t) add(t, "rallyGuard", 5) end),
	branch("B", 11, "crymend", "drop", "Healing Cry", "You and your allies recover 4% of their health when you cast it.", "Voce e seus aliados recuperam 4% da vida ao usar a magia.", function(t) add(t, "partyMend", 4) end),
	branch("B", 12, "battlehymn", "star", "Battle Hymn", "The shield blocks 8% more damage and you and your allies recover 3% of their maximum mana.", "O escudo bloqueia 8% a mais de dano e voce e seus aliados recuperam 3% da mana maxima.",
		function(t) add(t, "rallyGuard", 8) add(t, "partyMana", 3) end, true)
}, {icon = "shield"})

-- --- 10. Quickstep ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Step (long), glyph B Gust (gust)
SpellTree.define("bard/quickstep", {
	g.thrift(1, "Thrifty Step"), g.lengthen(2, "Lasting Step"), g.purge(3, "Cleansing Step"),
	g.partyMend(4, "Step of Mercy", 5), g.partyWard(5, "Step Ward", 8, 6), g.partyMana(6, "Flowing Step", 2),

	branch("A", 7, "steplong", "wing", "Longer Step", "The haste lasts 2 seconds longer.", "O haste dura 2 segundos a mais.", function(t) t.long = {duration = t.long.duration + 2000} end),
	branch("A", 8, "stepmend", "drop", "Mending Step", "You and your allies recover 4% of their health when you cast it.", "Voce e seus aliados recuperam 4% da vida ao usar a magia.", function(t) add(t, "partyMend", 4) end),
	branch("A", 9, "marathon", "star", "Marathon", "The haste lasts 3 seconds longer and you and your allies take 8% less damage for 6 seconds.", "O haste dura 3 segundos a mais e voce e seus aliados recebem 8% menos dano por 6 segundos.",
		function(t) t.long = {duration = t.long.duration + 3000} partyWard(t, 8, 6) end, true),

	branch("B", 10, "gustmend", "drop", "Mending Gust", "You and your allies recover 4% of their health when you cast it.", "Voce e seus aliados recuperam 4% da vida ao usar a magia.", function(t) add(t, "partyMend", 4) end),
	branch("B", 11, "gustlong", "wing", "Lasting Gust", "The haste lasts 25% longer.", "O haste dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "tailwind", "star", "Tailwind", "You and your allies take 10% less damage for 6 seconds and the haste lasts 25% longer.", "Voce e seus aliados recebem 10% menos dano por 6 segundos e o haste dura 25% mais.",
		function(t) partyWard(t, 10, 6) lengthen(t) end, true)
}, {icon = "wing"})

-- --- 11. Silencing Chord ----------------------------------------------------------------------------------------------------------------------
-- glyph A Lingering Chord (linger), glyph B Heavy Chord (heavy)
SpellTree.define("bard/silencing chord", {
	g.thrift(1, "Thrifty Chord"), g.manaHit(2, "Chord Sip"), g.selfMend(3, "Mending Chord", 4),
	g.tempoGain(4, "Rising Chord", 2), g.aegis(5, "Chord Aegis", 10, 6), g.partyMana(6, "Flowing Chord", 2),

	branch("A", 7, "chordlong", "wing", "Longer Chord", "The chord lasts 2 seconds longer.", "O acorde dura 2 segundos a mais.", function(t) t.linger = {duration = t.linger.duration + 2000} end),
	branch("A", 8, "chordmend", "drop", "Soothing Chord", "You heal 5% of your maximum health when you cast it.", "Voce cura 5% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 5) end),
	branch("A", 9, "dissonance", "star", "Eternal Dissonance", "The chord lasts 3 seconds longer and you take 10% less damage for 6 seconds.", "O acorde dura 3 segundos a mais e voce recebe 10% menos dano por 6 segundos.",
		function(t) t.linger = {duration = t.linger.duration + 3000} aegis(t, 10, 6) end, true),

	branch("B", 10, "heavymore", "push", "Heavier Chord", "A monster is 10% more slowed.", "Um monstro fica 10% mais lento.", function(t) t.heavy = {range = t.heavy.range, percent = math.min(90, t.heavy.percent + 10)} end),
	branch("B", 11, "heavystun", "crack", "Jarring Chord", "The target has a 25% chance to be stopped for 1 second (not bosses).", "O alvo tem 25% de chance de ficar parado por 1 segundo (nao vale para bosses).", function(t) stun(t, 25, 1000) end),
	branch("B", 12, "deafening", "star", "Deafening Chord", "A monster is 15% more slowed and has a 30% chance to be stopped for 1.5 seconds.", "Um monstro fica 15% mais lento e tem 30% de chance de ficar parado por 1,5 segundo.",
		function(t) t.heavy = {range = t.heavy.range, percent = math.min(90, t.heavy.percent + 15)} stun(t, 30, 1500) end, true)
}, {icon = "crack"})

-- --- 12. Encore -------------------------------------------------------------------------------------------------------------------------------
-- glyph A Strong Encore (strong), glyph B Double Encore (double)
SpellTree.define("bard/encore", {
	g.thrift(1, "Thrifty Encore"), g.tempoGain(2, "Lingering Applause", 1), g.selfMend(3, "Mending Encore", 4),
	node(4, "replayplus", "burst", "Rousing Encore", 2, 30, "The repeat has 15% more of the effect.", "A repeticao tem 15% a mais do efeito.", function(t) add(t, "replayPlus", 15) end),
	g.aegis(5, "Encore Aegis", 10, 6), g.partyMana(6, "Flowing Encore", 2),

	branch("A", 7, "strongmore", "burst", "Stronger Repeat", "The repeat has 10% more of the effect.", "A repeticao tem 10% a mais do efeito.", function(t) t.strong = {mult = t.strong.mult + 0.1} end),
	branch("A", 8, "strongmend", "drop", "Soothing Repeat", "You heal 5% of your maximum health when you cast it.", "Voce cura 5% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 5) end),
	branch("A", 9, "standing", "star", "Standing Ovation", "The repeat has 10% more of the effect and 10% more again.", "A repeticao tem 10% a mais do efeito e mais 10%.",
		function(t) t.strong = {mult = t.strong.mult + 0.1} add(t, "replayPlus", 10) end, true),

	branch("B", 10, "doublemore", "burst", "Stronger Echoes", "Each repeat has 10% more of the effect.", "Cada repeticao tem 10% a mais do efeito.", function(t) t.double = {mult = t.double.mult + 0.1, delay = t.double.delay} end),
	branch("B", 11, "doublefast", "wing", "Faster Echoes", "The second repeat comes 150 ms earlier.", "A segunda repeticao vem 150 ms antes.", function(t) t.double = {mult = t.double.mult, delay = math.max(200, t.double.delay - 150)} end),
	branch("B", 12, "reprise", "star", "Reprise", "Each repeat has 15% more of the effect and 10% more again.", "Cada repeticao tem 15% a mais do efeito e mais 10%.",
		function(t) t.double = {mult = t.double.mult + 0.15, delay = t.double.delay} add(t, "replayPlus", 10) end, true)
}, {icon = "burst"})

-- --- 13. Crescendo (ultimate) -----------------------------------------------------------------------------------------------------------------
-- glyph A Grand Finale (grand), glyph B Echoing Finale (echo)
SpellTree.define("bard/crescendo", {
	g.edge(1, "Bright Finale"), g.thrift(2, "Thrifty Finale"), g.sede(3, "Finale Siphon"),
	node(4, "finale", "burst", "Rising Finale", 2, 30, "Each point of Tempo adds 5% more damage (25% in total per point).", "Cada ponto de Tempo soma 5% a mais de dano (25% no total por ponto).", function(t) add(t, "finale", 5) end),
	g.ensemble(5, "Finale of the Host"), g.slain(6, "Finale of Spoils"),

	branch("A", 7, "grandmore", "flame", "Louder Finale", "The finale deals and heals 10% more.", "O final causa e cura 10% a mais.", function(t) t.grand = {mult = t.grand.mult + 0.1} end),
	branch("A", 8, "grandslow", "push", "Binding Finale", "The enemies hit are slowed by 25% for 3 seconds.", "Os inimigos atingidos ficam 25% mais lentos por 3 segundos.", function(t) slowAll(t, 0.25, 3) end),
	branch("A", 9, "symphony", "star", "Symphony", "The finale deals and heals 15% more and each enemy has a 20% chance to be stopped for 1 second.", "O final causa e cura 15% a mais e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.grand = {mult = t.grand.mult + 0.15} stun(t, 20, 1000) end, true),

	branch("B", 10, "echokeep", "wing", "Lingering Echo", "15% more of your Tempo stays after the finale.", "15% a mais do seu Tempo permanece depois do final.", function(t) t.echo = {keep = math.min(1, t.echo.keep + 0.15)} end),
	branch("B", 11, "echomend", "drop", "Healing Echo", "You and your allies recover 4% of their health when you cast it.", "Voce e seus aliados recuperam 4% da vida ao usar a magia.", function(t) add(t, "partyMend", 4) end),
	branch("B", 12, "encorefinale", "star", "Eternal Echo", "25% more of your Tempo stays and you and your allies recover 5% of their health.", "25% a mais do seu Tempo permanece e voce e seus aliados recuperam 5% da vida.",
		function(t) t.echo = {keep = math.min(1, t.echo.keep + 0.25)} add(t, "partyMend", 5) end, true)
}, {icon = "star"})
