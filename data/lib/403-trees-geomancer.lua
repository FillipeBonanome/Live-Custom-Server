-- Skill trees of the 21 Geomancer spells (keys "geomancer/<script>"; the Colossus shares them). Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Geomancer different: the tank mage. GEM (half of the damage in the element of the gem), CRYSTALS (they hold longer),
-- being UNMOVED (damage while your health is high), HELD enemies (slowed, stunned, rooted), being BESIEGED, armor and mana. The nodes write the
-- GENERIC fields described in data/lib/378-geomancer.lua ("Tree: generic fields"): Geomancer.hit uses the multiplier, every spell calls
-- Geomancer.cast / Geomancer.strike.
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"edge", "gemmed", "steady", "held", "besieged", "crumble", "shred", "slowAll", "stunAll", "aegis", "plating", "mend",
	"lengthen", "crystalLife", "thrift", "manaHit", "slain",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"crush", "cracked", "bastion", "living", "deep", "purify", "grand", "volatile", "stunning", "shelter", "shatter", "feed", "epicenter",
	"sluggish", "festering", "amplify", "soothing", "bind", "fortified", "explosive", "titanic", "shockwave", "storm", "ward", "cataclysm",
	"gravity", "lean", "crushing", "twin", "heavy", "daze", "wide", "bulwark", "quake"}) do
	SpellTree.knownFields[name] = true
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
local function mult(t, factor) t.edge = (t.edge or 1) * factor end
local function add(t, field, value) t[field] = (t[field] or 0) + value end
local function lengthen(t) t.lengthen = (t.lengthen or 1) + 0.25 end

local function shred(t, percent, seconds)
	local old = t.shred
	t.shred = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, seconds * 1000)}
end

local function stun(t, chance, ms)
	t.stunAll = {chance = math.max(t.stunAll and t.stunAll.chance or 0, chance), ms = math.max(t.stunAll and t.stunAll.ms or 0, ms)}
end

local function aegis(t, percent, seconds)
	local old = t.aegis
	t.aegis = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, seconds * 1000)}
end

local function plating(t, armor, defense, seconds)
	local old = t.plating
	t.plating = {armor = (old and old.armor or 0) + armor, defense = (old and old.defense or 0) + defense, duration = math.max(old and old.duration or 0, seconds * 1000)}
end

local function crumble(t, percent, ticks)
	local old = t.crumble
	t.crumble = {percent = (old and old.percent or 0) + percent, ticks = math.max(old and old.ticks or 0, ticks)}
end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "sword", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.",
		function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.gemmed(slot, name)
	return node(slot, "gemmed", "star", name, 1, 15, "+15% damage while a gem is in your ammo slot.", "+15% de dano enquanto houver uma gema no slot de municao.",
		function(t) t.gemmed = 1.15 end)
end

function g.thrift(slot, name)
	return node(slot, "thrift", "shield", name, 1, 15, "25% of the mana cost of the spell comes back.", "25% da mana gasta na magia volta.", function(t) add(t, "thrift", 25) end)
end

function g.siphon(slot, name)
	return node(slot, "siphon", "drop", name, 1, 15, "You recover 1% of your maximum mana for each enemy hit (up to 3).",
		"Voce recupera 1% da sua mana maxima por inimigo atingido (ate 3).", function(t) t.manaHit = {percent = 1, targets = 3} end)
end

function g.crumble(slot, name)
	return node(slot, "crumble", "crack", name, 1, 15, "The enemies hit keep taking 15% of the damage of the spell each second, for 4 seconds.",
		"Os inimigos atingidos continuam recebendo 15% do dano da magia por segundo, por 4 segundos.", function(t) crumble(t, 15, 4) end)
end

function g.shred(slot, name, tier)
	local percent, seconds = tier == 1 and 8 or 10, tier == 1 and 6 or 8
	return node(slot, "shred", "crack", name, tier, tier == 1 and 15 or 30,
		"The monsters hit lose " .. percent .. "% resistance to every element for " .. seconds .. " seconds.",
		"Os monstros atingidos perdem " .. percent .. "% de resistencia a todo elemento por " .. seconds .. " segundos.", function(t) shred(t, percent, seconds) end)
end

function g.slow(slot, name, percent, seconds)
	return node(slot, "slow", "crack", name, 1, 15, "The enemies hit are slowed by " .. math.floor(percent * 100) .. "% for " .. seconds .. " seconds.",
		"Os inimigos atingidos ficam " .. math.floor(percent * 100) .. "% mais lentos por " .. seconds .. " segundos.",
		function(t) t.slowAll = {percent = percent, duration = seconds * 1000} end)
end

function g.stun(slot, name, chance, ms)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a " .. chance .. "% chance to be stunned for " .. (ms / 1000) .. " second" .. (ms > 1000 and "s" or "") .. ".",
		"Cada inimigo atingido tem " .. chance .. "% de chance de ficar atordoado por " .. (ms / 1000) .. " segundo" .. (ms > 1000 and "s" or "") .. ".", function(t) stun(t, chance, ms) end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The buffs of the spell last 25% longer.", "Os buffs da magia duram 25% mais.", function(t) lengthen(t) end)
end

function g.crystal(slot, name)
	return node(slot, "dense", "meteor", name, 1, 15, "The crystals of the spell hold 30% longer.", "Os cristais da magia duram 30% mais.", function(t) t.crystalLife = (t.crystalLife or 1) + 0.3 end)
end

function g.mend(slot, name, percent, tier, id)
	return node(slot, id or "mend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "mend", percent) end)
end

function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.", function(t) aegis(t, percent, seconds) end)
end

function g.plating(slot, name, armor, defense, seconds, tier, id)
	return node(slot, id or "plating", "shield", name, tier, tier == 1 and 15 or 30, "+" .. armor .. " armor and +" .. defense .. " defense for " .. seconds .. " seconds after the cast.",
		"+" .. armor .. " de armor e +" .. defense .. " de defense por " .. seconds .. " segundos depois de usar.", function(t) plating(t, armor, defense, seconds) end)
end

function g.steady(slot, name)
	return node(slot, "steady", "cross", name, 2, 30, "+25% damage while your health is above 70%.", "+25% de dano enquanto sua vida estiver acima de 70%.",
		function(t) t.steady = {above = 70, damage = 1.25} end)
end

function g.held(slot, name)
	return node(slot, "held", "mark", name, 2, 30, "+25% damage against a target that is slowed, stunned or rooted.", "+25% de dano em alvo lento, atordoado ou preso.",
		function(t) t.held = 1.25 end)
end

function g.besieged(slot, name)
	return node(slot, "besieged", "spread", name, 2, 30, "+5% damage for each enemy within 3 sqm of you (up to 5).", "+5% de dano por inimigo a ate 3 sqm de voce (ate 5).",
		function(t) t.besieged = {percent = 5, max = 5} end)
end

function g.slain(slot, name)
	return node(slot, "slain", "burst", name, 2, 30, "Each kill with the spell heals you 4% of your maximum health and gives back 3% of your maximum mana.",
		"Cada morte com a magia cura 4% da sua vida maxima e devolve 3% da sua mana maxima.", function(t) t.slain = {mana = 3, heal = 4} end)
end

-- --- 1. Stone Strike (basic attack) ---------------------------------------------------------------------------------------------------------
-- glyph A Crushing Stone (crush), glyph B Cracked Armor (cracked)
SpellTree.define("geomancer/stone strike", {
	g.edge(1, "Hard Knocks"), g.gemmed(2, "Gem Strike"), g.thrift(3, "Frugal Stone"),
	g.held(4, "Pin and Pound"), g.steady(5, "Unmoved"), g.slain(6, "Spoils of Stone"),

	branch("A", 7, "crushmore", "sword", "Heavier Stone", "The strike deals 15% more damage.", "O golpe causa 15% a mais de dano.",
		function(t) t.crush = {damage = t.crush.damage + 0.15} end),
	branch("A", 8, "grinding", "crack", "Grinding Stone", "The target keeps taking 20% of the damage each second, for 4 seconds.", "O alvo continua recebendo 20% do dano por segundo, por 4 segundos.",
		function(t) crumble(t, 20, 4) end),
	branch("A", 9, "avalanche", "star", "Avalanche", "The strike deals 35% more damage and has a 20% chance to stun for 1 second.", "O golpe causa 35% a mais de dano e tem 20% de chance de atordoar por 1 segundo.",
		function(t) t.crush = {damage = t.crush.damage + 0.35} stun(t, 20, 1000) end, true),

	branch("B", 10, "crackdeep", "crack", "Deeper Cracks", "The monster loses 8% more resistance.", "O monstro perde 8% a mais de resistencia.",
		function(t) t.cracked = {percent = t.cracked.percent + 8, duration = t.cracked.duration} end),
	branch("B", 11, "cracklong", "wing", "Lasting Cracks", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.",
		function(t) t.cracked = {percent = t.cracked.percent, duration = t.cracked.duration + 4000} end),
	branch("B", 12, "shattered", "star", "Shattered Armor", "The monster loses 12% more resistance for 4 seconds longer.", "O monstro perde 12% a mais de resistencia por 4 segundos a mais.",
		function(t) t.cracked = {percent = t.cracked.percent + 12, duration = t.cracked.duration + 4000} end, true)
}, {icon = "crack"})

-- --- 2. Stone Skin (buff) ---------------------------------------------------------------------------------------------------------------
-- glyph A Bastion Skin (bastion), glyph B Living Stone (living)
SpellTree.define("geomancer/stone skin", {
	g.lengthen(1, "Lasting Skin"), g.thrift(2, "Thrifty Skin"), g.mend(3, "Stone Breath", 5),
	g.aegis(4, "Stone Veil", 8, 6), g.plating(5, "Rock Plates", 6, 4, 10, 2), g.mend(6, "Deep Breath", 8, 2, "mend2"),

	branch("A", 7, "thickplate", "shield", "Thicker Plates", "+4 armor and +3 defense.", "+4 de armor e +3 de defense.",
		function(t) t.bastion = {armor = t.bastion.armor + 4, defense = t.bastion.defense + 3, physical = t.bastion.physical, element = t.bastion.element} end),
	branch("A", 8, "hardshell", "shield", "Hard Shell", "10% less physical damage more.", "Mais 10% de reducao de dano fisico.",
		function(t) t.bastion = {armor = t.bastion.armor, defense = t.bastion.defense, physical = t.bastion.physical + 10, element = t.bastion.element} end),
	branch("A", 9, "mountainhide", "star", "Mountain Hide", "20% less damage of the element of the gem more and +6 armor.", "Mais 20% de reducao de dano do elemento da gema e +6 de armor.",
		function(t) t.bastion = {armor = t.bastion.armor + 6, defense = t.bastion.defense, physical = t.bastion.physical, element = t.bastion.element + 20} end, true),

	branch("B", 10, "richer", "drop", "Richer Stone", "You recover 0.5% more of your maximum health per second.", "Voce recupera 0,5% a mais da sua vida maxima por segundo.",
		function(t) t.living = {percent = t.living.percent + 0.5} end),
	branch("B", 11, "livinglong", "wing", "Lasting Stone", "The skin lasts 25% longer.", "A pele dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "livingmountain", "star", "Living Mountain", "You recover 1% more of your maximum health per second and heal 8% when you cast it.", "Voce recupera 1% a mais da vida por segundo e cura 8% ao usar.",
		function(t) t.living = {percent = t.living.percent + 1} add(t, "mend", 8) end, true)
}, {icon = "shield"})

-- --- 3. Earthen Mend --------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Mend (deep), glyph B Purifying Stone (purify)
SpellTree.define("geomancer/earthen mend", {
	g.thrift(1, "Calm Mind"), g.plating(2, "Rock Armor", 4, 3, 8, 1), g.lengthen(3, "Lingering Mend"),
	g.aegis(4, "Stone Ward", 10, 5), g.mend(5, "Overflow", 8, 2), g.plating(6, "Bulwark Plates", 8, 6, 12, 2, "plates2"),

	branch("A", 7, "deeper", "drop", "Deeper Mend", "The heal is 20% bigger.", "A cura e 20% maior.", function(t) t.deep = {heal = t.deep.heal + 0.2} end),
	branch("A", 8, "frugalmend", "shield", "Frugal Mend", "25% more of the mana cost comes back.", "Mais 25% da mana gasta volta.", function(t) add(t, "thrift", 25) end),
	branch("A", 9, "mercy", "star", "Mountain's Mercy", "The heal is 50% bigger.", "A cura e 50% maior.", function(t) t.deep = {heal = t.deep.heal + 0.5} end, true),

	branch("B", 10, "purer", "shield", "Purer Stone", "The purifying stone blocks 5% more damage.", "A pedra purificadora bloqueia 5% a mais de dano.",
		function(t) t.purify = {percent = t.purify.percent + 5, duration = t.purify.duration} end),
	branch("B", 11, "purelong", "wing", "Lasting Purity", "The purifying stone lasts 3 seconds longer.", "A pedra purificadora dura 3 segundos a mais.",
		function(t) t.purify = {percent = t.purify.percent, duration = t.purify.duration + 3000} end),
	branch("B", 12, "cleansing", "star", "Cleansing Stone", "The purifying stone blocks 10% more damage and you gain +8 armor and +6 defense for 10 seconds.", "A pedra purificadora bloqueia 10% a mais de dano e voce ganha +8 de armor e +6 de defense por 10 segundos.",
		function(t) t.purify = {percent = t.purify.percent + 10, duration = t.purify.duration} plating(t, 8, 6, 10) end, true)
}, {icon = "drop"})

-- --- 4. Crystal Wall ----------------------------------------------------------------------------------------------------------------------
-- glyph A Grand Wall (grand), glyph B Volatile Wall (volatile)
SpellTree.define("geomancer/crystal wall", {
	g.edge(1, "Sharp Crystals"), g.crystal(2, "Dense Crystals"), g.thrift(3, "Thrifty Wall"),
	g.stun(4, "Rising Shock", 35, 1000), g.shred(5, "Fractured Light", 2), g.besieged(6, "Walled In"),

	branch("A", 7, "longerwall", "wing", "Longer Hold", "The wall holds 4 seconds longer.", "A parede dura 4 segundos a mais.",
		function(t) t.grand = {length = t.grand.length, duration = t.grand.duration + 4000} end),
	branch("A", 8, "thickcrystal", "meteor", "Thick Crystals", "The crystals hold 30% longer.", "Os cristais duram 30% mais.", function(t) t.crystalLife = (t.crystalLife or 1) + 0.3 end),
	branch("A", 9, "greatwall", "star", "Great Wall of Stone", "The wall has 2 more crystals and holds 4 seconds longer.", "A parede tem 2 cristais a mais e dura 4 segundos a mais.",
		function(t) t.grand = {length = t.grand.length + 2, duration = t.grand.duration + 4000} end, true),

	branch("B", 10, "unstable", "burst", "Unstable Crystals", "The explosions deal 40% more damage.", "As explosoes causam 40% a mais de dano.",
		function(t) t.volatile = {damage = {t.volatile.damage[1] + 0.15, t.volatile.damage[2] + 0.2}} end),
	branch("B", 11, "keenwall", "sword", "Keen Edges", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "chain", "star", "Chain Detonation", "The explosions deal 70% more damage and the spell deals 10% more.", "As explosoes causam 70% a mais de dano e a magia causa 10% a mais.",
		function(t) t.volatile = {damage = {t.volatile.damage[1] + 0.3, t.volatile.damage[2] + 0.4}} mult(t, 1.1) end, true)
}, {icon = "meteor"})

-- --- 5. Crystal Pillar ------------------------------------------------------------------------------------------------------------------
-- glyph A Stunning Lane (stunning), glyph B Shelter Lane (shelter)
SpellTree.define("geomancer/crystal pillar", {
	g.edge(1, "Sharp Pillars"), g.crystal(2, "Dense Pillars"), g.thrift(3, "Thrifty Lane"),
	g.stun(4, "Pillar Shock", 35, 1000), g.shred(5, "Fractured Light", 2), g.aegis(6, "Lane Guard", 8, 6),

	branch("A", 7, "longstun", "push", "Longer Stun", "The stun lasts 0.5 second longer.", "O atordoamento dura 0,5 segundo a mais.",
		function(t) t.stunning = {length = t.stunning.length, stun = t.stunning.stun + 500} end),
	branch("A", 8, "heavypillar", "sword", "Heavy Pillars", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("A", 9, "doom", "star", "Pillars of Doom", "The lane has 2 more crystals and the stun lasts 1 second longer.", "O corredor tem 2 cristais a mais e o atordoamento dura 1 segundo a mais.",
		function(t) t.stunning = {length = t.stunning.length + 2, stun = t.stunning.stun + 1000} end, true),

	branch("B", 10, "thickershelter", "shield", "Thicker Shelter", "The shelter blocks 8% more damage.", "O abrigo bloqueia 8% a mais de dano.",
		function(t) t.shelter = {percent = t.shelter.percent + 8} end),
	branch("B", 11, "holdlane", "meteor", "Holding Lane", "The crystals hold 30% longer.", "Os cristais duram 30% mais.", function(t) t.crystalLife = (t.crystalLife or 1) + 0.3 end),
	branch("B", 12, "sanctuary", "star", "Sanctuary Lane", "The shelter blocks 12% more damage and you heal 8% of your maximum health.", "O abrigo bloqueia 12% a mais de dano e voce cura 8% da sua vida maxima.",
		function(t) t.shelter = {percent = t.shelter.percent + 12} add(t, "mend", 8) end, true)
}, {icon = "meteor"})

-- --- 6. Stone Roar ----------------------------------------------------------------------------------------------------------------------
-- glyph A Shattering Roar (shatter), glyph B Feeding Roar (feed)
SpellTree.define("geomancer/stone roar", {
	g.edge(1, "Deep Voice"), g.shred(2, "Cracking Voice", 1), g.thrift(3, "Thrifty Roar"),
	g.aegis(4, "Roaring Ward", 10, 6), g.mend(5, "Taunt Heal", 8, 2), g.besieged(6, "Surrounded Titan"),

	branch("A", 7, "moreshatter", "crack", "Wider Cracks", "The monsters lose 10% more resistance.", "Os monstros perdem 10% a mais de resistencia.",
		function(t) t.shatter = {percent = t.shatter.percent + 10, duration = t.shatter.duration} end),
	branch("A", 8, "longshatter", "wing", "Lasting Shatter", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.",
		function(t) t.shatter = {percent = t.shatter.percent, duration = t.shatter.duration + 4000} end),
	branch("A", 9, "earthrend", "star", "Earthrending Roar", "The monsters lose 15% more resistance and each enemy has a 30% chance to be stunned for 1.5 seconds.", "Os monstros perdem 15% a mais de resistencia e cada inimigo tem 30% de chance de ficar atordoado por 1,5 segundo.",
		function(t) t.shatter = {percent = t.shatter.percent + 15, duration = t.shatter.duration} stun(t, 30, 1500) end, true),

	branch("B", 10, "moreheal", "drop", "Hungry Roar", "You recover 1% more per monster challenged.", "Voce recupera 1% a mais por monstro provocado.",
		function(t) t.feed = {percent = t.feed.percent + 1, max = t.feed.max} end),
	branch("B", 11, "morecap", "spread", "Wide Hunger", "The heal counts up to 5 more monsters.", "A cura conta ate 5 monstros a mais.",
		function(t) t.feed = {percent = t.feed.percent, max = t.feed.max + 5} end),
	branch("B", 12, "feast", "star", "Feast of Stone", "You recover 2% more per monster challenged and take 10% less damage for 6 seconds.", "Voce recupera 2% a mais por monstro provocado e recebe 10% menos dano por 6 segundos.",
		function(t) t.feed = {percent = t.feed.percent + 2, max = t.feed.max} aegis(t, 10, 6) end, true)
}, {icon = "star"})

-- --- 7. Tremor Wave -----------------------------------------------------------------------------------------------------------------------
-- glyph A Epicenter (epicenter), glyph B Sluggish Wave (sluggish)
SpellTree.define("geomancer/tremor wave", {
	g.edge(1, "Heavy Tremor"), g.gemmed(2, "Gem Wave"), g.crumble(3, "Aftershocks"),
	g.held(4, "Pinned Prey"), g.besieged(5, "Besieged"), g.steady(6, "Unmoved"),

	branch("A", 7, "epimore", "sword", "Stronger Center", "The center line deals 30% more.", "A linha do centro causa 30% a mais.",
		function(t) t.epicenter = {bonus = t.epicenter.bonus + 0.3} end),
	branch("A", 8, "epishred", "crack", "Broken Ground", "The monsters hit lose 8% resistance for 6 seconds.", "Os monstros atingidos perdem 8% de resistencia por 6 segundos.",
		function(t) shred(t, 8, 6) end),
	branch("A", 9, "faultline", "star", "Fault Line", "The center line deals 60% more and each enemy has a 30% chance to be stunned for 1 second.", "A linha do centro causa 60% a mais e cada inimigo tem 30% de chance de ficar atordoado por 1 segundo.",
		function(t) t.epicenter = {bonus = t.epicenter.bonus + 0.6} stun(t, 30, 1000) end, true),

	branch("B", 10, "stickier", "crack", "Stickier Ground", "The slow is 20% stronger.", "A lentidao e 20% mais forte.",
		function(t) t.sluggish = {percent = t.sluggish.percent + 0.2, duration = t.sluggish.duration} end),
	branch("B", 11, "slowlong", "wing", "Lasting Mud", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.",
		function(t) t.sluggish = {percent = t.sluggish.percent, duration = t.sluggish.duration + 2000} end),
	branch("B", 12, "quagmire", "star", "Quagmire", "The slow is 40% stronger and the enemies keep taking 20% of the damage per second, for 4 seconds.", "A lentidao e 40% mais forte e os inimigos continuam recebendo 20% do dano por segundo, por 4 segundos.",
		function(t) t.sluggish = {percent = t.sluggish.percent + 0.4, duration = t.sluggish.duration} crumble(t, 20, 4) end, true)
}, {icon = "spread"})

-- --- 8. Fissure ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Festering Fissure (festering), glyph B Deep Fissure (deep)
SpellTree.define("geomancer/fissure", {
	g.edge(1, "Deep Cracks"), g.crumble(2, "Grinding Earth"), g.siphon(3, "Deep Sip"),
	g.stun(4, "Fault Snap", 25, 1000), g.steady(5, "Unmoved"), g.held(6, "Pinned Prey"),

	branch("A", 7, "festermore", "drop", "Deeper Rot", "The damage over time is 15% stronger.", "O dano ao longo do tempo e 15% mais forte.",
		function(t) t.festering = {percent = t.festering.percent + 15, ticks = t.festering.ticks, interval = t.festering.interval} end),
	branch("A", 8, "festerlong", "wing", "Lingering Rot", "The damage over time lasts 2 hits more.", "O dano ao longo do tempo dura 2 golpes a mais.",
		function(t) t.festering = {percent = t.festering.percent, ticks = t.festering.ticks + 2, interval = t.festering.interval} end),
	branch("A", 9, "rotting", "star", "Rotting Earth", "The damage over time is 30% stronger and lasts 2 hits more.", "O dano ao longo do tempo e 30% mais forte e dura 2 golpes a mais.",
		function(t) t.festering = {percent = t.festering.percent + 30, ticks = t.festering.ticks + 2, interval = t.festering.interval} end, true),

	branch("B", 10, "longercrack", "wing", "Longer Cracks", "The cracks are 2 tiles longer.", "As rachaduras tem 2 tiles a mais.",
		function(t) t.deep = {walks = t.deep.walks, steps = t.deep.steps + 2} end),
	branch("B", 11, "morecracks", "spread", "More Cracks", "1 more crack.", "Mais 1 rachadura.",
		function(t) t.deep = {walks = {t.deep.walks[1] + 1, t.deep.walks[2] + 1}, steps = t.deep.steps} end),
	branch("B", 12, "worldsplit", "star", "Worldsplitter", "2 more cracks, 3 tiles longer, and +10% damage.", "Mais 2 rachaduras, 3 tiles mais longas, e +10% de dano.",
		function(t) t.deep = {walks = {t.deep.walks[1] + 2, t.deep.walks[2] + 2}, steps = t.deep.steps + 3} mult(t, 1.1) end, true)
}, {icon = "crack"})

-- --- 9. Gem Resonance (buff) ----------------------------------------------------------------------------------------------------------
-- glyph A Amplified Resonance (amplify), glyph B Soothing Resonance (soothing)
SpellTree.define("geomancer/gem resonance", {
	g.lengthen(1, "Lasting Hum"), g.thrift(2, "Thrifty Gem"), g.mend(3, "Gem Breath", 5),
	g.aegis(4, "Gem Ward", 10, 6), g.plating(5, "Gem Plates", 6, 4, 10, 2), g.gemmed(6, "Gem Attuned"),

	branch("A", 7, "ampmore", "star", "Louder Hum", "The amplification is 10% bigger.", "A amplificacao e 10% maior.",
		function(t) t.amplify = {amp = t.amplify.amp + 10, duration = t.amplify.duration} end),
	branch("A", 8, "amplong", "wing", "Lasting Amp", "The amplification lasts 6 seconds longer.", "A amplificacao dura 6 segundos a mais.",
		function(t) t.amplify = {amp = t.amplify.amp, duration = t.amplify.duration + 6000} end),
	branch("A", 9, "prismamp", "star", "Prismatic Amplifier", "The amplification is 20% bigger and lasts 6 seconds longer.", "A amplificacao e 20% maior e dura 6 segundos a mais.",
		function(t) t.amplify = {amp = t.amplify.amp + 20, duration = t.amplify.duration + 6000} end, true),

	branch("B", 10, "moreticks", "drop", "Longer Song", "3 more heals.", "Mais 3 curas.",
		function(t) t.soothing = {ticks = t.soothing.ticks + 3, heal = t.soothing.heal} end),
	branch("B", 11, "biggerheal", "drop", "Fuller Song", "Each heal is 30% bigger.", "Cada cura e 30% maior.",
		function(t) t.soothing = {ticks = t.soothing.ticks, heal = t.soothing.heal + 0.3} end),
	branch("B", 12, "wellspring", "star", "Wellspring", "4 more heals, each one 50% bigger.", "Mais 4 curas, cada uma 50% maior.",
		function(t) t.soothing = {ticks = t.soothing.ticks + 4, heal = t.soothing.heal + 0.5} end, true)
}, {icon = "star"})

-- --- 10. Crystal Storm ------------------------------------------------------------------------------------------------------------------
-- glyph A Shattering Storm (shatter), glyph B Binding Storm (bind)
SpellTree.define("geomancer/crystal storm", {
	g.edge(1, "Sharp Storm"), g.crystal(2, "Dense Storm"), g.siphon(3, "Storm Sip"),
	g.stun(4, "Storm Shock", 25, 1000), g.shred(5, "Prismatic Dust", 2), g.besieged(6, "Eye of the Storm"),

	branch("A", 7, "blastmore", "burst", "Bigger Eruptions", "The eruptions deal 20% more damage.", "As erupcoes causam 20% a mais de dano.",
		function(t) t.shatter = {damage = t.shatter.damage + 0.2, blast = t.shatter.blast} end),
	branch("A", 8, "sharpstorm", "sword", "Keen Shards", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "cataclysmic", "star", "Cataclysmic Crystals", "The eruptions deal 30% more damage and reach 1 tile further.", "As erupcoes causam 30% a mais de dano e alcancam 1 tile a mais.",
		function(t) t.shatter = {damage = t.shatter.damage + 0.3, blast = t.shatter.blast + 1} end, true),

	branch("B", 10, "bindmore", "push", "Longer Bind", "The stun lasts 0.5 second longer.", "O atordoamento dura 0,5 segundo a mais.",
		function(t) t.bind = {ms = t.bind.ms + 500} end),
	branch("B", 11, "binddust", "crack", "Grinding Bind", "The enemies hit keep taking 15% of the damage per second, for 4 seconds.", "Os inimigos atingidos continuam recebendo 15% do dano por segundo, por 4 segundos.",
		function(t) crumble(t, 15, 4) end),
	branch("B", 12, "prison", "star", "Crystal Prison", "The stun lasts 1 second longer and the monsters lose 10% resistance for 6 seconds.", "O atordoamento dura 1 segundo a mais e os monstros perdem 10% de resistencia por 6 segundos.",
		function(t) t.bind = {ms = t.bind.ms + 1000} shred(t, 10, 6) end, true)
}, {icon = "meteor"})

-- --- 11. Crystal Bulwark -----------------------------------------------------------------------------------------------------------------
-- glyph A Fortified Bulwark (fortified), glyph B Explosive Bulwark (explosive)
SpellTree.define("geomancer/crystal bulwark", {
	g.lengthen(1, "Lasting Bulwark"), g.crystal(2, "Dense Bulwark"), g.thrift(3, "Thrifty Bulwark"),
	g.aegis(4, "Crystal Ward", 8, 8), g.plating(5, "Crystal Plates", 8, 6, 12, 2), g.mend(6, "Crystal Breath", 8, 2),

	branch("A", 7, "fortmore", "shield", "Thicker Crystals", "The bulwark blocks 8% more damage.", "O bulwark bloqueia 8% a mais de dano.",
		function(t) t.fortified = {percent = t.fortified.percent + 8} end),
	branch("A", 8, "fortlong", "wing", "Lasting Citadel", "The bulwark lasts 25% longer.", "O bulwark dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "citadel", "star", "Citadel", "The bulwark blocks 12% more damage and you heal 10% of your maximum health.", "O bulwark bloqueia 12% a mais de dano e voce cura 10% da sua vida maxima.",
		function(t) t.fortified = {percent = t.fortified.percent + 12} add(t, "mend", 10) end, true),

	branch("B", 10, "boommore", "burst", "Bigger Blasts", "The explosions deal 30% more damage.", "As explosoes causam 30% a mais de dano.",
		function(t) t.explosive = {damage = t.explosive.damage + 0.3, radius = t.explosive.radius} end),
	branch("B", 11, "boomedge", "sword", "Keen Shards", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "volcanic", "star", "Volcanic Bulwark", "The explosions deal 60% more damage and reach 1 tile further.", "As explosoes causam 60% a mais de dano e alcancam 1 tile a mais.",
		function(t) t.explosive = {damage = t.explosive.damage + 0.6, radius = t.explosive.radius + 1} end, true)
}, {icon = "shield"})

-- --- 12. Seismic Slam ---------------------------------------------------------------------------------------------------------------------
-- glyph A Titanic Slam (titanic), glyph B Shockwave Slam (shockwave)
SpellTree.define("geomancer/seismic slam", {
	g.edge(1, "Heavy Slam"), g.gemmed(2, "Gem Slam"), g.thrift(3, "Thrifty Slam"),
	g.held(4, "Pinned Prey"), g.steady(5, "Unmoved"), g.besieged(6, "Besieged"),

	branch("A", 7, "titmore", "sword", "Heavier Blow", "The blow deals 15% more damage.", "O golpe causa 15% a mais de dano.",
		function(t) t.titanic = {damage = t.titanic.damage + 0.15, rooted = t.titanic.rooted} end),
	branch("A", 8, "titrooted", "mark", "Rooted Prey", "The bonus against a rooted target is 30% bigger.", "O bonus contra alvo preso e 30% maior.",
		function(t) t.titanic = {damage = t.titanic.damage, rooted = t.titanic.rooted + 0.3} end),
	branch("A", 9, "worldbreaker", "star", "Worldbreaker", "The blow deals 35% more damage and the rooted bonus is 50% bigger.", "O golpe causa 35% a mais de dano e o bonus contra alvo preso e 50% maior.",
		function(t) t.titanic = {damage = t.titanic.damage + 0.35, rooted = t.titanic.rooted + 0.5} end, true),

	branch("B", 10, "shockmore", "burst", "Wider Shock", "The enemies next to the target take 20% more.", "Os inimigos ao lado do alvo recebem 20% a mais.",
		function(t) t.shockwave = {damage = t.shockwave.damage + 0.2, stun = t.shockwave.stun} end),
	branch("B", 11, "shocklong", "push", "Longer Shock", "The stun lasts 0.5 second longer.", "O atordoamento dura 0,5 segundo a mais.",
		function(t) t.shockwave = {damage = t.shockwave.damage, stun = t.shockwave.stun + 500} end),
	branch("B", 12, "seismicwave", "star", "Seismic Wave", "The enemies next to the target take 40% more, are stunned 1 second longer and lose 10% resistance for 6 seconds.", "Os inimigos ao lado do alvo recebem 40% a mais, ficam atordoados 1 segundo a mais e perdem 10% de resistencia por 6 segundos.",
		function(t) t.shockwave = {damage = t.shockwave.damage + 0.4, stun = t.shockwave.stun + 1000} shred(t, 10, 6) end, true)
}, {icon = "crack"})

-- --- 13. Titan's Resonance (buff) --------------------------------------------------------------------------------------------------------
-- glyph A Storm of Stone (storm), glyph B Healing Stone (ward)
SpellTree.define("geomancer/titan resonance", {
	g.lengthen(1, "Lasting Titan"), g.thrift(2, "Thrifty Titan"), g.mend(3, "Titan Breath", 5),
	g.aegis(4, "Titan Ward", 10, 8), g.plating(5, "Titan Plates", 8, 6, 12, 2), g.gemmed(6, "Titan Gem"),

	branch("A", 7, "morebolts", "bolt", "More Bolts", "The bolt reaches 1 more enemy.", "O raio atinge mais 1 inimigo.",
		function(t) t.storm = {bounces = t.storm.bounces + 1, share = t.storm.share} end),
	branch("A", 8, "heavybolts", "sword", "Heavier Bolts", "The bolt deals 15% more of the damage of the hit.", "O raio causa 15% a mais do dano do golpe.",
		function(t) t.storm = {bounces = t.storm.bounces, share = t.storm.share + 0.15} end),
	branch("A", 9, "rainstone", "star", "Rain of Stone", "The bolt reaches 2 more enemies and deals 25% more of the damage of the hit.", "O raio atinge mais 2 inimigos e causa 25% a mais do dano do golpe.",
		function(t) t.storm = {bounces = t.storm.bounces + 2, share = t.storm.share + 0.25} end, true),

	branch("B", 10, "wardmore", "shield", "Thicker Ward", "You take 5% less damage more.", "Voce recebe 5% menos dano a mais.",
		function(t) t.ward = {percent = t.ward.percent + 5, heal = t.ward.heal} end),
	branch("B", 11, "healmore", "drop", "Bigger Heals", "Each bolt heals 1% more.", "Cada raio cura 1% a mais.",
		function(t) t.ward = {percent = t.ward.percent, heal = t.ward.heal + 1} end),
	branch("B", 12, "titanheart", "star", "Titan's Heart", "You take 8% less damage more and each bolt heals 2% more.", "Voce recebe 8% menos dano a mais e cada raio cura 2% a mais.",
		function(t) t.ward = {percent = t.ward.percent + 8, heal = t.ward.heal + 2} end, true)
}, {icon = "star"})

-- --- 14. Tectonic Fury ------------------------------------------------------------------------------------------------------------------
-- glyph A Cataclysm (cataclysm), glyph B Gravity Fury (gravity)
SpellTree.define("geomancer/tectonic fury", {
	g.edge(1, "Heavy Fury"), g.gemmed(2, "Gem Fury"), g.crumble(3, "Aftershocks"),
	g.held(4, "Pinned Prey"), g.besieged(5, "Besieged"), g.stun(6, "Ring Shock", 25, 1000),

	branch("A", 7, "catmore", "burst", "Harder Rings", "The rings deal 15% more damage.", "Os aneis causam 15% a mais de dano.",
		function(t) t.cataclysm = {damage = t.cataclysm.damage + 0.15, walks = t.cataclysm.walks} end),
	branch("A", 8, "catwalk", "spread", "More Walks", "Every ring sends 1 more random walk.", "Cada anel solta mais 1 random walk.",
		function(t) t.cataclysm = {damage = t.cataclysm.damage, walks = t.cataclysm.walks + 1} end),
	branch("A", 9, "apocalypse", "star", "Apocalypse of Stone", "The rings deal 30% more damage and every ring sends 1 more random walk.", "Os aneis causam 30% a mais de dano e cada anel solta mais 1 random walk.",
		function(t) t.cataclysm = {damage = t.cataclysm.damage + 0.3, walks = t.cataclysm.walks + 1} end, true),

	branch("B", 10, "gravmore", "crack", "Heavier Gravity", "The slow is 20% stronger.", "A lentidao e 20% mais forte.",
		function(t) t.gravity = {percent = t.gravity.percent + 0.2, duration = t.gravity.duration} end),
	branch("B", 11, "gravlong", "wing", "Lasting Gravity", "The slow lasts 3 seconds longer.", "A lentidao dura 3 segundos a mais.",
		function(t) t.gravity = {percent = t.gravity.percent, duration = t.gravity.duration + 3000} end),
	branch("B", 12, "horizon", "star", "Event Horizon", "The slow is 40% stronger and each enemy has a 25% chance to be stunned for 1.5 seconds.", "A lentidao e 40% mais forte e cada inimigo tem 25% de chance de ficar atordoado por 1,5 segundo.",
		function(t) t.gravity = {percent = t.gravity.percent + 0.4, duration = t.gravity.duration} stun(t, 25, 1500) end, true)
}, {icon = "bolt"})

-- --- 15. Stone Aura ---------------------------------------------------------------------------------------------------------------------
-- glyph A Lean Stone (lean), glyph B Crushing Stone (crushing)
SpellTree.define("geomancer/stone aura", {
	g.edge(1, "Heavy Stones"), g.gemmed(2, "Gem Orbit"), g.plating(3, "Stone Plates", 4, 3, 8, 1),
	g.besieged(4, "Besieged"), g.steady(5, "Unmoved"), g.aegis(6, "Aura Ward", 8, 6),

	branch("A", 7, "leanmore", "shield", "Leaner Stone", "The aura costs 10% less mana per second more.", "A aura custa 10% menos mana por segundo a mais.",
		function(t) t.lean = {percent = t.lean.percent + 10} end),
	branch("A", 8, "leanedge", "sword", "Keen Stones", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "endless", "star", "Endless Stone", "The aura costs 20% less mana per second more.", "A aura custa 20% menos mana por segundo a mais.",
		function(t) t.lean = {percent = t.lean.percent + 20} end, true),

	branch("B", 10, "crushmore", "burst", "Heavier Stacks", "Each stack beyond the first adds 10% more damage.", "Cada stack alem do primeiro soma 10% a mais de dano.",
		function(t) t.crushing = {damage = t.crushing.damage + 0.1} end),
	branch("B", 11, "crushedge", "sword", "Keen Stones", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "weight", "star", "Mountain's Weight", "Each stack beyond the first adds 25% more damage.", "Cada stack alem do primeiro soma 25% a mais de dano.",
		function(t) t.crushing = {damage = t.crushing.damage + 0.25} end, true)
}, {icon = "bolt"})

-- --- 16. Pebble Orbit ---------------------------------------------------------------------------------------------------------------------
-- glyph A Twin Pebbles (twin), glyph B Heavy Pebble (heavy)
SpellTree.define("geomancer/pebble orbit", {
	g.edge(1, "Hard Pebbles"), g.gemmed(2, "Gem Pebbles"), g.plating(3, "Pebble Plates", 4, 3, 8, 1),
	g.besieged(4, "Besieged"), g.steady(5, "Unmoved"), g.held(6, "Pinned Prey"),

	branch("A", 7, "threepebbles", "spread", "Third Pebble", "1 more pebble.", "Mais 1 pedrinha.", function(t) t.twin = {pebbles = t.twin.pebbles + 1} end),
	branch("A", 8, "keenpebbles", "sword", "Keen Pebbles", "+15% damage.", "+15% de dano.", function(t) mult(t, 1.15) end),
	branch("A", 9, "ring", "star", "Ring of Stone", "2 more pebbles.", "Mais 2 pedrinhas.", function(t) t.twin = {pebbles = t.twin.pebbles + 2} end, true),

	branch("B", 10, "heavier", "sword", "Heavier Pebble", "Each hit deals 30% more damage.", "Cada golpe causa 30% a mais de dano.",
		function(t) t.heavy = {damage = t.heavy.damage + 0.3, slow = t.heavy.slow} end),
	branch("B", 11, "stickier", "crack", "Stickier Pebble", "The slow is 20% stronger.", "A lentidao e 20% mais forte.",
		function(t) t.heavy = {damage = t.heavy.damage, slow = t.heavy.slow + 0.2} end),
	branch("B", 12, "boulderguard", "star", "Boulder Guard", "Each hit deals 50% more damage, the slow is 20% stronger and you take 10% less damage for 6 seconds.", "Cada golpe causa 50% a mais de dano, a lentidao e 20% mais forte e voce recebe 10% menos dano por 6 segundos.",
		function(t) t.heavy = {damage = t.heavy.damage + 0.5, slow = t.heavy.slow + 0.2} aegis(t, 10, 6) end, true)
}, {icon = "burst"})

-- --- 17. Gravity Pull ---------------------------------------------------------------------------------------------------------------------
-- glyph A Binding Pull (bind), glyph B Crushing Pull (crush)
SpellTree.define("geomancer/gravity pull", {
	g.edge(1, "Heavy Pull"), g.shred(2, "Stripping Pull", 1), g.siphon(3, "Pull Sip"),
	g.stun(4, "Impact Shock", 35, 1000), g.besieged(5, "Besieged"), g.aegis(6, "Pull Ward", 8, 6),

	branch("A", 7, "bindlong", "push", "Longer Bind", "The stun lasts 0.5 second longer.", "O atordoamento dura 0,5 segundo a mais.",
		function(t) t.bind = {ms = t.bind.ms + 500} end),
	branch("A", 8, "binddust", "crack", "Grinding Pull", "The enemies pulled keep taking 15% of the damage per second, for 4 seconds.", "Os inimigos puxados continuam recebendo 15% do dano por segundo, por 4 segundos.",
		function(t) crumble(t, 15, 4) end),
	branch("A", 9, "well", "star", "Gravity Well", "The stun lasts 1 second longer and the pull deals 20% more damage.", "O atordoamento dura 1 segundo a mais e a puxada causa 20% a mais de dano.",
		function(t) t.bind = {ms = t.bind.ms + 1000} mult(t, 1.2) end, true),

	branch("B", 10, "crushpull", "sword", "Heavier Pull", "The pull deals 40% more damage.", "A puxada causa 40% a mais de dano.",
		function(t) t.crush = {damage = t.crush.damage + 0.4} end),
	branch("B", 11, "crushshred", "crack", "Armor Pull", "The monsters hit lose 8% resistance for 6 seconds.", "Os monstros atingidos perdem 8% de resistencia por 6 segundos.",
		function(t) shred(t, 8, 6) end),
	branch("B", 12, "singularity", "star", "Crushing Singularity", "The pull deals 80% more damage.", "A puxada causa 80% a mais de dano.",
		function(t) t.crush = {damage = t.crush.damage + 0.8} end, true)
}, {icon = "push"})

-- --- 18. Entomb ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Tomb (deep), glyph B Collapsing Tomb (crush)
SpellTree.define("geomancer/entomb", {
	g.thrift(1, "Thrifty Tomb"), g.shred(2, "Tomb Dust", 1), g.siphon(3, "Tomb Sip"),
	g.aegis(4, "Tomb Ward", 10, 6), g.mend(5, "Tomb Breath", 8, 2), g.plating(6, "Tomb Plates", 8, 6, 12, 2),

	branch("A", 7, "deeptomb", "wing", "Longer Tomb", "The monster stays locked 2 seconds longer.", "O monstro fica preso 2 segundos a mais.",
		function(t) t.deep = {duration = t.deep.duration + 2000} end),
	branch("A", 8, "tombshred", "crack", "Rotting Tomb", "The monster loses 10% resistance for 8 seconds.", "O monstro perde 10% de resistencia por 8 segundos.",
		function(t) shred(t, 10, 8) end),
	branch("A", 9, "eternal", "star", "Eternal Tomb", "The monster stays locked 4 seconds longer.", "O monstro fica preso 4 segundos a mais.",
		function(t) t.deep = {duration = t.deep.duration + 4000} end, true),

	branch("B", 10, "collapse", "burst", "Heavier Collapse", "The collapse deals 40% more.", "O desabamento causa 40% a mais.",
		function(t) t.crush = {damage = t.crush.damage + 0.4} end),
	branch("B", 11, "collapseedge", "sword", "Keen Rubble", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "mountainfall", "star", "Mountain's Fall", "The collapse deals 100% more and the monster loses 15% resistance for 6 seconds.", "O desabamento causa 100% a mais e o monstro perde 15% de resistencia por 6 segundos.",
		function(t) t.crush = {damage = t.crush.damage + 1.0} shred(t, 15, 6) end, true)
}, {icon = "crack"})

-- --- 19. Boulder Throw ----------------------------------------------------------------------------------------------------------------
-- glyph A Heavy Boulder (heavy), glyph B Shattering Boulder (shatter)
SpellTree.define("geomancer/boulder throw", {
	g.edge(1, "Hard Boulder"), g.gemmed(2, "Gem Boulder"), g.thrift(3, "Thrifty Throw"),
	g.held(4, "Pinned Prey"), g.steady(5, "Unmoved"), g.slain(6, "Spoils of Stone"),

	branch("A", 7, "heavymore", "sword", "Heavier Boulder", "The boulder deals 15% more damage.", "A pedra causa 15% a mais de dano.",
		function(t) t.heavy = {damage = t.heavy.damage + 0.15} end),
	branch("A", 8, "boulderdust", "crack", "Grinding Boulder", "The target keeps taking 20% of the damage per second, for 4 seconds.", "O alvo continua recebendo 20% do dano por segundo, por 4 segundos.",
		function(t) crumble(t, 20, 4) end),
	branch("A", 9, "meteor", "star", "Meteor Boulder", "The boulder deals 40% more damage and has a 50% chance to stun for 1.5 seconds.", "A pedra causa 40% a mais de dano e tem 50% de chance de atordoar por 1,5 segundo.",
		function(t) t.heavy = {damage = t.heavy.damage + 0.4} stun(t, 50, 1500) end, true),

	branch("B", 10, "shattermore", "crack", "Deeper Shatter", "The monster loses 8% more resistance.", "O monstro perde 8% a mais de resistencia.",
		function(t) t.shatter = {percent = t.shatter.percent + 8, duration = t.shatter.duration} end),
	branch("B", 11, "shatterlong", "wing", "Lasting Shatter", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.",
		function(t) t.shatter = {percent = t.shatter.percent, duration = t.shatter.duration + 4000} end),
	branch("B", 12, "pulverize", "star", "Pulverize", "The monster loses 12% more resistance and the boulder deals 15% more damage.", "O monstro perde 12% a mais de resistencia e a pedra causa 15% a mais de dano.",
		function(t) t.shatter = {percent = t.shatter.percent + 12, duration = t.shatter.duration} mult(t, 1.15) end, true)
}, {icon = "meteor"})

-- --- 20. Rock Barrage ---------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Barrage (wide), glyph B Dazing Barrage (daze)
SpellTree.define("geomancer/rock barrage", {
	g.edge(1, "Hard Rocks"), g.gemmed(2, "Gem Rocks"), g.siphon(3, "Rock Sip"),
	g.stun(4, "Concussion", 25, 1000), g.besieged(5, "Besieged"), g.held(6, "Pinned Prey"),

	branch("A", 7, "widemore", "burst", "Heavier Rocks", "Each hit deals 10% more of the normal damage.", "Cada golpe causa 10% a mais do dano normal.",
		function(t) t.wide = {radius = t.wide.radius, damage = t.wide.damage + 0.1} end),
	branch("A", 8, "wideedge", "sword", "Keen Rocks", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "avalanche", "star", "Avalanche", "Each hit deals 20% more of the normal damage and the monsters lose 10% resistance for 6 seconds.", "Cada golpe causa 20% a mais do dano normal e os monstros perdem 10% de resistencia por 6 segundos.",
		function(t) t.wide = {radius = t.wide.radius, damage = t.wide.damage + 0.2} shred(t, 10, 6) end, true),

	branch("B", 10, "dazemore", "push", "Longer Daze", "The stun lasts 0.5 second longer.", "O atordoamento dura 0,5 segundo a mais.",
		function(t) t.daze = {ms = t.daze.ms + 500} end),
	branch("B", 11, "dazedust", "crack", "Grinding Rocks", "The enemies hit keep taking 15% of the damage per second, for 4 seconds.", "Os inimigos atingidos continuam recebendo 15% do dano por segundo, por 4 segundos.",
		function(t) crumble(t, 15, 4) end),
	branch("B", 12, "concussive", "star", "Concussive Barrage", "The stun lasts 1 second longer and the barrage deals 15% more damage.", "O atordoamento dura 1 segundo a mais e a magia causa 15% a mais de dano.",
		function(t) t.daze = {ms = t.daze.ms + 1000} mult(t, 1.15) end, true)
}, {icon = "meteor"})

-- --- 21. Stone Golem ----------------------------------------------------------------------------------------------------------------------
-- glyph A Bulwark Golem (bulwark), glyph B Quaking Golem (quake)
SpellTree.define("geomancer/stone golem", {
	g.thrift(1, "Thrifty Golem"), g.edge(2, "Hard Fists"), g.plating(3, "Golem Plates", 4, 3, 8, 1),
	g.aegis(4, "Golem Ward", 10, 8), g.mend(5, "Golem Breath", 8, 2), g.steady(6, "Unmoved"),

	branch("A", 7, "vital", "shield", "Vital Stone", "The golem has 20% more health.", "O golem tem 20% a mais de vida.",
		function(t) t.bulwark = {vitality = t.bulwark.vitality + 0.2} end),
	branch("A", 8, "golemward", "shield", "Protected Master", "You take 8% less damage for 8 seconds after the cast.", "Voce recebe 8% menos dano por 8 segundos depois de usar.",
		function(t) aegis(t, 8, 8) end),
	branch("A", 9, "guardian", "star", "Mountain Guardian", "The golem has 50% more health and you heal 10% of your maximum health.", "O golem tem 50% a mais de vida e voce cura 10% da sua vida maxima.",
		function(t) t.bulwark = {vitality = t.bulwark.vitality + 0.5} add(t, "mend", 10) end, true),

	branch("B", 10, "quakemore", "burst", "Harder Slam", "The slam of the golem deals 30% more.", "O golpe do golem causa 30% a mais.",
		function(t) t.quake = {damage = t.quake.damage + 0.3} end),
	branch("B", 11, "quakeedge", "sword", "Keen Fists", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("B", 12, "earthshaker", "star", "Earthshaker", "The slam of the golem deals 60% more.", "O golpe do golem causa 60% a mais.",
		function(t) t.quake = {damage = t.quake.damage + 0.6} end, true)
}, {icon = "bolt"})
