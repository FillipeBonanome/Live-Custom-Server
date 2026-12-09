-- Skill trees of the 11 Monk spells (keys "monk/jab" ... "monk/hundred fists"; the Grandmaster shares them; the three stances have no glyphs, so no trees). Same layout as the others:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Monk different: the COMBO (points, how long they last, how many the finishers keep and how hard they hit), the STANCES (Tiger push, Crane shield, Dragon heal),
-- the rhythm of the strikes and the ki (Inner Focus). The nodes write the GENERIC fields described in data/lib/403-monk.lua; the scripts call Monk.cast / Monk.strike.
-- Dynamic nodes (Glyphs.multiplier is extended below, for the kind "damage"):
--   rhythm = {percent}   +percent% for each Combo point you have
--   poise = {percent}    +percent% while you hold a stance
--   kiBurn = {percent}   +percent% while Inner Focus lasts
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "healing", "rhythm", "poise", "kiBurn", "breaker", "comboBonus", "comboLong", "comboMax", "comboKeep", "comboStart", "finisherPower",
	"pushPlus", "craneShield", "dragonHeal", "thrift", "selfMend", "purge", "aegis", "rush", "lengthen", "focusSkill", "slowAll", "stunAll", "manaHit", "sede", "slain",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"rapid", "breath", "through", "dizzy", "skyward", "juggle", "thunder", "wide", "wind", "hurricane", "deep", "nerve", "still", "stride", "swift", "lasting", "surge",
	"roar", "final", "endless", "rain"}) do
	SpellTree.knownFields[name] = true
end

local monkKeys = {}
for _, key in ipairs({"jab", "cross", "rising uppercut", "palm wave", "whirling kick", "pressure point", "meditation", "flying step", "inner focus", "dragon fist", "hundred fists"}) do
	monkKeys["monk/" .. key] = true
end

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(monkKeys[key] and kind == "damage") then
		local glyph = Glyphs.get(cid, key)
		if(glyph and glyph.rhythm) then
			value = value * (1 + glyph.rhythm.percent / 100 * Monk.combo(cid))
		end

		if(glyph and glyph.poise and Monk.stance(cid)) then
			value = value * (1 + glyph.poise.percent / 100)
		end

		if(glyph and glyph.kiBurn and hasCreatureBuff(cid, "Inner Focus")) then
			value = value * (1 + glyph.kiBurn.percent / 100)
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

local function bonus(t, chance)
	t.comboBonus = {chance = math.min(100, (t.comboBonus and t.comboBonus.chance or 0) + chance)}
end

local function aegis(t, percent, seconds)
	t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + percent, duration = seconds * 1000}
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

-- Combo
function g.flow(slot, name, tier)
	return node(slot, "flow", "burst", name, tier or 1, tier == 2 and 30 or 15, "The spell has a " .. (tier == 2 and 40 or 25) .. "% chance to give 1 extra Combo point.",
		"A magia tem " .. (tier == 2 and 40 or 25) .. "% de chance de dar 1 ponto extra de Combo.", function(t) bonus(t, tier == 2 and 40 or 25) end)
end

function g.comboLong(slot, name, tier)
	return node(slot, "combolong", "wing", name, tier or 1, tier == 2 and 30 or 15, "The Combo lasts 1 second longer when the spell gives a point.", "O Combo dura 1 segundo a mais quando a magia da um ponto.",
		function(t) add(t, "comboLong", 1000) end)
end

function g.comboStart(slot, name)
	return node(slot, "combostart", "burst", name, 2, 30, "You gain 1 Combo point when you cast it.", "Voce ganha 1 ponto de Combo ao usar a magia.", function(t) add(t, "comboStart", 1) end)
end

function g.comboKeep(slot, name)
	return node(slot, "combokeep", "star", name, 2, 30, "The finisher keeps 1 Combo point.", "O finalizador mantem 1 ponto de Combo.", function(t) t.comboKeep = math.max(t.comboKeep or 0, 1) end)
end

function g.finisherPower(slot, name)
	return node(slot, "finisherpower", "flame", name, 2, 30, "Each Combo point adds 5% more damage to the finisher (30% in total per point).", "Cada ponto de Combo soma 5% a mais de dano ao finalizador (30% no total por ponto).",
		function(t) add(t, "finisherPower", 5) end)
end

-- damage
function g.rhythm(slot, name)
	return node(slot, "rhythm", "burst", name, 2, 30, "+3% damage for each Combo point you have.", "+3% de dano por ponto de Combo que voce tiver.", function(t) t.rhythm = {percent = 3} end)
end

function g.poise(slot, name)
	return node(slot, "poise", "star", name, 2, 30, "+8% damage while you hold a stance.", "+8% de dano enquanto voce estiver em uma postura.", function(t) t.poise = {percent = 8} end)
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

function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.", function(t) aegis(t, percent, seconds) end)
end

function g.rush(slot, name)
	return node(slot, "rush", "wing", name, 2, 30, "You gain haste for 4 seconds when you cast it.", "Voce ganha haste por 4 segundos ao usar a magia.", function(t) t.rush = math.max(t.rush or 0, 4000) end)
end

-- =============================================================== SPELLS ========================================================================

-- --- 1. Jab (spam strike) ---------------------------------------------------------------------------------------------------------------------
-- glyph A Rapid Jab (rapid), glyph B Steady Breath (breath)
SpellTree.define("monk/jab", {
	g.edge(1, "Sharp Jab"), g.thrift(2, "Thrifty Jab"), g.flow(3, "Flowing Jab", 1),
	g.rhythm(4, "Rhythmic Jab"), g.breaker(5, "Finishing Jab"), g.comboLong(6, "Lingering Rhythm", 2),

	branch("A", 7, "rapidmore", "burst", "More Jabs", "The chance of the second punch is 15% bigger.", "A chance do segundo soco e 15% maior.", function(t) t.rapid = {chance = t.rapid.chance + 15, mult = t.rapid.mult} end),
	branch("A", 8, "rapidhard", "flame", "Harder Second", "The second punch deals 20% more of the damage.", "O segundo soco causa 20% a mais do dano.", function(t) t.rapid = {chance = t.rapid.chance, mult = t.rapid.mult + 0.2} end),
	branch("A", 9, "barrage", "star", "Barrage", "The chance of the second punch is 20% bigger and it deals 20% more of the damage.", "A chance do segundo soco e 20% maior e ele causa 20% a mais do dano.",
		function(t) t.rapid = {chance = t.rapid.chance + 20, mult = t.rapid.mult + 0.2} end, true),

	branch("B", 10, "breathmore", "star", "Deeper Breath", "20% more of the mana of the spell comes back.", "20% a mais da mana da magia volta.", function(t) t.breath = {percent = math.min(100, t.breath.percent + 20)} end),
	branch("B", 11, "breathsede", "drop", "Mending Breath", "You recover 1.5% of your maximum health for each enemy hit.", "Voce recupera 1,5% da sua vida maxima por inimigo atingido.", function(t) t.sede = {percent = 1.5, targets = 3} end),
	branch("B", 12, "stillwater", "star", "Still Water", "30% more of the mana comes back and the spell has a 25% chance to give 1 extra Combo point.", "30% a mais da mana volta e a magia tem 25% de chance de dar 1 ponto extra de Combo.",
		function(t) t.breath = {percent = math.min(100, t.breath.percent + 30)} bonus(t, 25) end, true)
}, {icon = "burst"})

-- --- 2. Cross ---------------------------------------------------------------------------------------------------------------------------------
-- glyph A Piercing Cross (through), glyph B Dizzying Cross (dizzy)
SpellTree.define("monk/cross", {
	g.edge(1, "Heavy Cross"), g.thrift(2, "Thrifty Cross"), g.sede(3, "Cross Siphon"),
	g.rhythm(4, "Rhythmic Cross"), g.breaker(5, "Finishing Cross"), g.flow(6, "Flowing Cross", 2),

	branch("A", 7, "throughmore", "push", "Deeper Punch", "The enemy behind takes 20% more of the damage.", "O inimigo atras leva 20% a mais do dano.", function(t) t.through = {mult = t.through.mult + 0.2} end),
	branch("A", 8, "throughslow", "crack", "Binding Punch", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "skewer", "star", "Skewering Cross", "The enemy behind takes 30% more of the damage and the cross deals 10% more.", "O inimigo atras leva 30% a mais do dano e o soco causa 10% a mais.",
		function(t) t.through = {mult = t.through.mult + 0.3} mult(t, 1.1) end, true),

	branch("B", 10, "dizzymore", "push", "Deeper Dizzy", "The target is 10% more slowed.", "O alvo fica 10% mais lento.", function(t) t.dizzy = {percent = math.min(80, t.dizzy.percent + 10), duration = t.dizzy.duration} end),
	branch("B", 11, "dizzylong", "wing", "Longer Dizzy", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.", function(t) t.dizzy = {percent = t.dizzy.percent, duration = t.dizzy.duration + 2000} end),
	branch("B", 12, "concussion", "star", "Concussion", "The target is 15% more slowed and has a 20% chance to be stopped for 1 second.", "O alvo fica 15% mais lento e tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.dizzy = {percent = math.min(85, t.dizzy.percent + 15), duration = t.dizzy.duration} stun(t, 20, 1000) end, true)
}, {icon = "sword"})

-- --- 3. Rising Uppercut -----------------------------------------------------------------------------------------------------------------------
-- glyph A Skyward (skyward), glyph B Juggle (juggle)
SpellTree.define("monk/rising uppercut", {
	g.edge(1, "Heavy Uppercut"), g.thrift(2, "Thrifty Uppercut"), g.comboLong(3, "Lasting Rhythm", 1),
	g.rhythm(4, "Rhythmic Uppercut"), g.poise(5, "Poised Uppercut"), g.flow(6, "Flowing Uppercut", 2),

	branch("A", 7, "skymore", "skull", "Higher Reach", "The bonus counts against a target below 50% of its health.", "O bonus vale contra um alvo abaixo de 50% da vida.", function(t) t.skyward = {below = t.skyward.below + 10, mult = t.skyward.mult} end),
	branch("A", 8, "skyhard", "flame", "Harder Rise", "The bonus damage is 20% bigger.", "O bonus de dano e 20% maior.", function(t) t.skyward = {below = t.skyward.below, mult = t.skyward.mult + 0.2} end),
	branch("A", 9, "heavens", "star", "Heaven's Fist", "The bonus counts below 60% of the health and is 25% bigger, and the uppercut deals 10% more.", "O bonus vale abaixo de 60% da vida e e 25% maior, e o soco causa 10% a mais.",
		function(t) t.skyward = {below = t.skyward.below + 20, mult = t.skyward.mult + 0.25} mult(t, 1.1) end, true),

	branch("B", 10, "jugglemore", "push", "Higher Juggle", "The target is 10% more slowed.", "O alvo fica 10% mais lento.", function(t) t.juggle = {percent = math.min(95, t.juggle.percent + 10), duration = t.juggle.duration} end),
	branch("B", 11, "jugglelong", "wing", "Longer Juggle", "The stun lasts 0.5 second longer.", "O atordoamento dura 0,5 segundo a mais.", function(t) t.juggle = {percent = t.juggle.percent, duration = t.juggle.duration + 500} end),
	branch("B", 12, "airtime", "star", "Air Time", "The stun lasts 1 second longer and the uppercut deals 10% more damage.", "O atordoamento dura 1 segundo a mais e o soco causa 10% a mais de dano.",
		function(t) t.juggle = {percent = t.juggle.percent, duration = t.juggle.duration + 1000} mult(t, 1.1) end, true)
}, {icon = "push"})

-- --- 4. Palm Wave -----------------------------------------------------------------------------------------------------------------------------
-- glyph A Thunder Palm (thunder), glyph B Wide Palm (wide)
SpellTree.define("monk/palm wave", {
	g.edge(1, "Heavy Palm"), g.thrift(2, "Thrifty Palm"), g.sede(3, "Palm Siphon"),
	g.rhythm(4, "Rhythmic Palm"), g.poise(5, "Poised Palm"), g.stun(6, "Stunning Palm"),

	branch("A", 7, "thundermore", "bolt", "Louder Thunder", "The wave deals 10% more damage.", "A onda causa 10% a mais de dano.", function(t) t.thunder = {damage = t.thunder.damage + 0.1} end),
	branch("A", 8, "thunderslow", "push", "Binding Thunder", "The enemies hit are slowed by 25% for 3 seconds.", "Os inimigos atingidos ficam 25% mais lentos por 3 segundos.", function(t) slowAll(t, 0.25, 3) end),
	branch("A", 9, "stormpalm", "star", "Storm Palm", "The wave deals 15% more damage and each enemy has a 20% chance to be stopped for 1 second.", "A onda causa 15% a mais de dano e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.thunder = {damage = t.thunder.damage + 0.15} stun(t, 20, 1000) end, true),

	branch("B", 10, "widedmg", "flame", "Heavier Palm", "The wave deals 10% more damage.", "A onda causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 11, "wideslow", "push", "Dragging Palm", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("B", 12, "tidal", "star", "Tidal Palm", "The wave deals 15% more damage and the spell has a 25% chance to give 1 extra Combo point.", "A onda causa 15% a mais de dano e a magia tem 25% de chance de dar 1 ponto extra de Combo.",
		function(t) mult(t, 1.15) bonus(t, 25) end, true)
}, {icon = "spread"})

-- --- 5. Whirling Kick -------------------------------------------------------------------------------------------------------------------------
-- glyph A Spinning Wind (wind), glyph B Hurricane Kick (hurricane)
SpellTree.define("monk/whirling kick", {
	g.edge(1, "Heavy Kick"), g.thrift(2, "Thrifty Kick"), g.sede(3, "Kick Siphon"),
	g.rhythm(4, "Rhythmic Kick"), g.poise(5, "Poised Kick"), g.slain(6, "Kick of Spoils"),

	branch("A", 7, "winddmg", "flame", "Heavier Wind", "The kick deals 10% more damage.", "O chute causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "windslow", "push", "Binding Wind", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "cyclone", "star", "Cyclone", "The kick deals 15% more damage and each enemy has a 20% chance to be stopped for 1 second.", "O chute causa 15% a mais de dano e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) mult(t, 1.15) stun(t, 20, 1000) end, true),

	branch("B", 10, "hurrmore", "flame", "Harder Kicks", "Each kick deals 10% more of the damage.", "Cada chute causa 10% a mais do dano.", function(t) t.hurricane = {hits = t.hurricane.hits, mult = t.hurricane.mult + 0.1, interval = t.hurricane.interval} end),
	branch("B", 11, "hurrfast", "wing", "Faster Kicks", "The kicks come 50 ms closer.", "Os chutes vem 50 ms mais perto.", function(t) t.hurricane = {hits = t.hurricane.hits, mult = t.hurricane.mult, interval = math.max(150, t.hurricane.interval - 50)} end),
	branch("B", 12, "typhoon", "star", "Typhoon Kick", "1 more kick and each kick deals 5% more of the damage.", "1 chute a mais e cada chute causa 5% a mais do dano.",
		function(t) t.hurricane = {hits = t.hurricane.hits + 1, mult = t.hurricane.mult + 0.05, interval = t.hurricane.interval} end, true)
}, {icon = "meteor"})

-- --- 6. Pressure Point ------------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Point (deep), glyph B Nerve Strike (nerve)
SpellTree.define("monk/pressure point", {
	g.edge(1, "Precise Point"), g.thrift(2, "Thrifty Point"), g.flow(3, "Flowing Point", 1),
	g.rhythm(4, "Rhythmic Point"), g.breaker(5, "Finishing Point"), g.slain(6, "Point of Spoils"),

	branch("A", 7, "deeppct", "crack", "Deeper Mark", "The target takes 5% more physical damage.", "O alvo recebe 5% a mais de dano fisico.", function(t) t.deep = {percent = t.deep.percent + 5, duration = t.deep.duration} end),
	branch("A", 8, "deeplong", "wing", "Lasting Mark", "The mark lasts 4 seconds longer.", "A marca dura 4 segundos a mais.", function(t) t.deep = {percent = t.deep.percent, duration = t.deep.duration + 4000} end),
	branch("A", 9, "deathpoint", "star", "Death Point", "The target takes 7% more physical damage for 4 seconds longer.", "O alvo recebe 7% a mais de dano fisico por 4 segundos a mais.",
		function(t) t.deep = {percent = t.deep.percent + 7, duration = t.deep.duration + 4000} end, true),

	branch("B", 10, "nervemore", "push", "Deeper Nerve", "The target is 10% more slowed.", "O alvo fica 10% mais lento.", function(t) t.nerve = {percent = math.min(90, t.nerve.percent + 10), duration = t.nerve.duration} end),
	branch("B", 11, "nervelong", "wing", "Longer Nerve", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.", function(t) t.nerve = {percent = t.nerve.percent, duration = t.nerve.duration + 2000} end),
	branch("B", 12, "paralysis", "star", "Paralysis", "The target is 15% more slowed for 3 seconds longer and has a 20% chance to be stopped for 1 second.", "O alvo fica 15% mais lento por 3 segundos a mais e tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.nerve = {percent = math.min(90, t.nerve.percent + 15), duration = t.nerve.duration + 3000} stun(t, 20, 1000) end, true)
}, {icon = "mark"})

-- --- 7. Meditation ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Breath (deep), glyph B Still Mind (still)
SpellTree.define("monk/meditation", {
	g.heal(1, "Deeper Breath"), g.thrift(2, "Thrifty Breath"), g.purge(3, "Cleansing Breath"),
	g.aegis(4, "Calm Aegis", 10, 6), g.rush(5, "Light Step"), g.comboStart(6, "Centered Mind"),

	branch("A", 7, "deepmore", "drop", "Fuller Breath", "The heal is 15% bigger.", "A cura e 15% maior.", function(t) t.deep = {heal = t.deep.heal + 0.15} end),
	branch("A", 8, "deepmend", "drop", "Instant Calm", "You heal 5% of your maximum health when you cast it.", "Voce cura 5% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 5) end),
	branch("A", 9, "serene", "star", "Serene Body", "The heal is 25% bigger and you take 10% less damage for 6 seconds.", "A cura e 25% maior e voce recebe 10% menos dano por 6 segundos.",
		function(t) t.deep = {heal = t.deep.heal + 0.25} aegis(t, 10, 6) end, true),

	branch("B", 10, "stillmana", "star", "Deeper Stillness", "You recover 3% more of your maximum mana.", "Voce recupera 3% a mais da sua mana maxima.", function(t) t.still = {mana = t.still.mana + 3, cleanse = t.still.cleanse} end),
	branch("B", 11, "stillheal", "drop", "Warm Stillness", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 12, "emptymind", "star", "Empty Mind", "You recover 4% more of your maximum mana and gain 1 more Combo point.", "Voce recupera 4% a mais da sua mana maxima e ganha 1 ponto de Combo a mais.",
		function(t) t.still = {mana = t.still.mana + 4, cleanse = t.still.cleanse} add(t, "comboStart", 1) end, true)
}, {icon = "drop"})

-- --- 8. Flying Step ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Stride (stride), glyph B Swift Landing (swift)
SpellTree.define("monk/flying step", {
	g.thrift(1, "Thrifty Step"), g.selfMend(2, "Mending Step", 4), g.comboLong(3, "Lasting Rhythm", 1),
	g.aegis(4, "Landing Aegis", 10, 6), g.comboStart(5, "Focused Landing"), g.rush(6, "Quickened Step"),

	branch("A", 7, "stridedmg", "burst", "Charged Stride", "You gain 1 more Combo point when you cast it.", "Voce ganha 1 ponto de Combo a mais ao usar a magia.", function(t) add(t, "comboStart", 1) end),
	branch("A", 8, "stridehaste", "wing", "Springing Stride", "You gain haste for 3 seconds when you cast it.", "Voce ganha haste por 3 segundos ao usar a magia.", function(t) t.rush = math.max(t.rush or 0, 3000) end),
	branch("A", 9, "longstep", "star", "Eagle Stride", "You gain 1 more Combo point and take 10% less damage for 6 seconds.", "Voce ganha 1 ponto de Combo a mais e recebe 10% menos dano por 6 segundos.",
		function(t) add(t, "comboStart", 1) aegis(t, 10, 6) end, true),

	branch("B", 10, "swiftmore", "wing", "Longer Landing", "The haste lasts 2 seconds longer.", "A haste dura 2 segundos a mais.", function(t) t.swift = {duration = t.swift.duration + 2000} end),
	branch("B", 11, "swiftmend", "drop", "Mending Landing", "You heal 5% of your maximum health when you cast it.", "Voce cura 5% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 5) end),
	branch("B", 12, "pounce", "star", "Pounce", "The haste lasts 3 seconds longer and you gain 1 more Combo point.", "A haste dura 3 segundos a mais e voce ganha 1 ponto de Combo a mais.",
		function(t) t.swift = {duration = t.swift.duration + 3000} add(t, "comboStart", 1) end, true)
}, {icon = "wing"})

-- --- 9. Inner Focus ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Lasting Focus (lasting), glyph B Ki Surge (surge)
SpellTree.define("monk/inner focus", {
	g.lengthen(1, "Lasting Ki"), g.thrift(2, "Thrifty Focus"), g.selfMend(3, "Mending Focus", 4),
	node(4, "focusskill", "flame", "Deeper Focus", 2, 30, "+10 fist skill more while the focus lasts.", "+10 de fist skill a mais enquanto o foco durar.", function(t) add(t, "focusSkill", 10) end),
	g.aegis(5, "Focus Aegis", 10, 8), g.comboLong(6, "Lasting Rhythm", 2),

	branch("A", 7, "lastmore", "wing", "Longer Focus", "The focus lasts 3 seconds longer.", "O foco dura 3 segundos a mais.", function(t) t.lasting = {duration = t.lasting.duration + 3000} end),
	branch("A", 8, "lastskill", "flame", "Sharper Focus", "+5 fist skill more while the focus lasts.", "+5 de fist skill a mais enquanto o foco durar.", function(t) add(t, "focusSkill", 5) end),
	branch("A", 9, "enlightened", "star", "Enlightenment", "The focus lasts 4 seconds longer and gives +10 fist skill more.", "O foco dura 4 segundos a mais e da +10 de fist skill a mais.",
		function(t) t.lasting = {duration = t.lasting.duration + 4000} add(t, "focusSkill", 10) end, true),

	branch("B", 10, "surgemore", "burst", "Bigger Surge", "You start with 1 more Combo point.", "Voce comeca com 1 ponto de Combo a mais.", function(t) t.surge = {points = t.surge.points + 1} end),
	branch("B", 11, "surgeskill", "flame", "Surging Skill", "+5 fist skill more while the focus lasts.", "+5 de fist skill a mais enquanto o foco durar.", function(t) add(t, "focusSkill", 5) end),
	branch("B", 12, "kiflood", "star", "Flood of Ki", "You start with 1 more Combo point and gain haste for 4 seconds.", "Voce comeca com 1 ponto de Combo a mais e ganha haste por 4 segundos.",
		function(t) t.surge = {points = t.surge.points + 1} t.rush = math.max(t.rush or 0, 4000) end, true)
}, {icon = "flame"})

-- --- 10. Dragon Fist (finisher) ---------------------------------------------------------------------------------------------------------------
-- glyph A Roaring Fist (roar), glyph B Final Blow (final)
SpellTree.define("monk/dragon fist", {
	g.edge(1, "Heavy Dragon"), g.thrift(2, "Thrifty Dragon"), g.sede(3, "Dragon Siphon"),
	g.finisherPower(4, "Dragon Rhythm"), g.comboKeep(5, "Lingering Ki"), g.slain(6, "Dragon's Spoils"),

	branch("A", 7, "roarmore", "spread", "Deeper Roar", "The enemy behind takes 20% more of the damage.", "O inimigo atras leva 20% a mais do dano.", function(t) t.roar = {mult = t.roar.mult + 0.2} end),
	branch("A", 8, "roarslow", "push", "Binding Roar", "The enemies hit are slowed by 30% for 3 seconds.", "Os inimigos atingidos ficam 30% mais lentos por 3 segundos.", function(t) slowAll(t, 0.3, 3) end),
	branch("A", 9, "wyrmroar", "star", "Wyrm's Roar", "The enemy behind takes 30% more of the damage and the punch deals 15% more.", "O inimigo atras leva 30% a mais do dano e o soco causa 15% a mais.",
		function(t) t.roar = {mult = t.roar.mult + 0.3} mult(t, 1.15) end, true),

	branch("B", 10, "finalmore", "skull", "Wider Finish", "The bonus counts below 40% of the health and is 20% bigger.", "O bonus vale abaixo de 40% da vida e e 20% maior.", function(t) t.final = {below = t.final.below + 10, mult = t.final.mult + 0.2} end),
	branch("B", 11, "finalstun", "push", "Crushing Finish", "The target has a 30% chance to be stopped for 1.5 seconds.", "O alvo tem 30% de chance de ficar parado por 1,5 segundo.", function(t) stun(t, 30, 1500) end),
	branch("B", 12, "deathblow", "star", "Death Blow", "The bonus counts below 50% of the health and is 30% bigger, and the punch deals 10% more.", "O bonus vale abaixo de 50% da vida e e 30% maior, e o soco causa 10% a mais.",
		function(t) t.final = {below = t.final.below + 20, mult = t.final.mult + 0.3} mult(t, 1.1) end, true)
}, {icon = "flame"})

-- --- 11. Hundred Fists (ultimate finisher) ----------------------------------------------------------------------------------------------------
-- glyph A Endless Flurry (endless), glyph B Iron Rain (rain)
SpellTree.define("monk/hundred fists", {
	g.edge(1, "Heavy Flurry"), g.thrift(2, "Thrifty Flurry"), g.sede(3, "Flurry Siphon"),
	g.finisherPower(4, "Flurry Rhythm"), g.comboKeep(5, "Lingering Ki"), g.aegis(6, "Flurry Aegis", 10, 6),

	branch("A", 7, "endmore", "burst", "More Punches", "3 more punches, in the same time.", "3 socos a mais, no mesmo tempo.", function(t) t.endless = {hits = t.endless.hits + 3} end),
	branch("A", 8, "enddmg", "flame", "Harder Punches", "Each punch deals 10% more damage.", "Cada soco causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "thousand", "star", "Thousand Fists", "3 more punches and each punch deals 10% more damage.", "3 socos a mais e cada soco causa 10% a mais de dano.",
		function(t) t.endless = {hits = t.endless.hits + 3} mult(t, 1.1) end, true),

	branch("B", 10, "raindmg", "flame", "Heavier Rain", "Each punch deals 10% more damage.", "Cada soco causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 11, "rainslow", "push", "Binding Rain", "The enemies hit are slowed by 25% for 3 seconds.", "Os inimigos atingidos ficam 25% mais lentos por 3 segundos.", function(t) slowAll(t, 0.25, 3) end),
	branch("B", 12, "ironstorm", "star", "Iron Storm", "Each punch deals 15% more damage and each enemy has a 25% chance to be stopped for 1 second.", "Cada soco causa 15% a mais de dano e cada inimigo tem 25% de chance de ficar parado por 1 segundo.",
		function(t) mult(t, 1.15) stun(t, 25, 1000) end, true)
}, {icon = "meteor"})
