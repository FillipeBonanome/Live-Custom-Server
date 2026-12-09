-- Skill trees of the 15 Hydromancer spells (keys "hydromancer/tidal lash" ... "hydromancer/abyssal torrent"; the Tidecaller shares them). Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Hydromancer different: DROWNING (the stacks: how many, how long, how hard), CONTROL (push, pull, slow, exhaust, stop), the PARTY (heal, ward, haste, mana,
-- the enemies that take more damage from everybody) and MANA (a support that lives on it). The nodes write the GENERIC fields described in data/lib/403-hydromancer.lua; the
-- scripts call Hydromancer.cast / Hydromancer.strike.
-- Dynamic node (Glyphs.multiplier is extended below, for the kinds "damage" and "healing"):
--   fellowship = {percent, max}    +percent% for each other party member within 5 sqm
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "healing", "fellowship", "drench", "ebb", "stackPlus", "stackMax", "stackLong", "tickPower", "exhaustLong", "thrift", "selfMend", "purge",
	"aegis", "lengthen", "partyMend", "partyWard", "partyHaste", "partyMana", "slowAll", "stunAll", "expose", "drown", "manaHit", "sede", "slain",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"lash", "tide", "lifeline", "shared", "strong", "splash", "heavy", "long", "deep", "double", "rising", "snare", "mighty", "linger", "wide", "great", "gentle", "haste",
	"wake", "crush", "vast", "cleanse", "purify"}) do
	SpellTree.knownFields[name] = true
end

local hydroKeys = {}
for _, key in ipairs({"tidal lash", "soothing tide", "tidal shove", "drag down", "undertow wave", "ebb and flow", "crashing surge", "silencing brine", "riptide burst",
	"healing rain", "current rush", "maelstrom", "waterlogged", "tide veil", "abyssal torrent"}) do
	hydroKeys["hydromancer/" .. key] = true
end

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(hydroKeys[key] and (kind == "damage" or kind == "healing")) then
		local glyph = Glyphs.get(cid, key)
		if(glyph and glyph.fellowship) then
			value = value * (1 + glyph.fellowship.percent / 100 * math.min(glyph.fellowship.max, Hydromancer.companions(cid)))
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

local function expose(t, percent)
	t.expose = {percent = (t.expose and t.expose.percent or 0) + percent, duration = 5000}
end

local function partyWard(t, percent, seconds)
	t.partyWard = {percent = (t.partyWard and t.partyWard.percent or 0) + percent, duration = math.max(t.partyWard and t.partyWard.duration or 0, seconds * 1000)}
end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "drop", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.", function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.heal(slot, name)
	return node(slot, "heal", "drop", name, 1, 10, "+8% healing per rank.", "+8% de cura por rank.", function(t, rank) heals(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.thrift(slot, name)
	return node(slot, "thrift", "shield", name, 1, 15, "25% of the mana cost of the spell comes back.", "25% da mana gasta na magia volta.", function(t) add(t, "thrift", 25) end)
end

function g.manaHit(slot, name)
	return node(slot, "manahit", "star", name, 1, 15, "You recover 1% of your maximum mana for each enemy hit (up to 3).", "Voce recupera 1% da sua mana maxima por inimigo atingido (ate 3).",
		function(t) t.manaHit = {percent = 1, targets = 3} end)
end

function g.sede(slot, name)
	return node(slot, "sede", "drop", name, 1, 15, "You recover 1.5% of your maximum health for each enemy hit (up to 3).", "Voce recupera 1,5% da sua vida maxima por inimigo atingido (ate 3).",
		function(t) t.sede = {percent = 1.5, targets = 3} end)
end

function g.selfMend(slot, name, percent)
	return node(slot, "selfmend", "drop", name, 1, 15, "You heal " .. percent .. "% of your maximum health when you cast it.", "Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.",
		function(t) add(t, "selfMend", percent) end)
end

function g.purge(slot, name)
	return node(slot, "purge", "star", name, 1, 15, "The spell cleans your harmful conditions when you cast it.", "A magia limpa suas condicoes nocivas ao ser usada.", function(t) t.purge = true end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The effects of the spell last 25% longer.", "Os efeitos da magia duram 25% mais.", function(t) lengthen(t) end)
end

function g.slow(slot, name)
	return node(slot, "slow", "push", name, 1, 15, "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end)
end

-- Drowning
function g.stackLong(slot, name)
	return node(slot, "stacklong", "wing", name, 1, 15, "The stacks of Drowning that the spell gives last 2 seconds longer.", "As cargas de afogamento que a magia da duram 2 segundos a mais.",
		function(t) add(t, "stackLong", 2) end)
end

function g.stackPlus(slot, name)
	return node(slot, "stackplus", "mark", name, 2, 30, "The spell gives 1 extra stack of Drowning to each enemy it affects.", "A magia da 1 carga extra de afogamento a cada inimigo que afeta.",
		function(t) add(t, "stackPlus", 1) end)
end

function g.stackMax(slot, name)
	return node(slot, "stackmax", "star", name, 2, 30, "You can have up to 1 more stack of Drowning on a target while casting it.", "Voce pode ter ate 1 carga a mais de afogamento no alvo ao usar a magia.",
		function(t) add(t, "stackMax", 1) end)
end

function g.drown(slot, name)
	return node(slot, "drown", "mark", name, 2, 30, "Every enemy hit gets 2 stacks of Drowning.", "Todo inimigo atingido recebe 2 cargas de afogamento.", function(t) add(t, "drown", 2) end)
end

function g.drench(slot, name)
	return node(slot, "drench", "drop", name, 2, 30, "+4% damage for each stack of Drowning on the target (up to 5).", "+4% de dano por carga de afogamento no alvo (ate 5).", function(t) t.drench = {percent = 4, max = 5} end)
end

function g.ebb(slot, name)
	return node(slot, "ebb", "skull", name, 2, 30, "+30% damage against a target with 30% health or less.", "+30% de dano em alvo com 30% de vida ou menos.", function(t) t.ebb = {below = 30, damage = 1.3} end)
end

function g.fellowship(slot, name)
	return node(slot, "fellowship", "spread", name, 2, 30, "+4% damage and healing for each other party member within 5 sqm (up to 5).", "+4% de dano e cura por outro membro da party a ate 5 sqm (ate 5).",
		function(t) t.fellowship = {percent = 4, max = 5} end)
end

function g.expose(slot, name)
	return node(slot, "expose", "crack", name, 2, 30, "The monsters hit take 8% more damage from every element (not drown) for 5 seconds, from you and your party.",
		"Os monstros atingidos recebem 8% a mais de dano de todo elemento (menos drown) por 5 segundos, de voce e da sua party.", function(t) expose(t, 8) end)
end

function g.exhaustLong(slot, name)
	return node(slot, "exhaustlong", "wing", name, 2, 30, "The exhaust or the slow lasts 2 seconds longer.", "O exhaust ou a lentidao dura 2 segundos a mais.", function(t) add(t, "exhaustLong", 2000) end)
end

function g.stun(slot, name)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a 20% chance to be stopped for 1 second.", "Cada inimigo atingido tem 20% de chance de ficar parado por 1 segundo.", function(t) stun(t, 20, 1000) end)
end

function g.slain(slot, name)
	return node(slot, "slain", "skull", name, 2, 30, "Each kill with the spell (up to 3) gives back 3% of your maximum mana and heals you 3% of your maximum health.",
		"Cada morte com a magia (ate 3) devolve 3% da sua mana maxima e cura 3% da sua vida maxima.", function(t) t.slain = {mana = 3, heal = 3} end)
end

-- the party and you
function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.",
		function(t) t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + percent, duration = seconds * 1000} end)
end

function g.partyMend(slot, name, percent, tier)
	return node(slot, "partymend", "drop", name, tier or 2, tier == 1 and 15 or 30, "You and your party within 5 sqm recover " .. percent .. "% of their health when you cast it.",
		"Voce e sua party a ate 5 sqm recuperam " .. percent .. "% da vida ao usar a magia.", function(t) add(t, "partyMend", percent) end)
end

function g.partyWard(slot, name, percent, seconds)
	return node(slot, "partyward", "shield", name, 2, 30, "You and your party within 5 sqm take " .. percent .. "% less damage from every element for " .. seconds .. " seconds.",
		"Voce e sua party a ate 5 sqm recebem " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos.", function(t) partyWard(t, percent, seconds) end)
end

function g.partyHaste(slot, name, seconds)
	return node(slot, "partyhaste", "wing", name, 2, 30, "You and your party within 5 sqm gain haste for " .. seconds .. " seconds.", "Voce e sua party a ate 5 sqm ganham haste por " .. seconds .. " segundos.",
		function(t) t.partyHaste = math.max(t.partyHaste or 0, seconds * 1000) end)
end

function g.partyMana(slot, name, percent, tier)
	return node(slot, "partymana", "star", name, tier or 2, tier == 1 and 15 or 30, "You and your party within 5 sqm recover " .. percent .. "% of their maximum mana when you cast it.",
		"Voce e sua party a ate 5 sqm recuperam " .. percent .. "% da mana maxima ao usar a magia.", function(t) add(t, "partyMana", percent) end)
end

-- =============================================================== SPELLS ========================================================================

-- --- 1. Tidal Lash (basic spell) --------------------------------------------------------------------------------------------------------------
-- glyph A Riptide Lash (lash), glyph B Mana Tide (tide)
SpellTree.define("hydromancer/tidal lash", {
	g.edge(1, "Keen Lash"), g.manaHit(2, "Lash Sip"), g.stackLong(3, "Clinging Water"),
	g.drench(4, "Drenching Lash"), g.ebb(5, "Ebbing Lash"), g.stackMax(6, "Deeper Drowning"),

	branch("A", 7, "lashmore", "drop", "Sharper Lash", "The lash deals 10% more damage.", "O chicote causa 10% a mais de dano.", function(t) t.lash = {damage = t.lash.damage + 0.1, from = t.lash.from, extra = t.lash.extra} end),
	branch("A", 8, "lashfrom", "mark", "Hair Trigger", "The extra stack comes against a target that already has 1 stack or more.", "A carga extra vem contra um alvo que ja tem 1 carga ou mais.",
		function(t) t.lash = {damage = t.lash.damage, from = math.max(1, t.lash.from - 1), extra = t.lash.extra} end),
	branch("A", 9, "riptide", "star", "Riptide Lash", "The lash deals 15% more damage and gives 1 more extra stack.", "O chicote causa 15% a mais de dano e da 1 carga extra a mais.",
		function(t) t.lash = {damage = t.lash.damage + 0.15, from = t.lash.from, extra = t.lash.extra + 1} end, true),

	branch("B", 10, "tidemore", "star", "Fuller Tide", "15% more of the mana of the spell comes back.", "15% a mais da mana da magia volta.", function(t) t.tide = {percent = math.min(100, t.tide.percent + 15)} end),
	branch("B", 11, "tickmore", "burst", "Heavy Drowning", "The Drowning deals 20% more damage.", "O afogamento causa 20% a mais de dano.", function(t) add(t, "tickPower", 20) end),
	branch("B", 12, "tideflow", "star", "Endless Tide", "25% more of the mana comes back and the Drowning deals 20% more damage.", "25% a mais da mana volta e o afogamento causa 20% a mais de dano.",
		function(t) t.tide = {percent = math.min(100, t.tide.percent + 25)} add(t, "tickPower", 20) end, true)
}, {icon = "drop"})

-- --- 2. Soothing Tide -----------------------------------------------------------------------------------------------------------------------
-- glyph A Lifeline (lifeline), glyph B Shared Tide (shared)
SpellTree.define("hydromancer/soothing tide", {
	g.heal(1, "Deeper Tide"), g.thrift(2, "Thrifty Tide"), g.purge(3, "Cleansing Tide"),
	g.partyWard(4, "Tide Ward", 8, 6), g.partyMana(5, "Flowing Mana", 2), g.fellowship(6, "Tide of the Host"),

	branch("A", 7, "lifemore", "drop", "Stronger Lifeline", "The heal on a weak target is 15% bigger.", "A cura em alvo fraco e 15% maior.", function(t) t.lifeline = {percent = t.lifeline.percent, heal = t.lifeline.heal + 0.15} end),
	branch("A", 8, "lifewide", "skull", "Wider Lifeline", "The bonus counts on a target below 60% health.", "O bonus vale em alvo abaixo de 60% de vida.", function(t) t.lifeline = {percent = t.lifeline.percent + 10, heal = t.lifeline.heal} end),
	branch("A", 9, "rescue", "star", "Rescue Tide", "The heal on a weak target is 20% bigger and the bonus counts below 70% health.", "A cura em alvo fraco e 20% maior e o bonus vale abaixo de 70% de vida.",
		function(t) t.lifeline = {percent = t.lifeline.percent + 20, heal = t.lifeline.heal + 0.2} end, true),

	branch("B", 10, "sharedmore", "drop", "Deeper Sharing", "You recover 25% more of the heal you give.", "Voce recupera 25% a mais da cura que da.", function(t) t.shared = {self = t.shared.self + 0.25} end),
	branch("B", 11, "sharedheal", "drop", "Warm Sharing", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 12, "communion", "star", "Communion", "You recover 25% more of the heal and you and your party recover 4% of their health.", "Voce recupera 25% a mais da cura e voce e sua party recuperam 4% da vida.",
		function(t) t.shared = {self = t.shared.self + 0.25} add(t, "partyMend", 4) end, true)
}, {icon = "drop"})

-- --- 3. Tidal Shove -------------------------------------------------------------------------------------------------------------------------
-- glyph A Strong Tide (strong), glyph B Splash Wave (splash)
SpellTree.define("hydromancer/tidal shove", {
	g.thrift(1, "Thrifty Shove"), g.slow(2, "Dragging Shove"), g.manaHit(3, "Shove Sip"),
	g.stackPlus(4, "Heavy Tide"), g.expose(5, "Shattering Tide"), g.stun(6, "Stunning Tide"),

	branch("A", 7, "strongmore", "push", "Stronger Tide", "The wave pushes 1 more sqm.", "A onda empurra 1 sqm a mais.", function(t) t.strong = {sqm = t.strong.sqm + 1} end),
	branch("A", 8, "strongslow", "crack", "Binding Tide", "The enemies hit are slowed by 25% for 3 seconds.", "Os inimigos atingidos ficam 25% mais lentos por 3 segundos.", function(t) slowAll(t, 0.25, 3) end),
	branch("A", 9, "riptideshove", "star", "Riptide Shove", "The wave pushes 1 more sqm and each enemy has a 25% chance to be stopped for 1 second.", "A onda empurra 1 sqm a mais e cada inimigo tem 25% de chance de ficar parado por 1 segundo.",
		function(t) t.strong = {sqm = t.strong.sqm + 1} stun(t, 25, 1000) end, true),

	branch("B", 10, "splashmore", "spread", "Wider Splash", "The splash pushes 1 more sqm.", "O splash empurra 1 sqm a mais.", function(t) t.splash = {sqm = t.splash.sqm + 1} end),
	branch("B", 11, "splashdrown", "mark", "Salt Splash", "Every enemy pushed gets 1 extra stack of Drowning.", "Todo inimigo empurrado recebe 1 carga extra de afogamento.", function(t) add(t, "stackPlus", 1) end),
	branch("B", 12, "tsunami", "star", "Tsunami Shove", "The splash pushes 1 more sqm and the enemies hit are slowed by 30% for 3 seconds.", "O splash empurra 1 sqm a mais e os inimigos atingidos ficam 30% mais lentos por 3 segundos.",
		function(t) t.splash = {sqm = t.splash.sqm + 1} slowAll(t, 0.3, 3) end, true)
}, {icon = "push"})

-- --- 4. Drag Down ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Heavy Drag (heavy), glyph B Long Current (long)
SpellTree.define("hydromancer/drag down", {
	g.thrift(1, "Thrifty Drag"), g.manaHit(2, "Drag Sip"), g.stackLong(3, "Clinging Drag"),
	g.stackPlus(4, "Pulling Salt"), g.expose(5, "Shattering Drag"), g.stun(6, "Stunning Drag"),

	branch("A", 7, "heavymore", "push", "Heavier Drag", "The target dragged is 10% more slowed.", "O alvo puxado fica 10% mais lento.", function(t) t.heavy = {slow = math.min(0.8, t.heavy.slow + 0.1), ms = t.heavy.ms} end),
	branch("A", 8, "heavylong", "wing", "Longer Drag", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.", function(t) t.heavy = {slow = t.heavy.slow, ms = t.heavy.ms + 2000} end),
	branch("A", 9, "anchor", "star", "Anchor Drag", "The target is 15% more slowed for 2 seconds longer.", "O alvo fica 15% mais lento por 2 segundos a mais.",
		function(t) t.heavy = {slow = math.min(0.85, t.heavy.slow + 0.15), ms = t.heavy.ms + 2000} end, true),

	branch("B", 10, "longmore", "spread", "Longer Pull", "The current drags 1 more sqm.", "A corrente puxa 1 sqm a mais.", function(t) t.long = {range = t.long.range, sqm = t.long.sqm + 1} end),
	branch("B", 11, "longslow", "crack", "Dragging Current", "The target dragged is slowed by 20% for 2 seconds.", "O alvo puxado fica 20% mais lento por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("B", 12, "abyss", "star", "Pull of the Abyss", "The current drags 2 more sqm and gives 1 extra stack of Drowning.", "A corrente puxa 2 sqm a mais e da 1 carga extra de afogamento.",
		function(t) t.long = {range = t.long.range, sqm = t.long.sqm + 2} add(t, "stackPlus", 1) end, true)
}, {icon = "spread"})

-- --- 5. Undertow Wave -----------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Current (deep), glyph B Double Drown (double)
SpellTree.define("hydromancer/undertow wave", {
	g.edge(1, "Strong Undertow"), g.thrift(2, "Thrifty Undertow"), g.manaHit(3, "Undertow Sip"),
	g.drench(4, "Drenching Wave"), g.fellowship(5, "Wave of the Host"), g.slain(6, "Tide's Spoils"),

	branch("A", 7, "deepmore", "spread", "Longer Wave", "The cone reaches 1 more sqm.", "O cone alcanca 1 sqm a mais.", function(t) t.deep = {length = t.deep.length + 1} end),
	branch("A", 8, "deepdmg", "drop", "Heavier Wave", "The wave deals 10% more damage.", "A onda causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "tidalwall", "star", "Tidal Wall", "The cone reaches 1 more sqm and the wave deals 15% more damage.", "O cone alcanca 1 sqm a mais e a onda causa 15% a mais de dano.",
		function(t) t.deep = {length = t.deep.length + 1} mult(t, 1.15) end, true),

	branch("B", 10, "doublemore", "mark", "Deeper Salt", "Each enemy gets 1 more stack of Drowning.", "Cada inimigo recebe 1 carga a mais de afogamento.", function(t) t.double = {stacks = t.double.stacks + 1} end),
	branch("B", 11, "doubletick", "burst", "Heavy Salt", "The Drowning deals 25% more damage.", "O afogamento causa 25% a mais de dano.", function(t) add(t, "tickPower", 25) end),
	branch("B", 12, "drowning", "star", "Drowning Wave", "Each enemy gets 1 more stack and the Drowning deals 25% more damage.", "Cada inimigo recebe 1 carga a mais e o afogamento causa 25% a mais de dano.",
		function(t) t.double = {stacks = t.double.stacks + 1} add(t, "tickPower", 25) end, true)
}, {icon = "spread"})

-- --- 6. Ebb and Flow ------------------------------------------------------------------------------------------------------------------------
-- glyph A Rising Tide (rising), glyph B Undertow Snare (snare)
SpellTree.define("hydromancer/ebb and flow", {
	g.thrift(1, "Thrifty Swap"), g.selfMend(2, "Mending Swap", 4), g.purge(3, "Cleansing Swap"),
	g.aegis(4, "Swap Aegis", 10, 6), g.partyHaste(5, "Rushing Swap", 3), g.partyMana(6, "Flowing Swap", 2),

	branch("A", 7, "risemore", "wing", "Longer Rise", "The haste of the ally lasts 2 seconds longer.", "O haste do aliado dura 2 segundos a mais.", function(t) t.rising = {ms = t.rising.ms + 2000} end),
	branch("A", 8, "risewardn", "shield", "Rising Ward", "You and your party take 8% less damage for 5 seconds.", "Voce e sua party recebem 8% menos dano por 5 segundos.", function(t) partyWard(t, 8, 5) end),
	branch("A", 9, "highwater", "star", "High Water", "The haste lasts 3 seconds longer and you and your party take 10% less damage for 6 seconds.", "O haste dura 3 segundos a mais e voce e sua party recebem 10% menos dano por 6 segundos.",
		function(t) t.rising = {ms = t.rising.ms + 3000} partyWard(t, 10, 6) end, true),

	branch("B", 10, "snaremore", "push", "Tighter Snare", "The enemy is 15% more slowed.", "O inimigo fica 15% mais lento.", function(t) t.snare = {slow = math.min(0.9, t.snare.slow + 0.15), ms = t.snare.ms} end),
	branch("B", 11, "snarelong", "wing", "Longer Snare", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.", function(t) t.snare = {slow = t.snare.slow, ms = t.snare.ms + 2000} end),
	branch("B", 12, "whirlpool", "star", "Whirlpool Snare", "The enemy is 20% more slowed for 3 seconds longer and gets 1 extra stack of Drowning.", "O inimigo fica 20% mais lento por 3 segundos a mais e recebe 1 carga extra de afogamento.",
		function(t) t.snare = {slow = math.min(0.9, t.snare.slow + 0.2), ms = t.snare.ms + 3000} add(t, "stackPlus", 1) end, true)
}, {icon = "wing"})

-- --- 7. Crashing Surge ----------------------------------------------------------------------------------------------------------------------
-- glyph A Mighty Surge (mighty), glyph B Long Surge (long)
SpellTree.define("hydromancer/crashing surge", {
	g.edge(1, "Crashing Edge"), g.thrift(2, "Thrifty Surge"), g.slow(3, "Dragging Surge"),
	g.drench(4, "Drenching Surge"), g.expose(5, "Shattering Surge"), g.stun(6, "Stunning Surge"),

	branch("A", 7, "mightymore", "push", "Stronger Surge", "The enemies are pushed 1 more sqm.", "Os inimigos sao empurrados 1 sqm a mais.", function(t) t.mighty = {push = t.mighty.push + 1} end),
	branch("A", 8, "mightydmg", "drop", "Heavier Surge", "The surge deals 10% more damage.", "A onda causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "avalanche", "star", "Crushing Avalanche", "The enemies are pushed 1 more sqm and the surge deals 15% more damage.", "Os inimigos sao empurrados 1 sqm a mais e a onda causa 15% a mais de dano.",
		function(t) t.mighty = {push = t.mighty.push + 1} mult(t, 1.15) end, true),

	branch("B", 10, "surgelong", "spread", "Longer Surge", "The line is 1 sqm longer.", "A linha tem 1 sqm a mais.", function(t) t.long = {length = t.long.length + 1} end),
	branch("B", 11, "surgeslow", "push", "Binding Surge", "The enemies hit are slowed by 25% for 3 seconds.", "Os inimigos atingidos ficam 25% mais lentos por 3 segundos.", function(t) slowAll(t, 0.25, 3) end),
	branch("B", 12, "riptidesurge", "star", "Riptide Surge", "The line is 2 sqm longer and the surge deals 15% more damage.", "A linha tem 2 sqm a mais e a onda causa 15% a mais de dano.",
		function(t) t.long = {length = t.long.length + 2} mult(t, 1.15) end, true)
}, {icon = "push"})

-- --- 8. Silencing Brine ---------------------------------------------------------------------------------------------------------------------
-- glyph A Lingering Brine (linger), glyph B Deep Brine (deep)
SpellTree.define("hydromancer/silencing brine", {
	g.thrift(1, "Thrifty Brine"), g.manaHit(2, "Brine Sip"), g.stackLong(3, "Clinging Brine"),
	g.stackPlus(4, "Salty Brine"), g.exhaustLong(5, "Lasting Brine"), g.expose(6, "Shattering Brine"),

	branch("A", 7, "lingermore", "wing", "Longer Brine", "The exhaust or the slow lasts 2 seconds longer.", "O exhaust ou a lentidao dura 2 segundos a mais.", function(t) t.linger = {ms = t.linger.ms + 2000} end),
	branch("A", 8, "lingermend", "drop", "Soothing Brine", "You heal 5% of your maximum health when you cast it.", "Voce cura 5% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 5) end),
	branch("A", 9, "preserved", "star", "Preserved Brine", "The exhaust lasts 3 seconds longer and you take 10% less damage for 6 seconds.", "O exhaust dura 3 segundos a mais e voce recebe 10% menos dano por 6 segundos.",
		function(t) t.linger = {ms = t.linger.ms + 3000} t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + 10, duration = 6000} end, true),

	branch("B", 10, "deepslow", "push", "Deeper Brine", "A monster is 10% more slowed.", "Um monstro fica 10% mais lento.", function(t) t.deep = {slow = math.min(0.9, t.deep.slow + 0.1)} end),
	branch("B", 11, "deephaste", "wing", "Brine Rush", "You and your party gain haste for 3 seconds.", "Voce e sua party ganham haste por 3 segundos.", function(t) t.partyHaste = math.max(t.partyHaste or 0, 3000) end),
	branch("B", 12, "brineflood", "star", "Flooded Throat", "A monster is 15% more slowed and takes 10% more damage from every element (not drown) for 5 seconds.", "Um monstro fica 15% mais lento e recebe 10% a mais de dano de todo elemento (menos drown) por 5 segundos.",
		function(t) t.deep = {slow = math.min(0.9, t.deep.slow + 0.15)} expose(t, 10) end, true)
}, {icon = "crack"})

-- --- 9. Riptide Burst -----------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Burst (wide), glyph B Heavy Burst (heavy)
SpellTree.define("hydromancer/riptide burst", {
	g.edge(1, "Bursting Water"), g.thrift(2, "Thrifty Burst"), g.sede(3, "Burst Siphon"),
	g.fellowship(4, "Burst of the Host"), g.ebb(5, "Ebbing Burst"), g.stackMax(6, "Deeper Drowning"),

	branch("A", 7, "widedmg", "drop", "Heavier Burst", "The burst deals 10% more damage.", "A explosao causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "wideslow", "push", "Binding Burst", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "maelstromburst", "star", "Vast Burst", "The burst covers 1 more sqm and deals 15% more damage.", "A explosao cobre 1 sqm a mais e causa 15% a mais de dano.",
		function(t) t.wide = {radius = t.wide.radius + 1} mult(t, 1.15) end, true),

	branch("B", 10, "heavymore", "burst", "Heavier Stacks", "+5% damage more for each stack of Drowning.", "+5% de dano a mais por carga de afogamento.", function(t) t.heavy = {perStack = t.heavy.perStack + 0.05} end),
	branch("B", 11, "heavylong", "wing", "Lasting Stacks", "The stacks of Drowning last 2 seconds longer.", "As cargas de afogamento duram 2 segundos a mais.", function(t) add(t, "stackLong", 2) end),
	branch("B", 12, "crush", "star", "Crushing Burst", "+10% damage more for each stack of Drowning and the burst deals 10% more damage.", "+10% de dano a mais por carga de afogamento e a explosao causa 10% a mais de dano.",
		function(t) t.heavy = {perStack = t.heavy.perStack + 0.1} mult(t, 1.1) end, true)
}, {icon = "burst"})

-- --- 10. Healing Rain -----------------------------------------------------------------------------------------------------------------------
-- glyph A Great Rain (great), glyph B Gentle Rain (gentle)
SpellTree.define("hydromancer/healing rain", {
	g.heal(1, "Deeper Rain"), g.thrift(2, "Thrifty Rain"), g.purge(3, "Cleansing Rain"),
	g.partyWard(4, "Rain Ward", 8, 6), g.partyHaste(5, "Rushing Rain", 3), g.partyMana(6, "Flowing Rain", 2),

	branch("A", 7, "greatmore", "spread", "Wider Rain", "The rain reaches 1 more sqm.", "A chuva alcanca 1 sqm a mais.", function(t) t.great = {radius = t.great.radius + 1} end),
	branch("A", 8, "greatheal", "drop", "Warmer Rain", "The rain heals 10% more.", "A chuva cura 10% a mais.", function(t) heals(t, 1.1) end),
	branch("A", 9, "monsoon", "star", "Monsoon", "The rain reaches 1 more sqm and heals 15% more.", "A chuva alcanca 1 sqm a mais e cura 15% a mais.", function(t) t.great = {radius = t.great.radius + 1} heals(t, 1.15) end, true),

	branch("B", 10, "gentlemore", "shield", "Thicker Mist", "The healed take 5% less drown damage more.", "Os curados recebem 5% menos dano drown a mais.", function(t) t.gentle = {ticks = t.gentle.ticks, absorb = t.gentle.absorb + 5, duration = t.gentle.duration} end),
	branch("B", 11, "gentlelong", "wing", "Lasting Mist", "The protection lasts 2 seconds longer.", "A protecao dura 2 segundos a mais.", function(t) t.gentle = {ticks = t.gentle.ticks, absorb = t.gentle.absorb, duration = t.gentle.duration + 2000} end),
	branch("B", 12, "mistveil", "star", "Veil of Mist", "The healed take 8% less drown damage more for 3 seconds longer and the rain heals 15% more.", "Os curados recebem 8% menos dano drown a mais por 3 segundos a mais e a chuva cura 15% a mais.",
		function(t) t.gentle = {ticks = t.gentle.ticks, absorb = t.gentle.absorb + 8, duration = t.gentle.duration + 3000} heals(t, 1.15) end, true)
}, {icon = "drop"})

-- --- 11. Current Rush -----------------------------------------------------------------------------------------------------------------------
-- glyph A Long Haste (haste), glyph B Healing Wake (wake)
SpellTree.define("hydromancer/current rush", {
	g.thrift(1, "Thrifty Rush"), g.selfMend(2, "Mending Rush", 4), g.purge(3, "Cleansing Rush"),
	g.aegis(4, "Rush Aegis", 10, 6), g.partyWard(5, "Rush Ward", 8, 6), g.partyMend(6, "Rush of Mercy", 5),

	branch("A", 7, "hastemore", "wing", "Longer Haste", "The haste lasts 2 seconds longer.", "A haste dura 2 segundos a mais.", function(t) t.haste = {ms = t.haste.ms + 2000} end),
	branch("A", 8, "hastemend", "drop", "Mending Haste", "You and your party recover 4% of their health when you cast it.", "Voce e sua party recuperam 4% da vida ao usar a magia.", function(t) add(t, "partyMend", 4) end),
	branch("A", 9, "flood", "star", "Flood Rush", "The haste lasts 3 seconds longer and you and your party take 8% less damage for 6 seconds.", "A haste dura 3 segundos a mais e voce e sua party recebem 8% menos dano por 6 segundos.",
		function(t) t.haste = {ms = t.haste.ms + 3000} partyWard(t, 8, 6) end, true),

	branch("B", 10, "wakeheal", "drop", "Warmer Wake", "The wake heals 25% more.", "A esteira cura 25% a mais.", function(t) t.wake = {ticks = t.wake.ticks, radius = t.wake.radius, heal = {t.wake.heal[1] * 1.25, t.wake.heal[2] * 1.25}} end),
	branch("B", 11, "wakelong", "wing", "Longer Wake", "The wake lasts 2 seconds longer.", "A esteira dura 2 segundos a mais.", function(t) t.wake = {ticks = t.wake.ticks + 2, radius = t.wake.radius, heal = t.wake.heal} end),
	branch("B", 12, "riverwake", "star", "River Wake", "The wake lasts 2 seconds longer, reaches 1 more sqm and heals 25% more.", "A esteira dura 2 segundos a mais, alcanca 1 sqm a mais e cura 25% a mais.",
		function(t) t.wake = {ticks = t.wake.ticks + 2, radius = t.wake.radius + 1, heal = {t.wake.heal[1] * 1.25, t.wake.heal[2] * 1.25}} end, true)
}, {icon = "wing"})

-- --- 12. Maelstrom --------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Vortex (long), glyph B Crushing Vortex (crush)
SpellTree.define("hydromancer/maelstrom", {
	g.edge(1, "Whirling Edge"), g.thrift(2, "Thrifty Vortex"), g.stackLong(3, "Clinging Vortex"),
	g.drench(4, "Drenching Vortex"), g.expose(5, "Shattering Vortex"), g.stackMax(6, "Deeper Drowning"),

	branch("A", 7, "vortexlong", "wing", "Longer Vortex", "The whirlpool has 1 more pulse.", "O redemoinho tem 1 pulso a mais.", function(t) t.long = {ticks = t.long.ticks + 1} end),
	branch("A", 8, "vortexdmg", "drop", "Heavier Vortex", "The whirlpool deals 10% more damage.", "O redemoinho causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "eternal", "star", "Eternal Vortex", "The whirlpool has 2 more pulses and deals 10% more damage.", "O redemoinho tem 2 pulsos a mais e causa 10% a mais de dano.",
		function(t) t.long = {ticks = t.long.ticks + 2} mult(t, 1.1) end, true),

	branch("B", 10, "crushmore", "spread", "Stronger Pull", "It pulls 1 more sqm per second.", "Puxa 1 sqm a mais por segundo.", function(t) t.crush = {sqm = t.crush.sqm + 1} end),
	branch("B", 11, "crushslow", "push", "Binding Vortex", "The enemies hit are slowed by 30% for 2 seconds.", "Os inimigos atingidos ficam 30% mais lentos por 2 segundos.", function(t) slowAll(t, 0.3, 2) end),
	branch("B", 12, "grinder", "star", "Grinding Vortex", "It pulls 1 more sqm per second and each enemy has a 20% chance to be stopped for 1 second.", "Puxa 1 sqm a mais por segundo e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.crush = {sqm = t.crush.sqm + 1} stun(t, 20, 1000) end, true)
}, {icon = "meteor"})

-- --- 13. Waterlogged ------------------------------------------------------------------------------------------------------------------------
-- glyph A Vast Flood (vast), glyph B Cleansing Flood (cleanse)
SpellTree.define("hydromancer/waterlogged", {
	g.thrift(1, "Thrifty Flood"), g.manaHit(2, "Flood Sip"), g.selfMend(3, "Mending Flood", 5),
	g.expose(4, "Shattering Flood"), g.drown(5, "Drowning Flood"), g.partyHaste(6, "Rushing Flood", 3),

	branch("A", 7, "vastmore", "spread", "Wider Flood", "The wave reaches 1 more sqm.", "A onda alcanca 1 sqm a mais.", function(t) t.vast = {radius = t.vast.radius + 1} end),
	branch("A", 8, "vastlong", "wing", "Lasting Flood", "The exhaust or the slow lasts 2 seconds longer.", "O exhaust ou a lentidao dura 2 segundos a mais.", function(t) add(t, "exhaustLong", 2000) end),
	branch("A", 9, "deluge", "star", "Deluge", "The wave reaches 1 more sqm and the monsters take 8% more damage from every element (not drown) for 5 seconds.", "A onda alcanca 1 sqm a mais e os monstros recebem 8% a mais de dano de todo elemento (menos drown) por 5 segundos.",
		function(t) t.vast = {radius = t.vast.radius + 1} expose(t, 8) end, true),

	branch("B", 10, "cleanmore", "spread", "Wider Cleansing", "The cleansing reaches 1 more sqm.", "A limpeza alcanca 1 sqm a mais.", function(t) t.cleanse = {radius = t.cleanse.radius + 1} end),
	branch("B", 11, "cleanmend", "drop", "Healing Flood", "You and your party recover 4% of their health when you cast it.", "Voce e sua party recuperam 4% da vida ao usar a magia.", function(t) add(t, "partyMend", 4) end),
	branch("B", 12, "baptism", "star", "Baptism", "The cleansing reaches 2 more sqm and you and your party recover 5% of their health and take 8% less damage for 6 seconds.", "A limpeza alcanca 2 sqm a mais e voce e sua party recuperam 5% da vida e recebem 8% menos dano por 6 segundos.",
		function(t) t.cleanse = {radius = t.cleanse.radius + 2} add(t, "partyMend", 5) partyWard(t, 8, 6) end, true)
}, {icon = "spread"})

-- --- 14. Tide Veil --------------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Veil (deep), glyph B Purifying Veil (purify)
SpellTree.define("hydromancer/tide veil", {
	g.thrift(1, "Thrifty Veil"), g.lengthen(2, "Lasting Veil"), g.partyMana(3, "Flowing Veil", 1, 1),
	g.partyHaste(4, "Rushing Veil", 3), g.partyMend(5, "Veil of Mercy", 5), g.aegis(6, "Veil Aegis", 10, 8),

	branch("A", 7, "deepmore", "shield", "Thicker Veil", "The veil blocks 5% more.", "O veu bloqueia 5% a mais.", function(t) t.deep = {percent = t.deep.percent + 5} end),
	branch("A", 8, "deeplong", "wing", "Longer Veil", "The veil lasts 25% longer.", "O veu dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "abyssalveil", "star", "Abyssal Veil", "The veil blocks 8% more and lasts 25% longer.", "O veu bloqueia 8% a mais e dura 25% mais.", function(t) t.deep = {percent = t.deep.percent + 8} lengthen(t) end, true),

	branch("B", 10, "purifymend", "drop", "Mending Purity", "You and your party recover 4% of their health when you cast it.", "Voce e sua party recuperam 4% da vida ao usar a magia.", function(t) add(t, "partyMend", 4) end),
	branch("B", 11, "purifymana", "star", "Flowing Purity", "You and your party recover 3% of their maximum mana when you cast it.", "Voce e sua party recuperam 3% da mana maxima ao usar a magia.", function(t) add(t, "partyMana", 3) end),
	branch("B", 12, "sacred", "star", "Sacred Waters", "You and your party recover 5% of their health and 3% of their maximum mana and the veil lasts 25% longer.", "Voce e sua party recuperam 5% da vida e 3% da mana maxima e o veu dura 25% mais.",
		function(t) add(t, "partyMend", 5) add(t, "partyMana", 3) lengthen(t) end, true)
}, {icon = "shield"})

-- --- 15. Abyssal Torrent (ultimate) ---------------------------------------------------------------------------------------------------------
-- glyph A Crushing Depths (crush), glyph B Lingering Depths (linger)
SpellTree.define("hydromancer/abyssal torrent", {
	g.edge(1, "Crushing Tide"), g.thrift(2, "Thrifty Torrent"), g.stackLong(3, "Clinging Depths"),
	g.fellowship(4, "Torrent of the Host"), g.ebb(5, "Ebbing Torrent"), g.expose(6, "Shattering Torrent"),

	branch("A", 7, "crushmore", "drop", "Deeper Depths", "The torrent deals 10% more damage.", "A torrente causa 10% a mais de dano.", function(t) t.crush = {damage = t.crush.damage + 0.1} end),
	branch("A", 8, "crushslow", "push", "Binding Depths", "The enemies hit are slowed by 25% for 3 seconds.", "Os inimigos atingidos ficam 25% mais lentos por 3 segundos.", function(t) slowAll(t, 0.25, 3) end),
	branch("A", 9, "leviathan", "star", "Leviathan's Weight", "The torrent deals 15% more damage and each enemy has a 20% chance to be stopped for 1 second.", "A torrente causa 15% a mais de dano e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.crush = {damage = t.crush.damage + 0.15} stun(t, 20, 1000) end, true),

	branch("B", 10, "keepmore", "mark", "Clinging Depths", "15% more of the stacks of Drowning stay on the enemy.", "15% a mais das cargas de afogamento permanece no inimigo.", function(t) t.linger = {keep = math.min(1, t.linger.keep + 0.15)} end),
	branch("B", 11, "keeptick", "burst", "Heavy Depths", "The Drowning deals 25% more damage.", "O afogamento causa 25% a mais de dano.", function(t) add(t, "tickPower", 25) end),
	branch("B", 12, "abyssmark", "star", "Mark of the Abyss", "25% more of the stacks stay and the stacks last 2 seconds longer.", "25% a mais das cargas permanece e as cargas duram 2 segundos a mais.",
		function(t) t.linger = {keep = math.min(1, t.linger.keep + 0.25)} add(t, "stackLong", 2) end, true)
}, {icon = "meteor"})
