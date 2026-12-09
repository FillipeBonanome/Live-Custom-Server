-- Skill trees of the 14 Berserker spells (keys "berserker/<script>"; the Warlord shares them). Same layout as the mage trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- but built on what makes the Berserker different. The nodes write the GENERIC fields below into the glyph; they are read by
-- data/lib/375-berserker.lua (multiplier, cast, strike, duration) and by a few spell scripts (data/spells/scripts/berserker/).
--
--   Blood price     refund   % of the health cost given back          risk = {cost, damage}  pay more health (% of the maximum) for more damage
--   Rage            lastStand = {below, damage}   +damage while YOUR health is low           surrounded = {percent, max}  +damage per enemy within 2 sqm
--   Thirst          sede = {percent, targets}     heals % of the maximum health per enemy hit      mend = % of the maximum health healed on cast
--   Fury            furyGain = extra stacks per cast    slain = {fury, haste, heal} per kill
--   Bleeding        hemorrhage = x damage against a bleeding target      cull = {below, damage} x damage against a target with low health
--   ANTI-HEAL       wound = {percent, duration}   MORTAL WOUND: the enemies hit receive less healing (spells, potions, monster heals)
--                   healLock = {ms}               players hit cannot cast healing spells (woundPlus / healLockPlus: the base of Rending Blow / Skullsplitter)
--   Control         slowAll = {percent, duration}  stunAll = {chance, ms}
--   Buffs           lengthen = x duration of the buffs of the spell    bloodlust = {amp, critical, duration}   bulwark = {percent, duration}
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"edge", "lastStand", "surrounded", "risk", "hemorrhage", "cull", "wound", "woundPlus", "healLock", "healLockPlus",
	"slowAll", "stunAll", "sede", "slain", "refund", "mend", "furyGain", "bloodlust", "bulwark", "lengthen", "warband", "heart",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"bleed", "blows", "slow", "rally", "guard", "heal", "finale", "grip", "bounty", "stacks", "fury", "vengeance", "flesh", "execute",
	"veins", "echo", "stun", "haste", "damage", "wide", "resist", "range", "immune"}) do
	SpellTree.knownFields[name] = true
end

local function node(slot, id, icon, name, tier, cost, en, pt, apply, extra)
	local n = {slot = slot, id = id, icon = icon, name = name, tier = tier, cost = cost, description = en, descriptionPt = pt, apply = apply}
	for field, value in pairs(extra or {}) do
		n[field] = value
	end

	return n
end

-- branch node: letter "A" / "B"; the keystone (last of the branch) costs 100
local function branch(letter, slot, id, icon, name, en, pt, apply, keystone)
	return node(slot, id, icon, name, 4, keystone and 100 or 40, en, pt, apply, {glyph = letter, keystone = keystone or nil})
end

-- helpers for the apply functions: they always REPLACE tables (the glyph tables are shared by every player)
local function mult(t, factor) t.edge = (t.edge or 1) * factor end

local function bump(t, field, start, extra)
	local result = {}
	for key, value in pairs(t[field] or start) do
		result[key] = value
	end

	for key, value in pairs(extra or {}) do
		result[key] = (result[key] or 0) + value
	end

	t[field] = result
end

-- Mortal Wound adds up in strength; the duration is the longest one
local function wound(t, percent, duration)
	local old = t.wound
	t.wound = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, duration)}
end

local function lock(t, ms)
	t.healLock = {ms = math.max(t.healLock and t.healLock.ms or 0, ms)}
end

local function add(t, field, value) t[field] = (t[field] or 0) + value end

local function lengthen(t) t.lengthen = (t.lengthen or 1) + 0.25 end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "sword", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.",
		function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.thirst(slot, name)
	return node(slot, "thirst", "drop", name, 1, 15, "You heal 2% of your maximum health for each enemy hit (up to 3).",
		"Voce cura 2% da sua vida maxima por inimigo atingido (ate 3).",
		function(t) t.sede = {percent = 2, targets = 3} end)
end

function g.thrift(slot, name)
	return node(slot, "thrift", "shield", name, 1, 15, "The spell costs 25% less health.", "A magia custa 25% menos de vida.",
		function(t) add(t, "refund", 25) end)
end

function g.wound(slot, name, tier, percent, seconds)
	return node(slot, "wound", "mark", name, tier, tier == 1 and 15 or 30,
		"MORTAL WOUND: the enemies hit receive " .. percent .. "% less healing for " .. seconds .. " seconds.",
		"FERIDA MORTAL: os inimigos atingidos recebem " .. percent .. "% menos cura por " .. seconds .. " segundos.",
		function(t) wound(t, percent, seconds * 1000) end)
end

function g.lastStand(slot, name)
	return node(slot, "laststand", "skull", name, 2, 30, "+30% damage while your health is 40% or less.",
		"+30% de dano enquanto sua vida estiver em 40% ou menos.",
		function(t) t.lastStand = {below = 40, damage = 1.3} end)
end

function g.surrounded(slot, name)
	return node(slot, "surrounded", "spread", name, 2, 30, "+6% damage for each enemy within 2 sqm of you (up to 5).",
		"+6% de dano por inimigo a ate 2 sqm de voce (ate 5).",
		function(t) t.surrounded = {percent = 6, max = 5} end)
end

function g.risk(slot, name, cost, damage)
	local percent = math.floor((damage - 1) * 100 + 0.5)
	return node(slot, "risk", "cross", name, 2, 30, "Blood price: the spell costs " .. cost .. "% more of your maximum health (never kills) and deals " .. percent .. "% more damage.",
		"Preco de sangue: a magia custa " .. cost .. "% a mais da sua vida maxima (nunca mata) e causa " .. percent .. "% a mais de dano.",
		function(t) t.risk = {cost = cost, damage = damage} end)
end

function g.carnage(slot, name, fury)
	return node(slot, "carnage", "burst", name, 2, 30, "Each kill with the spell gives " .. fury .. " stacks of Fury.",
		"Cada morte com a magia da " .. fury .. " stacks de Furia.",
		function(t) bump(t, "slain", {}, {fury = fury}) end)
end

function g.rush(slot, name)
	return node(slot, "rush", "wing", name, 2, 30, "Killing an enemy with the spell gives you haste for 3 seconds.",
		"Matar um inimigo com a magia da haste por 3 segundos.",
		function(t) t.slain = {fury = t.slain and t.slain.fury or nil, haste = 3000, heal = t.slain and t.slain.heal or nil} end)
end

function g.cull(slot, name, below, damage)
	return node(slot, "cull", "skull", name, 2, 30, "+" .. math.floor((damage - 1) * 100 + 0.5) .. "% damage against a target with " .. below .. "% health or less.",
		"+" .. math.floor((damage - 1) * 100 + 0.5) .. "% de dano em alvo com " .. below .. "% de vida ou menos.",
		function(t) t.cull = {below = below, damage = damage} end)
end

-- Laceration (data/lib/375-berserker.lua): one more stack per cast and it lasts longer
function g.openveins(slot, name)
	return node(slot, "openveins", "drop", name, 2, 30, "Each cast gives 1 extra stack of Laceration, and Laceration lasts 3 seconds longer.",
		"Cada uso da 1 stack extra de Laceracao, e a Laceracao dura 3 segundos a mais.",
		function(t) t.veins = true end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The buff lasts 25% longer.", "O buff dura 25% mais.",
		function(t) lengthen(t) end)
end

function g.mend(slot, name, percent, tier)
	return node(slot, "mend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "mend", percent) end)
end

function g.furyGain(slot, name, stacks, tier)
	return node(slot, "furygain", "burst", name, tier or 1, tier == 2 and 30 or 15, "The spell gives " .. stacks .. " extra stacks of Fury.",
		"A magia da " .. stacks .. " stacks extras de Furia.", function(t) add(t, "furyGain", stacks) end)
end

function g.bulwark(slot, name, percent, seconds)
	return node(slot, "bulwark", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos.",
		function(t) t.bulwark = {percent = percent, duration = seconds * 1000} end)
end

function g.bloodlust(slot, name, amp, critical, seconds)
	return node(slot, "bloodlust", "sword", name, 2, 30, "+" .. amp .. "% physical damage and +" .. critical .. "% critical chance for " .. seconds .. " seconds.",
		"+" .. amp .. "% de dano fisico e +" .. critical .. "% de chance de critico por " .. seconds .. " segundos.",
		function(t) t.bloodlust = {amp = amp, critical = critical, duration = seconds * 1000} end)
end

-- the generic effects of one node that bumps something the player already got (used by branch nodes)
local function bloodlustPlus(t, amp, critical, seconds)
	bump(t, "bloodlust", {amp = 0, critical = 0, duration = seconds * 1000}, {amp = amp, critical = critical})
end

local function bulwarkPlus(t, percent, seconds)
	bump(t, "bulwark", {percent = 0, duration = seconds * 1000}, {percent = percent})
end

-- --- 1. Cleave --------------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Cleave (wide, damage), glyph B Fury Surge (fury chance)
SpellTree.define("berserker/cleave", {
	g.edge(1, "Brutality"), g.thirst(2, "Bloodthirst"), g.thrift(3, "Frugal Swing"),
	g.lastStand(4, "Last Breath"), g.risk(5, "Blood Price", 3, 1.2), g.surrounded(6, "Surrounded"),

	branch("A", 7, "arc", "sword", "Reaping Arc", "The swing deals 15% more damage.", "O golpe causa 15% a mais de dano.",
		function(t) t.damage = (t.damage or 1) * 1.15 end),
	branch("A", 8, "openwounds", "mark", "Open Wounds", "MORTAL WOUND: the enemies hit receive 25% less healing for 4 seconds.",
		"FERIDA MORTAL: os inimigos atingidos recebem 25% menos cura por 4 segundos.", function(t) wound(t, 25, 4000) end),
	branch("A", 9, "reaper", "spread", "Horde Reaper", "+8% damage for each enemy within 2 sqm (up to 5), on top of Surrounded.",
		"+8% de dano por inimigo a ate 2 sqm (ate 5), somado ao Surrounded.",
		function(t) bump(t, "surrounded", {percent = 0, max = 5}, {percent = 8}) end, true),

	branch("B", 10, "rising", "burst", "Rising Fury", "The chance of an extra stack of Fury goes from 30% to 50%.",
		"A chance de 1 stack extra de Furia passa de 30% para 50%.", function(t) t.fury = {chance = 50} end),
	branch("B", 11, "heat", "sword", "Blood Heat", "+8% physical damage and +5% critical chance for 6 seconds after the swing.",
		"+8% de dano fisico e +5% de critico por 6 segundos depois do golpe.", function(t) bloodlustPlus(t, 8, 5, 6) end),
	branch("B", 12, "endless", "star", "Endless Fury", "Every swing gives 2 extra stacks of Fury.",
		"Cada golpe da 2 stacks extras de Furia.", function(t) add(t, "furyGain", 2) end, true),

	g.openveins(13, "Open Veins")
}, {icon = "sword"})

-- --- 2. Savage Leap ---------------------------------------------------------------------------------------------------------------------
-- glyph A Quaking Landing (stun), glyph B Long Leap (range, haste)
SpellTree.define("berserker/savage leap", {
	g.edge(1, "Heavy Landing"), g.thrift(2, "Light Feet"),
	node(3, "dust", "crack", "Dust Cloud", 1, 15, "The enemies hit by the landing are slowed by 40% for 2 seconds.",
		"Os inimigos atingidos pela aterrissagem ficam 40% mais lentos por 2 segundos.", function(t) t.slowAll = {percent = 0.4, duration = 2000} end),
	g.rush(4, "Predator's Chain"), g.wound(5, "Hamstringing Pounce", 2, 30, 5), g.surrounded(6, "Crowd Crusher"),

	branch("A", 7, "aftershock", "crack", "Aftershock Stomp", "The paralysis lasts 1 second longer.", "A paralisia dura 1 segundo a mais.",
		function(t) t.stun = {percent = t.stun.percent, duration = t.stun.duration + 1000} end),
	branch("A", 8, "cratering", "sword", "Cratering Blow", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("A", 9, "crippling", "skull", "Crippling Impact", "MORTAL WOUND of 50% for 6 seconds and players hit cannot cast healing spells for 3 seconds.",
		"FERIDA MORTAL de 50% por 6 segundos e jogadores atingidos nao podem usar magias de cura por 3 segundos.",
		function(t) wound(t, 50, 6000) lock(t, 3000) end, true),

	branch("B", 10, "recovery", "wing", "Quick Recovery", "The haste after the leap lasts 2 seconds longer.", "O haste depois do pulo dura 2 segundos a mais.",
		function(t) t.haste = {duration = t.haste.duration + 2000} end),
	branch("B", 11, "lustland", "sword", "Bloodlust Landing", "+10% physical damage and +5% critical chance for 6 seconds.",
		"+10% de dano fisico e +5% de critico por 6 segundos.", function(t) bloodlustPlus(t, 10, 5, 6) end),
	branch("B", 12, "freespirit", "star", "Free Spirit", "The leap costs no health.", "O pulo nao custa vida.",
		function(t) add(t, "refund", 100) end, true),

	g.openveins(13, "Open Veins")
}, {icon = "wing"})

-- --- 3. Rending Blow (base: Mortal Wound 40% for 8 seconds) -----------------------------------------------------------------------------
-- glyph A Deep Wound (bleed), glyph B Sundering Blow (resist)
SpellTree.define("berserker/rending blow", {
	g.edge(1, "Brutality"),
	node(2, "deepcut", "mark", "Deep Cut", 1, 15, "The Mortal Wound of the blow is 20% stronger and lasts 4 seconds longer.",
		"A Ferida Mortal do golpe e 20% mais forte e dura 4 segundos a mais.", function(t) t.woundPlus = {percent = 20, duration = 4000} end),
	g.thirst(3, "Bloodthirst"),
	node(4, "feast", "burst", "Bloody Feast", 2, 30, "+25% damage against a target that is already bleeding.", "+25% de dano em alvo que ja esta sangrando.",
		function(t) t.hemorrhage = 1.25 end),
	g.lastStand(5, "Last Breath"), g.carnage(6, "Collector", 2),

	branch("A", 7, "serrated", "sword", "Serrated Edge", "The bleeding hurts 25% more each second.", "O sangramento causa 25% a mais de dano por segundo.",
		function(t) t.bleed = {ticks = t.bleed.ticks, multiplier = t.bleed.multiplier * 1.25} end),
	branch("A", 8, "running", "drop", "Running Wounds", "The bleeding lasts 4 seconds longer.", "O sangramento dura 4 segundos a mais.",
		function(t) t.bleed = {ticks = t.bleed.ticks + 4, multiplier = t.bleed.multiplier} end),
	branch("A", 9, "hemophilia", "skull", "Hemophilia", "The Mortal Wound is 25% stronger and 6 seconds longer, and players hit cannot cast healing spells for 3 seconds.",
		"A Ferida Mortal e 25% mais forte e dura 6 segundos a mais, e jogadores atingidos nao podem usar magias de cura por 3 segundos.",
		function(t)
			local plus = t.woundPlus or {percent = 0, duration = 0}
			t.woundPlus = {percent = plus.percent + 25, duration = plus.duration + 6000}
			lock(t, 3000)
		end, true),

	branch("B", 10, "splintered", "crack", "Splintered Plate", "The target loses 10% more physical resistance.", "O alvo perde 10% a mais de resistencia fisica.",
		function(t) t.resist = {percent = t.resist.percent + 10, duration = t.resist.duration} end),
	branch("B", 11, "sunder", "wing", "Lingering Sunder", "The resistance loss lasts 6 seconds longer.", "A perda de resistencia dura 6 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent, duration = t.resist.duration + 6000} end),
	branch("B", 12, "shattered", "skull", "Shattered Defenses", "The target loses 15% more resistance for 4 seconds longer, and the blow deals 15% more damage.",
		"O alvo perde 15% a mais de resistencia por 4 segundos a mais, e o golpe causa 15% a mais de dano.",
		function(t) t.resist = {percent = t.resist.percent + 15, duration = t.resist.duration + 4000} mult(t, 1.15) end, true),

	g.openveins(13, "Open Veins")
}, {icon = "drop"})

-- --- 4. Warcry (buff) -------------------------------------------------------------------------------------------------------------------
-- glyph A Iron Cry (guard), glyph B Rallying Cry (rally)
SpellTree.define("berserker/warcry", {
	g.lengthen(1, "Lasting Cry"), g.thrift(2, "Frugal Cry"), g.furyGain(3, "Stoked Fury", 2),
	g.bulwark(4, "Iron Resolve", 8, 6), g.mend(5, "Second Wind", 6, 2), g.wound(6, "Mocking Wounds", 2, 30, 5),

	branch("A", 7, "thickhide", "shield", "Thick Hide", "Iron Cry blocks 5% more damage.", "O Iron Cry bloqueia 5% a mais de dano.",
		function(t) t.guard = {percent = t.guard.percent + 5, duration = t.guard.duration} end),
	branch("A", 8, "enduring", "wing", "Enduring Cry", "Iron Cry lasts 4 seconds longer.", "O Iron Cry dura 4 segundos a mais.",
		function(t) t.guard = {percent = t.guard.percent, duration = t.guard.duration + 4000} end),
	branch("A", 9, "bastion", "shield", "Unmoving Bastion", "Iron Cry blocks 10% more damage and you heal 10% of your maximum health.",
		"O Iron Cry bloqueia 10% a mais de dano e voce cura 10% da sua vida maxima.",
		function(t) t.guard = {percent = t.guard.percent + 10, duration = t.guard.duration} add(t, "mend", 10) end, true),

	branch("B", 10, "farcry", "spread", "Far Cry", "The rally reaches 2 sqm further.", "O rally alcanca 2 sqm a mais.",
		function(t) t.rally = {radius = t.rally.radius + 2, haste = t.rally.haste} end),
	branch("B", 11, "loud", "wing", "Loud Rally", "The haste of the rally lasts 3 seconds longer.", "O haste do rally dura 3 segundos a mais.",
		function(t) t.rally = {radius = t.rally.radius, haste = t.rally.haste + 3000} end),
	branch("B", 12, "warband", "star", "Warband", "The party members in the rally also deal 10% more physical damage for 8 seconds.",
		"Os membros da party no rally tambem causam 10% a mais de dano fisico por 8 segundos.",
		function(t) t.warband = {amp = 10, duration = 8000} end, true),

	g.openveins(13, "Open Veins")
}, {icon = "shield"})

-- --- 5. Whirlwind -----------------------------------------------------------------------------------------------------------------------
-- glyph A Hurricane (wide), glyph B Bloodspin (heal)
SpellTree.define("berserker/whirlwind", {
	g.edge(1, "Brutality"),
	node(2, "dizzy", "spread", "Dizzying Spin", 1, 15, "The enemies hit are slowed by 30% for 2 seconds.", "Os inimigos atingidos ficam 30% mais lentos por 2 segundos.",
		function(t) t.slowAll = {percent = 0.3, duration = 2000} end),
	g.thrift(3, "Frugal Spin"),
	g.surrounded(4, "Cornered Beast"), g.risk(5, "Blood Price", 4, 1.25), g.wound(6, "Rotating Wounds", 2, 30, 5),

	branch("A", 7, "bladestorm", "sword", "Blade Storm", "+15% damage.", "+15% de dano.", function(t) mult(t, 1.15) end),
	branch("A", 8, "tearing", "mark", "Tearing Wind", "Players hit cannot cast healing spells for 2 seconds.", "Jogadores atingidos nao podem usar magias de cura por 2 segundos.",
		function(t) lock(t, 2000) end),
	branch("A", 9, "eye", "spread", "Eye of the Hurricane", "+10% damage for each enemy within 2 sqm (up to 6), on top of Cornered Beast.",
		"+10% de dano por inimigo a ate 2 sqm (ate 6), somado ao Cornered Beast.",
		function(t) bump(t, "surrounded", {percent = 0, max = 6}, {percent = 10}) t.surrounded.max = 6 end, true),

	branch("B", 10, "hungry", "drop", "Hungry Spin", "You recover 1% more of your maximum health per enemy hit.", "Voce recupera 1% a mais da sua vida maxima por inimigo atingido.",
		function(t) t.heal = {percent = t.heal.percent + 1, targets = t.heal.targets, low = t.heal.low} end),
	branch("B", 11, "feeding", "burst", "Feeding Frenzy", "The heal counts up to 3 more enemies.", "A cura conta ate 3 inimigos a mais.",
		function(t) t.heal = {percent = t.heal.percent, targets = t.heal.targets + 3, low = t.heal.low} end),
	branch("B", 12, "maelstrom", "star", "Crimson Maelstrom", "The heal is doubled while you have 50% health or less.", "A cura e dobrada enquanto voce tiver 50% de vida ou menos.",
		function(t) t.heal = {percent = t.heal.percent, targets = t.heal.targets, low = 2} end, true),

	g.openveins(13, "Open Veins")
}, {icon = "burst"})

-- --- 6. Ground Slam ---------------------------------------------------------------------------------------------------------------------
-- glyph A Seismic Reach (long), glyph B Tectonic Shock (stun)
SpellTree.define("berserker/ground slam", {
	g.edge(1, "Brutality"), g.thrift(2, "Frugal Slam"), g.wound(3, "Rubble Shards", 1, 20, 4),
	g.surrounded(4, "Crowd Crusher"), g.rush(5, "Avalanche Rush"), g.lastStand(6, "Last Breath"),

	branch("A", 7, "fissure", "crack", "Deeper Fissure", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("A", 8, "broken", "spread", "Broken Ground", "The enemies hit are slowed by 60% for 3 seconds.", "Os inimigos atingidos ficam 60% mais lentos por 3 segundos.",
		function(t) t.slowAll = {percent = 0.6, duration = 3000} end),
	branch("A", 9, "shatter", "star", "Shattering Wave", "+25% damage and each enemy hit has a 20% chance to be paralyzed for 1.5 seconds.",
		"+25% de dano e cada inimigo atingido tem 20% de chance de ficar paralisado por 1,5 segundo.",
		function(t) mult(t, 1.25) t.stunAll = {chance = 20, ms = 1500} end, true),

	branch("B", 10, "heavyshock", "crack", "Heavy Shock", "The paralysis chance goes up by 15%.", "A chance de paralisia sobe 15%.",
		function(t) t.stun = {chance = t.stun.chance + 15, percent = t.stun.percent, duration = t.stun.duration, slow = t.stun.slow} end),
	branch("B", 11, "tremor", "wing", "Long Tremor", "The paralysis lasts 1 second longer.", "A paralisia dura 1 segundo a mais.",
		function(t) t.stun = {chance = t.stun.chance, percent = t.stun.percent, duration = t.stun.duration + 1000, slow = t.stun.slow} end),
	branch("B", 12, "anger", "star", "Mountain's Anger", "+15% physical damage and +10% critical chance for 8 seconds after the blow.",
		"+15% de dano fisico e +10% de critico por 8 segundos depois do golpe.", function(t) bloodlustPlus(t, 15, 10, 8) end, true),

	g.openveins(13, "Open Veins")
}, {icon = "crack"})

-- --- 7. Blood Pact (buff) ---------------------------------------------------------------------------------------------------------------
-- glyph A Pact of Flesh (flesh), glyph B Pact of Vengeance (vengeance)
SpellTree.define("berserker/blood pact", {
	g.lengthen(1, "Long Pact"), g.thrift(2, "Frugal Pact"), g.mend(3, "Blood Sip", 5),
	g.bulwark(4, "Thickened Blood", 8, 8), g.furyGain(5, "Pact Fury", 2, 2), g.wound(6, "Blood Taint", 2, 30, 5),

	branch("A", 7, "gorging", "drop", "Gorging", "You heal 6% more of your maximum health when you cast it.", "Voce cura 6% a mais da sua vida maxima ao usar a magia.",
		function(t) add(t, "mend", 6) end),
	branch("A", 8, "veins", "wing", "Crimson Veins", "The pact lasts 25% longer.", "O pacto dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "heart", "star", "Heart of the Pact", "The life leech of the pact goes from +14% to +20%.", "O life leech do pacto passa de +14% para +20%.",
		function(t) t.heart = true end, true),

	branch("B", 10, "quickven", "sword", "Quick Vengeance", "+8% more physical damage.", "+8% a mais de dano fisico.",
		function(t) t.vengeance = {amp = t.vengeance.amp + 8, critical = t.vengeance.critical} end),
	branch("B", 11, "honed", "burst", "Honed Edge", "+8% more critical chance.", "+8% a mais de chance de critico.",
		function(t) t.vengeance = {amp = t.vengeance.amp, critical = t.vengeance.critical + 8} end),
	branch("B", 12, "judgement", "star", "Crimson Judgement", "+20% more physical damage and +10% more critical chance.", "+20% a mais de dano fisico e +10% a mais de critico.",
		function(t) t.vengeance = {amp = t.vengeance.amp + 20, critical = t.vengeance.critical + 10} end, true),

	g.openveins(13, "Open Veins")
}, {icon = "drop"})

-- --- 8. Rampage -------------------------------------------------------------------------------------------------------------------------
-- glyph A Relentless Rampage (blows), glyph B Hamstring (slow)
SpellTree.define("berserker/rampage", {
	g.edge(1, "Brutality"), g.thirst(2, "Bloodthirst"), g.wound(3, "Tendon Rip", 1, 25, 5),
	g.cull(4, "Flesh Hunter", 35, 1.3), g.risk(5, "Blood Price", 4, 1.25), g.carnage(6, "Carnage", 2),

	branch("A", 7, "extra", "sword", "Extra Swing", "One more blow in the same time.", "Mais 1 golpe no mesmo tempo.",
		function(t) t.blows = {count = t.blows.count + 1, damage = t.blows.damage} end),
	branch("A", 8, "riptide", "wing", "Riptide Cuts", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "hundred", "star", "Hundred Cuts", "3 more blows in the same time.", "Mais 3 golpes no mesmo tempo.",
		function(t) t.blows = {count = t.blows.count + 3, damage = t.blows.damage} end, true),

	branch("B", 10, "grip", "crack", "Crippling Grip", "The slow is 15% stronger.", "A lentidao e 15% mais forte.",
		function(t) t.slow = {percent = t.slow.percent + 0.15, duration = t.slow.duration} end),
	branch("B", 11, "longham", "wing", "Long Hamstring", "The slow lasts 3 seconds longer.", "A lentidao dura 3 segundos a mais.",
		function(t) t.slow = {percent = t.slow.percent, duration = t.slow.duration + 3000} end),
	branch("B", 12, "hobbled", "skull", "Hobbled", "The slow becomes 70% and the target gets a MORTAL WOUND of 50% for 6 seconds.",
		"A lentidao passa a 70% e o alvo recebe uma FERIDA MORTAL de 50% por 6 segundos.",
		function(t) t.slow = {percent = 0.7, duration = t.slow.duration} wound(t, 50, 6000) end, true),

	g.openveins(13, "Open Veins")
}, {icon = "skull"})

-- --- 9. Skullsplitter (base: players hit cannot cast healing spells for 2 seconds) -----------------------------------------------------
-- glyph A Cranium Crusher (execute), glyph B Bounty of Blood (bounty)
SpellTree.define("berserker/skullsplitter", {
	g.edge(1, "Brutality"), g.wound(2, "Marked Skull", 1, 30, 5), g.thirst(3, "Bloodthirst"),
	g.cull(4, "Coup de Grace", 50, 1.2), g.carnage(5, "Skull Trophy", 2),
	node(6, "silence", "mark", "Long Silence", 2, 30, "Players hit cannot cast healing spells for 1.5 seconds longer.",
		"Jogadores atingidos nao podem usar magias de cura por 1,5 segundo a mais.", function(t) t.healLockPlus = {ms = 1500} end),

	branch("A", 7, "finer", "skull", "Finer Edge", "The execute starts at 40% health instead of 30%.", "O execute comeca em 40% de vida em vez de 30%.",
		function(t) t.execute = {below = t.execute.below + 10, damage = t.execute.damage} end),
	branch("A", 8, "weight", "sword", "Crushing Weight", "The execute deals 25% more damage.", "O execute causa 25% a mais de dano.",
		function(t) t.execute = {below = t.execute.below, damage = t.execute.damage + 0.25} end),
	branch("A", 9, "sentence", "star", "Sentence", "The execute starts at 45% health and doubles the damage.", "O execute comeca em 45% de vida e dobra o dano.",
		function(t) t.execute = {below = 45, damage = 2.0} end, true),

	branch("B", 10, "greedy", "burst", "Greedy Axe", "The bounty gives 2 more stacks of Fury.", "O bounty da 2 stacks de Furia a mais.",
		function(t) t.bounty = {fury = t.bounty.fury + 2} end),
	branch("B", 11, "feastb", "drop", "Feast", "Killing with the blow heals 8% of your maximum health.", "Matar com o golpe cura 8% da sua vida maxima.",
		function(t) t.slain = {fury = t.slain and t.slain.fury or nil, haste = t.slain and t.slain.haste or nil, heal = (t.slain and t.slain.heal or 0) + 8} end),
	branch("B", 12, "headhunter", "star", "Headhunter", "Killing with the blow heals 15% more and the bounty gives 3 more stacks of Fury.",
		"Matar com o golpe cura 15% a mais e o bounty da 3 stacks de Furia a mais.",
		function(t)
			t.slain = {fury = t.slain and t.slain.fury or nil, haste = t.slain and t.slain.haste or nil, heal = (t.slain and t.slain.heal or 0) + 15}
			t.bounty = {fury = t.bounty.fury + 3}
		end, true),

	g.openveins(13, "Open Veins")
}, {icon = "skull"})

-- --- 10. Roar of Fury (buff) ------------------------------------------------------------------------------------------------------------
-- glyph A Berserk Roar (stacks), glyph B Dreadful Roar (slow)
SpellTree.define("berserker/roar of fury", {
	g.thrift(1, "Frugal Roar"),
	node(2, "chest", "burst", "Wider Chest", 1, 15, "+1 stack of Fury per rank.", "+1 stack de Furia por rank.",
		function(t, rank) t.stacks = (t.stacks or 5) + rank end, {max = 2}),
	g.mend(3, "Roar Heal", 4),
	g.bulwark(4, "Thick Hide", 8, 6), g.bloodlust(5, "Primal Edge", 8, 5, 6), g.wound(6, "Terrifying Wounds", 2, 30, 5),

	branch("A", 7, "burning", "drop", "Burning Veins", "You heal 6% more of your maximum health when you roar.", "Voce cura 6% a mais da sua vida maxima ao rugir.",
		function(t) add(t, "mend", 6) end),
	branch("A", 8, "lungs", "burst", "Wide Lungs", "+1 stack of Fury.", "+1 stack de Furia.", function(t) t.stacks = (t.stacks or 5) + 1 end),
	branch("A", 9, "howl", "star", "Warlord's Howl", "+2 stacks of Fury and +10% physical damage for 6 seconds.", "+2 stacks de Furia e +10% de dano fisico por 6 segundos.",
		function(t) t.stacks = (t.stacks or 5) + 2 bloodlustPlus(t, 10, 0, 6) end, true),

	branch("B", 10, "bellow", "spread", "Terrifying Bellow", "The roar reaches 2 sqm further.", "O rugido alcanca 2 sqm a mais.",
		function(t) t.slow = {radius = t.slow.radius + 2, percent = t.slow.percent, duration = t.slow.duration} end),
	branch("B", 11, "dread", "crack", "Crippling Dread", "The slow is 15% stronger.", "A lentidao e 15% mais forte.",
		function(t) t.slow = {radius = t.slow.radius, percent = t.slow.percent + 0.15, duration = t.slow.duration} end),
	branch("B", 12, "silencing", "skull", "Silencing Roar", "Players within the roar cannot cast healing spells for 3 seconds and everyone gets 40% more MORTAL WOUND.",
		"Jogadores dentro do rugido nao podem usar magias de cura por 3 segundos e todos recebem 40% a mais de FERIDA MORTAL.",
		function(t) lock(t, 3000) wound(t, 40, 6000) end, true),

	g.openveins(13, "Open Veins")
}, {icon = "star"})

-- --- 11. Earthshatter -------------------------------------------------------------------------------------------------------------------
-- glyph A Aftershock (echo), glyph B Stonehide (guard)
SpellTree.define("berserker/earthshatter", {
	g.edge(1, "Brutality"), g.wound(2, "Rock Shards", 1, 20, 4), g.thirst(3, "Bloodthirst"),
	g.surrounded(4, "Crowd Crusher"), g.risk(5, "Blood Price", 6, 1.3), g.carnage(6, "Carnage", 2),

	branch("A", 7, "stronger", "crack", "Stronger Aftershock", "The second wave deals 20% more of the damage.", "A segunda onda causa 20% a mais do dano.",
		function(t) t.echo = {delay = t.echo.delay, share = t.echo.share + 0.2} end),
	branch("A", 8, "quick", "wing", "Quick Echo", "The second wave comes 0.4 second earlier.", "A segunda onda vem 0,4 segundo antes.",
		function(t) t.echo = {delay = t.echo.delay - 400, share = t.echo.share} end),
	branch("A", 9, "cascade", "meteor", "Seismic Cascade", "The second wave deals full damage and the enemies hit get a MORTAL WOUND of 40% for 6 seconds.",
		"A segunda onda causa o dano total e os inimigos atingidos recebem FERIDA MORTAL de 40% por 6 segundos.",
		function(t) t.echo = {delay = t.echo.delay, share = 1} wound(t, 40, 6000) end, true),

	branch("B", 10, "deeper", "shield", "Deeper Stone", "Stonehide blocks 8% more damage.", "O Stonehide bloqueia 8% a mais de dano.",
		function(t) t.guard = {percent = t.guard.percent + 8, duration = t.guard.duration} end),
	branch("B", 11, "hide", "wing", "Enduring Hide", "Stonehide lasts 4 seconds longer.", "O Stonehide dura 4 segundos a mais.",
		function(t) t.guard = {percent = t.guard.percent, duration = t.guard.duration + 4000} end),
	branch("B", 12, "mountain", "star", "Mountain Heart", "Stonehide blocks 10% more damage and you heal 12% of your maximum health.",
		"O Stonehide bloqueia 10% a mais de dano e voce cura 12% da sua vida maxima.",
		function(t) t.guard = {percent = t.guard.percent + 10, duration = t.guard.duration} add(t, "mend", 12) end, true),

	g.openveins(13, "Open Veins")
}, {icon = "meteor"})

-- --- 12. Blood Frenzy (buff) ------------------------------------------------------------------------------------------------------------
-- glyph A Hunting Frenzy (haste), glyph B Unbroken Frenzy (guard, immune)
SpellTree.define("berserker/blood frenzy", {
	g.lengthen(1, "Long Frenzy"), g.thrift(2, "Frugal Frenzy"), g.mend(3, "Gulp", 5),
	g.bloodlust(4, "Feral Edge", 8, 5, 10), g.wound(5, "Taint of Blood", 2, 30, 5), g.bulwark(6, "Crimson Skin", 8, 8),

	branch("A", 7, "scent", "sword", "Scent of Blood", "+6% more physical damage and +6% more critical chance.", "+6% a mais de dano fisico e +6% a mais de critico.",
		function(t) bloodlustPlus(t, 6, 6, 10) end),
	branch("A", 8, "pace", "wing", "Predator's Pace", "The frenzy lasts 25% longer.", "O frenzy dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "apex", "star", "Apex Frenzy", "3 extra stacks of Fury when you cast it and you heal 10% of your maximum health.",
		"3 stacks extras de Furia ao usar e voce cura 10% da sua vida maxima.", function(t) add(t, "furyGain", 3) add(t, "mend", 10) end, true),

	branch("B", 10, "stoneskin", "shield", "Stone Skin", "The frenzy blocks 8% more damage.", "O frenzy bloqueia 8% a mais de dano.",
		function(t) t.guard = {percent = t.guard.percent + 8} end),
	branch("B", 11, "stubborn", "wing", "Stubborn Heart", "The frenzy lasts 25% longer.", "O frenzy dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "unbreakable", "star", "Unbreakable", "The frenzy blocks 10% more damage and you heal 10% of your maximum health.",
		"O frenzy bloqueia 10% a mais de dano e voce cura 10% da sua vida maxima.",
		function(t) t.guard = {percent = t.guard.percent + 10} add(t, "mend", 10) end, true),

	g.openveins(13, "Open Veins")
}, {icon = "mark"})

-- --- 13. Titan's Wrath ------------------------------------------------------------------------------------------------------------------
-- glyph A Cataclysm (finale), glyph B Titan's Grip (grip)
SpellTree.define("berserker/titans wrath", {
	g.edge(1, "Brutality"), g.thirst(2, "Bloodthirst"), g.thrift(3, "Frugal Wrath"),
	g.surrounded(4, "Crowd Crusher"), g.risk(5, "Blood Price", 6, 1.3), g.wound(6, "Titan's Taint", 2, 30, 5),

	branch("A", 7, "bigger", "meteor", "Bigger Finale", "The last blow deals 20% more damage.", "O ultimo golpe causa 20% a mais de dano.",
		function(t) t.finale = {damage = t.finale.damage + 0.2} end),
	branch("A", 8, "burning", "burst", "Burning Impact", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "meteor", "star", "Meteor Strike", "The last blow deals 40% more damage and players hit cannot cast healing spells for 3 seconds.",
		"O ultimo golpe causa 40% a mais de dano e jogadores atingidos nao podem usar magias de cura por 3 segundos.",
		function(t) t.finale = {damage = t.finale.damage + 0.4} lock(t, 3000) end, true),

	branch("B", 10, "tighter", "crack", "Tighter Grip", "The slow of each blow lasts 2 seconds longer.", "A lentidao de cada golpe dura 2 segundos a mais.",
		function(t) t.grip = {percent = t.grip.percent, duration = t.grip.duration + 2000, stun = t.grip.stun} end),
	branch("B", 11, "crushgrip", "push", "Crushing Grip", "The slow of each blow is 20% stronger.", "A lentidao de cada golpe e 20% mais forte.",
		function(t) t.grip = {percent = t.grip.percent + 0.2, duration = t.grip.duration, stun = t.grip.stun} end),
	branch("B", 12, "despair", "skull", "Crushing Despair", "The last blow paralyzes 1.5 seconds longer and the enemies hit get a MORTAL WOUND of 50% for 6 seconds.",
		"O ultimo golpe paralisa 1,5 segundo a mais e os inimigos atingidos recebem FERIDA MORTAL de 50% por 6 segundos.",
		function(t) t.grip = {percent = t.grip.percent, duration = t.grip.duration, stun = t.grip.stun + 1500} wound(t, 50, 6000) end, true),

	g.openveins(13, "Open Veins")
}, {icon = "push"})

-- --- 14. Undying Rage (buff) ------------------------------------------------------------------------------------------------------------
-- glyph A Second Life (heal), glyph B Vengeful Rage (vengeance)
SpellTree.define("berserker/undying rage", {
	g.lengthen(1, "Longer Rage"), g.thrift(2, "Frugal Rage"), g.furyGain(3, "Fury Reserve", 2),
	g.bloodlust(4, "Raging Edge", 10, 5, 6), g.bulwark(5, "Hardened", 10, 6), g.wound(6, "Wounding Rage", 2, 30, 5),

	branch("A", 7, "deeperlife", "drop", "Deeper Second Life", "The heal at the end of the rage is 10% bigger.", "A cura no fim da furia e 10% maior.",
		function(t) t.heal = {percent = t.heal.percent + 10} end),
	branch("A", 8, "resolve", "shield", "Veteran's Resolve", "You take 10% less damage from every element for 6 seconds after you cast it.",
		"Voce recebe 10% menos dano de todo elemento por 6 segundos depois de usar.", function(t) bulwarkPlus(t, 10, 6) end),
	branch("A", 9, "phoenix", "star", "Phoenix Blood", "The heal at the end of the rage is 20% bigger.", "A cura no fim da furia e 20% maior.",
		function(t) t.heal = {percent = t.heal.percent + 20} end, true),

	branch("B", 10, "bloodier", "sword", "Bloodier Vengeance", "+10% more physical damage.", "+10% a mais de dano fisico.",
		function(t) t.vengeance = {amp = t.vengeance.amp + 10, critical = t.vengeance.critical} end),
	branch("B", 11, "killer", "burst", "Killer Instinct", "+10% more critical chance.", "+10% a mais de chance de critico.",
		function(t) t.vengeance = {amp = t.vengeance.amp, critical = t.vengeance.critical + 10} end),
	branch("B", 12, "godwar", "star", "God of War", "+25% more physical damage and +15% more critical chance.", "+25% a mais de dano fisico e +15% a mais de critico.",
		function(t) t.vengeance = {amp = t.vengeance.amp + 25, critical = t.vengeance.critical + 15} end, true),

	g.openveins(13, "Open Veins")
}, {icon = "cross"})
