-- Skill trees of the 15 Dragon Knight spells (keys "dragonknight/draconic strike" ... "dragonknight/draconic cataclysm"; the Dragon Sovereign shares them). Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Dragon Knight different: the BOND (the status of the element: burn, frost, venom, decay), FURY (builds with hits and blows taken, spent by the Finisher
-- and by the Form), DRAGON FORM, the heals over time and the shield (resistance, reflection). The nodes write the GENERIC fields described in data/lib/403-dragonknight.lua; the
-- scripts call DragonKnight.cast / DragonKnight.strike.
-- Dynamic nodes (Glyphs.multiplier is extended below, for the kind "damage"):
--   furor = {percent}              +percent% for each 10 points of fury
--   dominion = {percent, max}      +percent% for each enemy within 2 sqm of you (up to max enemies)
--   formMight = {percent}          +percent% while you are in Dragon Form
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "healing", "furor", "dominion", "formMight", "exploit", "hunger", "statusAll", "dotPower", "dotLong", "poisonMax", "thrift", "furyGain",
	"regen", "aegis", "rush", "purge", "lengthen", "scaleGuard", "rageFist", "rageBond", "reflectHeal", "shred", "slowAll", "stunAll", "expose", "sede", "slain",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"fang", "maw", "swift", "guard", "wide", "rend", "tower", "wall", "whip", "coil", "leap", "deep", "linger", "tyrant", "cry", "blood", "purify", "spiked", "enduring",
	"furious", "burning", "thick", "quick", "hurricane", "gale", "heart", "soulfang", "storm", "wrath"}) do
	SpellTree.knownFields[name] = true
end

local dragonKeys = {}
for _, key in ipairs({"draconic strike", "dragon mend", "wyrm cleave", "scale bash", "tail sweep", "draconic charge", "dragon breath", "roar", "greater dragon mend",
	"dragon scales", "dragonrage", "dragon hide", "wing gust", "wyrmfang finisher", "draconic cataclysm"}) do
	dragonKeys["dragonknight/" .. key] = true
end

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(dragonKeys[key] and kind == "damage") then
		local glyph = Glyphs.get(cid, key)
		if(glyph and glyph.furor) then
			value = value * (1 + glyph.furor.percent / 100 * math.floor(DragonKnight.fury(cid) / 10))
		end

		if(glyph and glyph.dominion) then
			value = value * (1 + glyph.dominion.percent / 100 * math.min(glyph.dominion.max, DragonKnight.nearby(cid)))
		end

		if(glyph and glyph.formMight and DragonKnight.inForm(cid)) then
			value = value * (1 + glyph.formMight.percent / 100)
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

local function shred(t, percent, seconds)
	local old = t.shred
	t.shred = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, seconds * 1000)}
end

local function stun(t, chance, ms)
	t.stunAll = {chance = math.max(t.stunAll and t.stunAll.chance or 0, chance), ms = math.max(t.stunAll and t.stunAll.ms or 0, ms)}
end

local function slowAll(t, percent, seconds)
	t.slowAll = {percent = math.max(t.slowAll and t.slowAll.percent or 0, percent), duration = math.max(t.slowAll and t.slowAll.duration or 0, seconds * 1000)}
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

function g.furyGain(slot, name, tier)
	local points = tier == 2 and 6 or 4
	return node(slot, "furygain", "burst", name, tier or 1, tier == 2 and 30 or 15, "You gain " .. points .. " fury when you cast it.", "Voce ganha " .. points .. " de furia ao usar a magia.",
		function(t) add(t, "furyGain", points) end)
end

function g.statusAll(slot, name, tier)
	return node(slot, "statusall", "mark", name, tier or 1, tier == 2 and 30 or 15, "Every hit gives 1 extra stack of the status of the bond (with a bond).", "Todo golpe da 1 stack extra do status do vinculo (com um vinculo).",
		function(t) add(t, "statusAll", 1) end)
end

function g.dotPower(slot, name)
	return node(slot, "dotpower", "flame", name, 1, 15, "The status of the bond (burn, venom, decay) deals 20% more damage.", "O status do vinculo (queimadura, veneno, decomposicao) causa 20% a mais de dano.",
		function(t) add(t, "dotPower", 20) end)
end

function g.dotLong(slot, name)
	return node(slot, "dotlong", "wing", name, 2, 30, "The status of the bond (burn, venom, decay) lasts 2 seconds longer.", "O status do vinculo (queimadura, veneno, decomposicao) dura 2 segundos a mais.",
		function(t) add(t, "dotLong", 2) end)
end

function g.shred(slot, name, tier)
	local percent, seconds = tier == 1 and 8 or 10, tier == 1 and 6 or 8
	return node(slot, "shred", "crack", name, tier, tier == 1 and 15 or 30,
		"The monsters hit lose " .. percent .. "% resistance to the element of your bond for " .. seconds .. " seconds.",
		"Os monstros atingidos perdem " .. percent .. "% de resistencia ao elemento do seu vinculo por " .. seconds .. " segundos.", function(t) shred(t, percent, seconds) end)
end

function g.expose(slot, name)
	return node(slot, "expose", "crack", name, 2, 30, "The monsters hit take 8% more damage from every element for 5 seconds.", "Os monstros atingidos recebem 8% a mais de dano de todo elemento por 5 segundos.",
		function(t) t.expose = {percent = (t.expose and t.expose.percent or 0) + 8, duration = 5000} end)
end

function g.sede(slot, name)
	return node(slot, "sede", "drop", name, 1, 15, "You recover 1.5% of your maximum health for each enemy hit (up to 3).", "Voce recupera 1,5% da sua vida maxima por inimigo atingido (ate 3).",
		function(t) t.sede = {percent = 1.5, targets = 3} end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The effects of the spell last 25% longer.", "Os efeitos da magia duram 25% mais.", function(t) lengthen(t) end)
end

function g.purge(slot, name)
	return node(slot, "purge", "star", name, 1, 15, "The spell cleans your harmful conditions when you cast it.", "A magia limpa suas condicoes nocivas ao ser usada.", function(t) t.purge = true end)
end

function g.furor(slot, name)
	return node(slot, "furor", "burst", name, 2, 30, "+1.5% damage for each 10 points of fury you have (up to +15%).", "+1,5% de dano a cada 10 pontos de furia que voce tiver (ate +15%).",
		function(t) t.furor = {percent = 1.5} end)
end

function g.dominion(slot, name)
	return node(slot, "dominion", "spread", name, 2, 30, "+3% damage for each enemy within 2 sqm of you (up to 5).", "+3% de dano por inimigo a ate 2 sqm de voce (ate 5).",
		function(t) t.dominion = {percent = 3, max = 5} end)
end

function g.formMight(slot, name)
	return node(slot, "formmight", "flame", name, 2, 30, "+12% damage while you are in Dragon Form.", "+12% de dano enquanto voce estiver na Forma de Dragao.",
		function(t) t.formMight = {percent = 12} end)
end

function g.exploit(slot, name)
	return node(slot, "exploit", "mark", name, 2, 30, "+8% damage for each status on the target (up to 3).", "+8% de dano por status no alvo (ate 3).", function(t) t.exploit = {percent = 8, max = 3} end)
end

function g.hunger(slot, name)
	return node(slot, "hunger", "skull", name, 2, 30, "+30% damage against a target with 30% health or less.", "+30% de dano em alvo com 30% de vida ou menos.", function(t) t.hunger = {below = 30, damage = 1.3} end)
end

function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.",
		function(t) t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + percent, duration = seconds * 1000} end)
end

function g.rush(slot, name)
	return node(slot, "rush", "wing", name, 2, 30, "You gain haste for 4 seconds when you cast it.", "Voce ganha haste por 4 segundos ao usar a magia.", function(t) t.rush = math.max(t.rush or 0, 4000) end)
end

function g.regen(slot, name)
	return node(slot, "regen", "drop", name, 2, 30, "You heal 6% of your maximum health over 3 seconds when you cast it.", "Voce cura 6% da sua vida maxima ao longo de 3 segundos ao usar a magia.",
		function(t) add(t, "regen", 6) end)
end

function g.slain(slot, name)
	return node(slot, "slain", "skull", name, 2, 30, "Each kill with the spell (up to 3) heals you 3% of your maximum health and gives 5 fury.", "Cada morte com a magia (ate 3) cura 3% da sua vida maxima e da 5 de furia.",
		function(t) t.slain = {heal = 3, fury = 5} end)
end

function g.stun(slot, name)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a 20% chance to be stopped for 1 second.", "Cada inimigo atingido tem 20% de chance de ficar parado por 1 segundo.", function(t) stun(t, 20, 1000) end)
end

-- =============================================================== SPELLS ========================================================================

-- --- 1. Draconic Strike (basic blow) ----------------------------------------------------------------------------------------------------------
-- glyph A Wyrm's Fang (fang), glyph B Hungry Maw (maw)
SpellTree.define("dragonknight/draconic strike", {
	g.edge(1, "Keen Fang"), g.thrift(2, "Thrifty Strike"), g.statusAll(3, "Rending Bond"),
	g.exploit(4, "Bond Hunter"), g.furor(5, "Furious Strike"), g.slain(6, "Dragon's Spoils"),

	branch("A", 7, "fangmore", "sword", "Sharper Fang", "The blow deals 10% more damage.", "O golpe causa 10% a mais de dano.", function(t) t.fang = {damage = t.fang.damage + 0.1, execute = t.fang.execute} end),
	branch("A", 8, "fanghunt", "skull", "Hunting Fang", "The execute starts at 40% health (instead of 30%).", "O golpe de execucao comeca com 40% de vida (em vez de 30%).",
		function(t) t.fang = {damage = t.fang.damage, execute = {percent = t.fang.execute.percent + 10, damage = t.fang.execute.damage}} end),
	branch("A", 9, "wyrmhunger", "star", "Wyrm's Hunger", "The blow deals 15% more damage and the execute deals 20% more.", "O golpe causa 15% a mais de dano e a execucao causa 20% a mais.",
		function(t) t.fang = {damage = t.fang.damage + 0.15, execute = {percent = t.fang.execute.percent, damage = t.fang.execute.damage + 0.2}} end, true),

	branch("B", 10, "mawleech", "drop", "Deeper Maw", "The maw heals you 4% more of the damage.", "A mandibula cura voce em 4% a mais do dano.", function(t) t.maw = {leech = t.maw.leech + 4, fury = t.maw.fury} end),
	branch("B", 11, "mawfury", "burst", "Stoked Maw", "The maw gives 2 more fury.", "A mandibula da 2 de furia a mais.", function(t) t.maw = {leech = t.maw.leech, fury = t.maw.fury + 2} end),
	branch("B", 12, "devour", "star", "Devouring Maw", "The maw heals you 6% more of the damage and gives 3 more fury.", "A mandibula cura voce em 6% a mais do dano e da 3 de furia a mais.",
		function(t) t.maw = {leech = t.maw.leech + 6, fury = t.maw.fury + 3} end, true)
}, {icon = "sword"})

-- --- 2. Dragon Mend ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Swift Scales (swift), glyph B Thick Scales (guard)
SpellTree.define("dragonknight/dragon mend", {
	g.heal(1, "Deeper Mend"), g.thrift(2, "Thrifty Mend"), g.purge(3, "Cleansing Scales"),
	g.aegis(4, "Mending Aegis", 10, 6), g.rush(5, "Quickened Scales"), g.furyGain(6, "Kindled Blood", 2),

	branch("A", 7, "swiftheal", "drop", "Warm Scales", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("A", 8, "swiftrush", "wing", "Swift Wings", "You gain haste for 3 seconds when you cast it.", "Voce ganha haste por 3 segundos ao usar a magia.", function(t) t.rush = math.max(t.rush or 0, 3000) end),
	branch("A", 9, "surge", "star", "Draconic Surge", "The heal comes in 3 ticks and is 15% bigger.", "A cura vem em 3 ticks e e 15% maior.", function(t) t.swift = {ticks = 3} heals(t, 1.15) end, true),

	branch("B", 10, "guardmore", "shield", "Thicker Scales", "You take 5% less physical damage more while the heal lasts.", "Voce recebe 5% menos dano fisico a mais enquanto a cura dura.", function(t) t.guard = {physical = t.guard.physical + 5} end),
	branch("B", 11, "guardheal", "drop", "Warm Plates", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 12, "plated", "star", "Plated Mend", "You take 8% less physical damage more while the heal lasts and 8% less damage from every element for 6 seconds.", "Voce recebe 8% menos dano fisico a mais enquanto a cura dura e 8% menos dano de todo elemento por 6 segundos.",
		function(t) t.guard = {physical = t.guard.physical + 8} t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + 8, duration = 6000} end, true)
}, {icon = "drop"})

-- --- 3. Wyrm Cleave ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Swing (wide), glyph B Rending Edge (rend)
SpellTree.define("dragonknight/wyrm cleave", {
	g.edge(1, "Keen Cleave"), g.shred(2, "Flaying Cleave", 1), g.thrift(3, "Thrifty Cleave"),
	g.dominion(4, "Surrounded Wyrm"), g.exploit(5, "Bond Hunter"), g.stun(6, "Stunning Cleave"),

	branch("A", 7, "swingdmg", "sword", "Heavier Swing", "The sweep deals 10% more damage.", "O golpe causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "swingslow", "push", "Dragging Swing", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "reaping", "star", "Reaping Arc", "The arc reaches 1 more sqm and the sweep deals 15% more damage.", "O arco alcanca 1 sqm a mais e o golpe causa 15% a mais de dano.",
		function(t) t.wide = {radius = t.wide.radius + 1} mult(t, 1.15) end, true),

	branch("B", 10, "rendmore", "mark", "Deeper Rend", "Your target gets 1 more stack of the status of the bond.", "Seu alvo recebe 1 stack a mais do status do vinculo.", function(t) t.rend = {stacks = t.rend.stacks + 1} end),
	branch("B", 11, "rendpower", "flame", "Festering Edge", "The status of the bond deals 20% more damage.", "O status do vinculo causa 20% a mais de dano.", function(t) add(t, "dotPower", 20) end),
	branch("B", 12, "ravaging", "star", "Ravaging Edge", "Your target gets 1 more stack and the status lasts 2 seconds longer.", "Seu alvo recebe 1 stack a mais e o status dura 2 segundos a mais.",
		function(t) t.rend = {stacks = t.rend.stacks + 1} add(t, "dotLong", 2) end, true)
}, {icon = "sword"})

-- --- 4. Scale Bash ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Tower Bash (tower), glyph B Shield Wall (wall)
SpellTree.define("dragonknight/scale bash", {
	g.edge(1, "Heavy Bash"), g.thrift(2, "Thrifty Bash"), g.shred(3, "Cracking Bash", 1),
	g.exploit(4, "Bond Hunter"), g.hunger(5, "Finishing Bash"), g.expose(6, "Breaking Bash"),

	branch("A", 7, "towermore", "shield", "Heavier Tower", "The defense of the shield counts 0.5 more times.", "A defesa do escudo conta 0,5 vez a mais.", function(t) t.tower = {shield = t.tower.shield + 0.5} end),
	branch("A", 8, "towerdmg", "sword", "Crushing Tower", "The bash deals 10% more damage.", "O golpe causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "bastion", "star", "Bastion Bash", "The defense of the shield counts 1 more time and the bash deals 15% more damage.", "A defesa do escudo conta 1 vez a mais e o golpe causa 15% a mais de dano.",
		function(t) t.tower = {shield = t.tower.shield + 1} mult(t, 1.15) end, true),

	branch("B", 10, "wallmore", "shield", "Thicker Wall", "The wall blocks 5% more damage.", "A parede bloqueia 5% a mais de dano.", function(t) t.wall = {percent = t.wall.percent + 5, duration = t.wall.duration} end),
	branch("B", 11, "walllong", "wing", "Longer Wall", "The wall lasts 2 seconds longer.", "A parede dura 2 segundos a mais.", function(t) t.wall = {percent = t.wall.percent, duration = t.wall.duration + 2000} end),
	branch("B", 12, "rampart", "star", "Rampart", "The wall blocks 8% more damage and lasts 3 seconds longer.", "A parede bloqueia 8% a mais de dano e dura 3 segundos a mais.",
		function(t) t.wall = {percent = t.wall.percent + 8, duration = t.wall.duration + 3000} end, true)
}, {icon = "shield"})

-- --- 5. Tail Sweep ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Whiplash (whip), glyph B Coiling Tail (coil)
SpellTree.define("dragonknight/tail sweep", {
	g.edge(1, "Lashing Tail"), g.thrift(2, "Thrifty Tail"), g.sede(3, "Tail Siphon"),
	g.dominion(4, "Surrounded Wyrm"), g.furor(5, "Furious Tail"), g.statusAll(6, "Rending Tail", 2),

	branch("A", 7, "whipdmg", "sword", "Heavier Whip", "The spin deals 10% more damage.", "O giro causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "whipshred", "crack", "Flaying Whip", "The monsters hit lose 8% resistance to the element of your bond for 6 seconds.", "Os monstros atingidos perdem 8% de resistencia ao elemento do seu vinculo por 6 segundos.", function(t) shred(t, 8, 6) end),
	branch("A", 9, "scourge", "star", "Scourge", "The spin reaches 1 more sqm and deals 15% more damage.", "O giro alcanca 1 sqm a mais e causa 15% a mais de dano.", function(t) t.whip = {radius = t.whip.radius + 1} mult(t, 1.15) end, true),

	branch("B", 10, "coilmore", "push", "Tighter Coil", "The enemies hit are 10% more slowed.", "Os inimigos atingidos ficam 10% mais lentos.", function(t) t.coil = {slow = math.min(0.8, t.coil.slow + 0.1), duration = t.coil.duration} end),
	branch("B", 11, "coillong", "wing", "Longer Coil", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.", function(t) t.coil = {slow = t.coil.slow, duration = t.coil.duration + 2000} end),
	branch("B", 12, "constrict", "star", "Constrictor", "The slow is 15% stronger and each enemy has a 20% chance to be stopped for 1 second.", "A lentidao e 15% mais forte e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.coil = {slow = math.min(0.8, t.coil.slow + 0.15), duration = t.coil.duration} stun(t, 20, 1000) end, true)
}, {icon = "spread"})

-- --- 6. Draconic Charge -----------------------------------------------------------------------------------------------------------------------
-- glyph A Long Leap (leap), glyph B Landing Guard (guard)
SpellTree.define("dragonknight/draconic charge", {
	g.edge(1, "Crushing Landing"), g.thrift(2, "Thrifty Charge"), g.furyGain(3, "Charging Fury", 1),
	g.furor(4, "Furious Charge"), g.expose(5, "Shattering Landing"), g.slain(6, "Dragon's Spoils"),

	branch("A", 7, "leapdmg", "sword", "Heavier Landing", "The landing deals 10% more damage.", "O pouso causa 10% a mais de dano.", function(t) t.leap = {range = t.leap.range, damage = t.leap.damage + 0.1} end),
	branch("A", 8, "leaprange", "wing", "Farther Leap", "The leap reaches 1 more sqm.", "O salto alcanca 1 sqm a mais.", function(t) t.leap = {range = t.leap.range + 1, damage = t.leap.damage} end),
	branch("A", 9, "meteor", "star", "Meteor Leap", "The leap reaches 1 more sqm and the landing deals 15% more damage.", "O salto alcanca 1 sqm a mais e o pouso causa 15% a mais de dano.",
		function(t) t.leap = {range = t.leap.range + 1, damage = t.leap.damage + 0.15} end, true),

	branch("B", 10, "gmore", "shield", "Thicker Guard", "The guard blocks 5% more damage.", "A guarda bloqueia 5% a mais de dano.", function(t) t.guard = {percent = t.guard.percent + 5, duration = t.guard.duration, fury = t.guard.fury} end),
	branch("B", 11, "gfury", "burst", "Stoked Landing", "The landing gives 4 more fury.", "O pouso da 4 de furia a mais.", function(t) t.guard = {percent = t.guard.percent, duration = t.guard.duration, fury = t.guard.fury + 4} end),
	branch("B", 12, "warden", "star", "Landing Warden", "The guard blocks 8% more damage, lasts 2 seconds longer and the landing gives 4 more fury.", "A guarda bloqueia 8% a mais de dano, dura 2 segundos a mais e o pouso da 4 de furia a mais.",
		function(t) t.guard = {percent = t.guard.percent + 8, duration = t.guard.duration + 2000, fury = t.guard.fury + 4} end, true)
}, {icon = "wing"})

-- --- 7. Dragon Breath -------------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Breath (deep), glyph B Lingering Breath (linger)
SpellTree.define("dragonknight/dragon breath", {
	g.edge(1, "Scorching Breath"), g.dotPower(2, "Searing Breath"), g.thrift(3, "Thrifty Breath"),
	g.exploit(4, "Bond Hunter"), g.formMight(5, "Dragon's Might"), g.dotLong(6, "Lingering Heat"),

	branch("A", 7, "deepdmg", "sword", "Hotter Breath", "The breath deals 10% more damage.", "O sopro causa 10% a mais de dano.", function(t) t.deep = {reach = t.deep.reach, damage = t.deep.damage + 0.1} end),
	branch("A", 8, "deepreach", "spread", "Longer Breath", "The breath reaches 1 more sqm.", "O sopro alcanca 1 sqm a mais.", function(t) t.deep = {reach = t.deep.reach + 1, damage = t.deep.damage} end),
	branch("A", 9, "inferno", "star", "Inferno Breath", "The breath reaches 1 more sqm and deals 15% more damage.", "O sopro alcanca 1 sqm a mais e causa 15% a mais de dano.",
		function(t) t.deep = {reach = t.deep.reach + 1, damage = t.deep.damage + 0.15} end, true),

	branch("B", 10, "lingermore", "mark", "Deeper Lungs", "Everyone hit gets 1 more stack of the status of the bond.", "Todos os atingidos recebem 1 stack a mais do status do vinculo.", function(t) t.linger = {stacks = t.linger.stacks + 1} end),
	branch("B", 11, "lingerpower", "flame", "Festering Breath", "The status of the bond deals 20% more damage.", "O status do vinculo causa 20% a mais de dano.", function(t) add(t, "dotPower", 20) end),
	branch("B", 12, "plague", "star", "Plague Breath", "Everyone hit gets 1 more stack, and the status deals 30% more damage for 2 seconds longer.", "Todos os atingidos recebem 1 stack a mais, e o status causa 30% a mais de dano por 2 segundos a mais.",
		function(t) t.linger = {stacks = t.linger.stacks + 1} add(t, "dotPower", 30) add(t, "dotLong", 2) end, true)
}, {icon = "flame"})

-- --- 8. Roar ----------------------------------------------------------------------------------------------------------------------------------
-- glyph A Tyrant's Roar (tyrant), glyph B Battle Cry (cry)
SpellTree.define("dragonknight/roar", {
	g.lengthen(1, "Lasting Roar"), g.thrift(2, "Thrifty Roar"), g.furyGain(3, "Raging Roar", 1),
	g.aegis(4, "Roaring Aegis", 10, 6), g.expose(5, "Terrifying Roar"), g.regen(6, "Roar of Vigor"),

	branch("A", 7, "tyrantmore", "spread", "Wider Roar", "The roar reaches 1 more sqm.", "O rugido alcanca 1 sqm a mais.", function(t) t.tyrant = {radius = t.tyrant.radius + 1} end),
	branch("A", 8, "tyrantslow", "push", "Crushing Roar", "The monsters hit are slowed by 25% for 3 seconds.", "Os monstros atingidos ficam 25% mais lentos por 3 segundos.", function(t) slowAll(t, 0.25, 3) end),
	branch("A", 9, "dominate", "star", "Tyrant's Dominion", "The roar reaches 1 more sqm and each monster has a 25% chance to be stopped for 1 second.", "O rugido alcanca 1 sqm a mais e cada monstro tem 25% de chance de ficar parado por 1 segundo.",
		function(t) t.tyrant = {radius = t.tyrant.radius + 1} stun(t, 25, 1000) end, true),

	branch("B", 10, "crymore", "burst", "Louder Cry", "The cry gives 5% more damage.", "O grito da 5% a mais de dano.", function(t) t.cry = {percent = t.cry.percent + 5, duration = t.cry.duration} end),
	branch("B", 11, "crylong", "wing", "Longer Cry", "The cry lasts 3 seconds longer.", "O grito dura 3 segundos a mais.", function(t) t.cry = {percent = t.cry.percent, duration = t.cry.duration + 3000} end),
	branch("B", 12, "warcry", "star", "War Cry", "The cry gives 8% more damage and lasts 4 seconds longer.", "O grito da 8% a mais de dano e dura 4 segundos a mais.",
		function(t) t.cry = {percent = t.cry.percent + 8, duration = t.cry.duration + 4000} end, true)
}, {icon = "burst"})

-- --- 9. Greater Dragon Mend -------------------------------------------------------------------------------------------------------------------
-- glyph A Dragon's Blood (blood), glyph B Purifying Flame (purify)
SpellTree.define("dragonknight/greater dragon mend", {
	g.heal(1, "Deeper Mend"), g.thrift(2, "Thrifty Mend"), g.purge(3, "Cleansing Blood"),
	g.aegis(4, "Mending Aegis", 10, 6), g.rush(5, "Quickened Blood"), g.furyGain(6, "Kindled Blood", 2),

	branch("A", 7, "bloodmore", "drop", "Richer Blood", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) t.blood = {heal = t.blood.heal + 0.1} end),
	branch("A", 8, "bloodfury", "burst", "Blood of Rage", "You gain 5 fury when you cast it.", "Voce ganha 5 de furia ao usar a magia.", function(t) add(t, "furyGain", 5) end),
	branch("A", 9, "lifeblood", "star", "Lifeblood", "The heal is 15% bigger and you take 10% less damage for 6 seconds.", "A cura e 15% maior e voce recebe 10% menos dano por 6 segundos.",
		function(t) t.blood = {heal = t.blood.heal + 0.15} t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + 10, duration = 6000} end, true),

	branch("B", 10, "purifymore", "shield", "Longer Ward", "The immunity to paralysis lasts 3 seconds longer.", "A imunidade a paralisia dura 3 segundos a mais.", function(t) t.purify = {immune = t.purify.immune + 3000} end),
	branch("B", 11, "purifyheal", "drop", "Warm Flame", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 12, "phoenix", "star", "Phoenix Flame", "The immunity lasts 4 seconds longer and the heal is 15% bigger.", "A imunidade dura 4 segundos a mais e a cura e 15% maior.",
		function(t) t.purify = {immune = t.purify.immune + 4000} heals(t, 1.15) end, true)
}, {icon = "drop"})

-- --- 10. Dragon Scales ------------------------------------------------------------------------------------------------------------------------
-- glyph A Spiked Scales (spiked), glyph B Enduring Scales (enduring)
SpellTree.define("dragonknight/dragon scales", {
	g.lengthen(1, "Lasting Scales"), g.thrift(2, "Thrifty Scales"), g.furyGain(3, "Raging Scales", 1),
	g.aegis(4, "Scale Aegis", 8, 6), g.rush(5, "Quickened Scales"), g.regen(6, "Scales of Vigor"),

	branch("A", 7, "spikemore", "crack", "Sharper Spikes", "The reflected damage is 10% bigger.", "O dano refletido e 10% maior.", function(t) t.spiked = {reflect = t.spiked.reflect + 10} end),
	branch("A", 8, "spikeheal", "drop", "Draining Spikes", "You heal 25% of the damage the scales reflect.", "Voce cura 25% do dano que as escamas refletem.", function(t) add(t, "reflectHeal", 25) end),
	branch("A", 9, "thornhide", "star", "Thorn Hide", "The reflected damage is 15% bigger and you heal 25% more of it.", "O dano refletido e 15% maior e voce cura 25% a mais dele.",
		function(t) t.spiked = {reflect = t.spiked.reflect + 15} add(t, "reflectHeal", 25) end, true),

	branch("B", 10, "enduremore", "wing", "Longer Scales", "The scales last 3 seconds longer.", "As escamas duram 3 segundos a mais.", function(t) t.enduring = {duration = t.enduring.duration + 3000} end),
	branch("B", 11, "scaleguard", "shield", "Thicker Scales", "The scales give 8% more physical resistance.", "As escamas dao 8% a mais de resistencia fisica.", function(t) add(t, "scaleGuard", 8) end),
	branch("B", 12, "ironscales", "star", "Iron Scales", "The scales last 4 seconds longer and give 10% more physical resistance.", "As escamas duram 4 segundos a mais e dao 10% a mais de resistencia fisica.",
		function(t) t.enduring = {duration = t.enduring.duration + 4000} add(t, "scaleGuard", 10) end, true)
}, {icon = "shield"})

-- --- 11. Dragonrage ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Furious Rage (furious), glyph B Burning Rage (burning)
SpellTree.define("dragonknight/dragonrage", {
	g.lengthen(1, "Lasting Rage"), g.thrift(2, "Thrifty Rage"), g.furyGain(3, "Stoked Rage", 1),
	node(4, "ragebond", "flame", "Burning Blows", 2, 30, "The bond adds 10% more of the damage of the basic attacks while it lasts.", "O vinculo soma 10% a mais do dano dos ataques basicos enquanto durar.", function(t) add(t, "rageBond", 10) end),
	node(5, "ragefist", "wing", "Frenzied Blows", 2, 30, "+10 fist skill (attack speed) while it lasts.", "+10 de fist skill (velocidade de ataque) enquanto durar.", function(t) add(t, "rageFist", 10) end),
	g.aegis(6, "Rage Aegis", 10, 8),

	branch("A", 7, "furiousmore", "burst", "Fiercer Rage", "The bonus damage is +5% bigger.", "O bonus de dano e +5% maior.", function(t) t.furious = {amplify = t.furious.amplify + 5} end),
	branch("A", 8, "furiouslong", "wing", "Longer Rage", "The rage lasts 25% longer.", "A furia dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "wrathful", "star", "Wrathful Dragon", "The bonus damage is +8% bigger and the rage lasts 25% longer.", "O bonus de dano e +8% maior e a furia dura 25% mais.",
		function(t) t.furious = {amplify = t.furious.amplify + 8} lengthen(t) end, true),

	branch("B", 10, "burnmore", "burst", "Hotter Rage", "The fury gained is 50% bigger.", "A furia ganha e 50% maior.", function(t) t.burning = {fury = t.burning.fury + 0.5} end),
	branch("B", 11, "burnsurge", "burst", "Surge of Rage", "You gain 10 fury when you cast it.", "Voce ganha 10 de furia ao usar a magia.", function(t) add(t, "furyGain", 10) end),
	branch("B", 12, "inferno", "star", "Inferno Rage", "The fury gained is 75% bigger and you gain 10 fury when you cast it.", "A furia ganha e 75% maior e voce ganha 10 de furia ao usar a magia.",
		function(t) t.burning = {fury = t.burning.fury + 0.75} add(t, "furyGain", 10) end, true)
}, {icon = "flame"})

-- --- 12. Dragon Hide --------------------------------------------------------------------------------------------------------------------------
-- glyph A Thick Hide (thick), glyph B Quick Recovery (quick)
SpellTree.define("dragonknight/dragon hide", {
	g.heal(1, "Deeper Hide"), g.thrift(2, "Thrifty Hide"), g.lengthen(3, "Lasting Hide"),
	g.aegis(4, "Hide Aegis", 8, 6), g.rush(5, "Quickened Hide"), g.regen(6, "Hide of Vigor"),

	branch("A", 7, "thickmore", "shield", "Thicker Hide", "It stores 8% more of the damage taken.", "Guarda 8% a mais do dano recebido.", function(t) t.thick = {stored = t.thick.stored + 8} end),
	branch("A", 8, "thickheal", "drop", "Warm Hide", "The heal that comes back is 10% bigger.", "A cura que volta e 10% maior.", function(t) heals(t, 1.1) end),
	branch("A", 9, "reservoir", "star", "Reservoir", "It stores 12% more of the damage taken and the heal that comes back is 15% bigger.", "Guarda 12% a mais do dano recebido e a cura que volta e 15% maior.",
		function(t) t.thick = {stored = t.thick.stored + 12} heals(t, 1.15) end, true),

	branch("B", 10, "quickmore", "wing", "Quicker Recovery", "The stored damage comes back in 1 tick less.", "O dano guardado volta em 1 tick a menos.", function(t) t.quick = {ticks = math.max(2, t.quick.ticks - 1)} end),
	branch("B", 11, "quickheal", "drop", "Warm Recovery", "The heal that comes back is 10% bigger.", "A cura que volta e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 12, "rebound", "star", "Dragon's Rebound", "The stored damage comes back in 1 tick less and you take 10% less damage for 6 seconds.", "O dano guardado volta em 1 tick a menos e voce recebe 10% menos dano por 6 segundos.",
		function(t) t.quick = {ticks = math.max(2, t.quick.ticks - 1)} t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + 10, duration = 6000} end, true)
}, {icon = "shield"})

-- --- 13. Wing Gust ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Hurricane Wings (hurricane), glyph B Draconic Gale (gale)
SpellTree.define("dragonknight/wing gust", {
	g.edge(1, "Beating Wings"), g.thrift(2, "Thrifty Wings"), g.shred(3, "Flaying Gust", 1),
	g.dominion(4, "Surrounded Wyrm"), g.expose(5, "Shattering Gust"), g.stun(6, "Stunning Gust"),

	branch("A", 7, "pushmore", "push", "Stronger Gust", "The gust pushes 1 more sqm.", "A rajada empurra 1 sqm a mais.", function(t) t.hurricane = {radius = t.hurricane.radius, push = t.hurricane.push + 1} end),
	branch("A", 8, "gustslow", "crack", "Dragging Gust", "The monsters hit are slowed by 25% for 3 seconds.", "Os monstros atingidos ficam 25% mais lentos por 3 segundos.", function(t) slowAll(t, 0.25, 3) end),
	branch("A", 9, "typhoon", "star", "Typhoon", "The gust reaches 1 more sqm and deals 15% more damage.", "A rajada alcanca 1 sqm a mais e causa 15% a mais de dano.",
		function(t) t.hurricane = {radius = t.hurricane.radius + 1, push = t.hurricane.push} mult(t, 1.15) end, true),

	branch("B", 10, "galedmg", "sword", "Harder Gale", "The gust deals 10% more damage.", "A rajada causa 10% a mais de dano.", function(t) t.gale = {damage = t.gale.damage + 0.1, fury = t.gale.fury} end),
	branch("B", 11, "galefury", "burst", "Stoked Gale", "The gust gives 4 more fury.", "A rajada da 4 de furia a mais.", function(t) t.gale = {damage = t.gale.damage, fury = t.gale.fury + 4} end),
	branch("B", 12, "tempest", "star", "Dragon's Tempest", "The gust deals 15% more damage and gives 6 more fury.", "A rajada causa 15% a mais de dano e da 6 de furia a mais.",
		function(t) t.gale = {damage = t.gale.damage + 0.15, fury = t.gale.fury + 6} end, true)
}, {icon = "push"})

-- --- 14. Wyrmfang Finisher --------------------------------------------------------------------------------------------------------------------
-- glyph A Heart Piercer (heart), glyph B Soulfang (soulfang)
SpellTree.define("dragonknight/wyrmfang finisher", {
	g.edge(1, "Keen Finisher"), g.thrift(2, "Thrifty Finisher"), g.shred(3, "Piercing Fang", 1),
	g.exploit(4, "Bond Hunter"), g.hunger(5, "Executioner's Fang"), g.furor(6, "Furious Finisher"),

	branch("A", 7, "heartmore", "sword", "Deeper Fang", "The blow deals 10% more damage.", "O golpe causa 10% a mais de dano.", function(t) t.heart = {damage = t.heart.damage + 0.1} end),
	branch("A", 8, "heartstun", "push", "Crushing Fang", "The target has a 30% chance to be stopped for 1.5 seconds.", "O alvo tem 30% de chance de ficar parado por 1,5 segundo.", function(t) stun(t, 30, 1500) end),
	branch("A", 9, "heartbreaker", "star", "Heartbreaker", "The blow deals 20% more damage and the target loses 10% resistance to the element of your bond for 8 seconds.", "O golpe causa 20% a mais de dano e o alvo perde 10% de resistencia ao elemento do seu vinculo por 8 segundos.",
		function(t) t.heart = {damage = t.heart.damage + 0.2} shred(t, 10, 8) end, true),

	branch("B", 10, "costless", "burst", "Cheaper Fang", "It costs 5 fury less.", "Custa 5 de furia a menos.", function(t) t.soulfang = {cost = math.max(15, t.soulfang.cost - 5)} end),
	branch("B", 11, "soulheal", "drop", "Drinking Fang", "You heal 6% of your maximum health over 3 seconds when you cast it.", "Voce cura 6% da sua vida maxima ao longo de 3 segundos ao usar a magia.", function(t) add(t, "regen", 6) end),
	branch("B", 12, "soulfeast", "star", "Soul Feast", "It costs 8 fury less and gives 10 fury back.", "Custa 8 de furia a menos e devolve 10 de furia.",
		function(t) t.soulfang = {cost = math.max(15, t.soulfang.cost - 8)} add(t, "furyGain", 10) end, true)
}, {icon = "skull"})

-- --- 15. Draconic Cataclysm (ultimate) --------------------------------------------------------------------------------------------------------
-- glyph A Endless Storm (storm), glyph B Dragon's Wrath (wrath)
SpellTree.define("dragonknight/draconic cataclysm", {
	g.edge(1, "Great Cataclysm"), g.thrift(2, "Thrifty Cataclysm"), g.shred(3, "Flaying Storm", 1),
	g.furor(4, "Furious Storm"), g.dominion(5, "Eye of the Storm"), g.aegis(6, "Storm Aegis", 10, 8),

	branch("A", 7, "stormmore", "wing", "Longer Storm", "The storm has 1 more pulse.", "A tempestade tem 1 pulso a mais.", function(t) t.storm = {ticks = t.storm.ticks + 1} end),
	branch("A", 8, "stormdmg", "sword", "Harder Storm", "The pulses deal 10% more damage.", "Os pulsos causam 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "endless", "star", "Eternal Storm", "The storm has 2 more pulses and the pulses deal 10% more damage.", "A tempestade tem 2 pulsos a mais e os pulsos causam 10% a mais de dano.",
		function(t) t.storm = {ticks = t.storm.ticks + 2} mult(t, 1.1) end, true),

	branch("B", 10, "wrathmore", "burst", "Fiercer Wrath", "The pulses deal 10% more damage.", "Os pulsos causam 10% a mais de dano.", function(t) t.wrath = {damage = t.wrath.damage + 0.1} end),
	branch("B", 11, "wrathslow", "push", "Crushing Wrath", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("B", 12, "judgment", "star", "Dragon's Judgment", "The pulses deal 20% more damage and each enemy has a 20% chance to be stopped for 1 second.", "Os pulsos causam 20% a mais de dano e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.wrath = {damage = t.wrath.damage + 0.2} stun(t, 20, 1000) end, true)
}, {icon = "meteor"})
