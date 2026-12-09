-- Skill trees of the 14 Archer spells (keys "archer/<script>"; the Ranger shares them). Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Archer different: the ELEMENTAL STATUSES (burn, venom, frost, shock), the elemental MARKS and REACTIONS, DISTANCE
-- and mana. They work with any enchantment. The nodes write the GENERIC fields described in data/lib/376-archer.lua ("Tree: generic
-- fields"): Archer.hit uses the multiplier, every spell calls Archer.cast / Archer.strike.
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"edge", "sniper", "cull", "exploit", "reaction", "statusPower", "statusLong", "extraStack", "shockPlus", "shred", "slowAll",
	"freezeAll", "thrift", "manaHit", "slain", "mend", "screen", "tempoBuff", "hasteCast", "lengthen",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"refund", "far", "long", "tempo", "triple", "leech", "lasting", "net", "retreat", "veil", "wide", "scatter", "storm", "pierce", "haste", "ward",
	"steady", "quick", "burst", "mark", "relentless", "rising", "radiant", "regen", "fast", "focus", "execute", "rush"}) do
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

-- shred adds up in strength; the duration is the longest one
local function shred(t, percent, seconds)
	local old = t.shred
	t.shred = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, seconds * 1000)}
end

local function focusPlus(t, amp, critical, seconds) bump(t, "tempoBuff", {amp = 0, critical = 0, duration = seconds * 1000}, {amp = amp, critical = critical}) end
local function screenPlus(t, percent, seconds) bump(t, "screen", {percent = 0, duration = seconds * 1000}, {percent = percent}) end
local function hasten(t, seconds) t.hasteCast = math.max(t.hasteCast or 0, seconds * 1000) end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "sword", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.",
		function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.sniper(slot, name)
	return node(slot, "sniper", "star", name, 1, 15, "+10% damage against targets 5 sqm away or farther.", "+10% de dano em alvos a 5 sqm ou mais.",
		function(t) t.sniper = {distance = 5, damage = 1.1} end)
end

function g.thrift(slot, name)
	return node(slot, "thrift", "shield", name, 1, 15, "25% of the mana cost of the spell comes back.", "25% da mana gasta na magia volta.", function(t) add(t, "thrift", 25) end)
end

function g.siphon(slot, name)
	return node(slot, "siphon", "drop", name, 1, 15, "You recover 1% of your maximum mana for each enemy hit (up to 3).",
		"Voce recupera 1% da sua mana maxima por inimigo atingido (ate 3).", function(t) t.manaHit = {percent = 1, targets = 3} end)
end

function g.power(slot, name)
	return node(slot, "power", "flame", name, 1, 15, "Burn and venom deal 25% more damage per second.", "Queimadura e veneno causam 25% a mais de dano por segundo.",
		function(t) t.statusPower = (t.statusPower or 1) + 0.25 end)
end

function g.long(slot, name)
	return node(slot, "long", "wing", name, 1, 15, "Burn and venom last 2 seconds longer.", "Queimadura e veneno duram 2 segundos a mais.", function(t) add(t, "statusLong", 2) end)
end

function g.shred(slot, name, tier)
	local percent, seconds = tier == 1 and 8 or 10, tier == 1 and 6 or 8
	return node(slot, "shred", "crack", name, tier, tier == 1 and 15 or 30,
		"The monsters hit lose " .. percent .. "% resistance to physical, fire, earth, ice and energy for " .. seconds .. " seconds.",
		"Os monstros atingidos perdem " .. percent .. "% de resistencia a fisico, fogo, terra, gelo e energia por " .. seconds .. " segundos.",
		function(t) shred(t, percent, seconds) end)
end

function g.slow(slot, name, percent, seconds)
	return node(slot, "slow", "crack", name, 1, 15, "The enemies hit are slowed by " .. math.floor(percent * 100) .. "% for " .. seconds .. " seconds.",
		"Os inimigos atingidos ficam " .. math.floor(percent * 100) .. "% mais lentos por " .. seconds .. " segundos.",
		function(t) t.slowAll = {percent = percent, duration = seconds * 1000} end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The buffs of the spell last 25% longer.", "Os buffs da magia duram 25% mais.", function(t) lengthen(t) end)
end

function g.mend(slot, name, percent, tier)
	return node(slot, "mend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "mend", percent) end)
end

function g.stack(slot, name)
	return node(slot, "overdose", "burst", name, 2, 30, "Every status (burn, venom, frost, shock) gets one extra stack.", "Todo status (queimadura, veneno, gelo, choque) ganha 1 stack extra.",
		function(t) add(t, "extraStack", 1) end)
end

function g.reaction(slot, name)
	return node(slot, "reactor", "bolt", name, 2, 30, "The elemental reactions deal 40% more damage.", "As reacoes elementais causam 40% a mais de dano.",
		function(t) t.reaction = (t.reaction or 1) * 1.4 end)
end

function g.cull(slot, name, below, damage)
	local percent = math.floor((damage - 1) * 100 + 0.5)
	return node(slot, "cull", "skull", name, 2, 30, "+" .. percent .. "% damage against a target with " .. below .. "% health or less.",
		"+" .. percent .. "% de dano em alvo com " .. below .. "% de vida ou menos.", function(t) t.cull = {below = below, damage = damage} end)
end

-- exploit: +damage against a target that has the status
local exploits = {
	burn = {id = "pyre", icon = "flame", value = 1.2, en = "+20% damage against a burning target.", pt = "+20% de dano em alvo queimando."},
	poison = {id = "venomhunter", icon = "drop", value = 0.06, en = "+6% damage for each stack of venom on the target.", pt = "+6% de dano por stack de veneno no alvo."},
	chill = {id = "frostbite", icon = "crack", value = 1.2, en = "+20% damage against a target with frost or frozen.", pt = "+20% de dano em alvo com gelo ou congelado."},
	mark = {id = "prey", icon = "mark", value = 1.2, en = "+20% damage against a target with an elemental mark (before a reaction).", pt = "+20% de dano em alvo com marca elemental (antes de uma reacao)."}
}

function g.exploit(slot, name, kind)
	local def = exploits[kind]
	return node(slot, def.id, def.icon, name, 2, 30, def.en, def.pt, function(t)
		local new = {burn = t.exploit and t.exploit.burn, poison = t.exploit and t.exploit.poison, chill = t.exploit and t.exploit.chill, mark = t.exploit and t.exploit.mark}
		new[kind] = def.value
		t.exploit = new
	end)
end

function g.freeze(slot, name)
	return node(slot, "freeze", "crack", name, 2, 30, "Each enemy hit has a 20% chance to be frozen for 1 second (it cannot be frozen again for a while).",
		"Cada inimigo atingido tem 20% de chance de ficar congelado por 1 segundo (nao pode ser congelado de novo por um tempo).",
		function(t) t.freezeAll = {chance = 20, ms = 1000} end)
end

function g.screen(slot, name, percent, seconds)
	return node(slot, "screen", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.", function(t) screenPlus(t, percent, seconds) end)
end

function g.focus(slot, name, amp, critical, seconds)
	return node(slot, "focus", "sword", name, 2, 30, "+" .. amp .. "% damage and +" .. critical .. "% critical chance for " .. seconds .. " seconds after the cast.",
		"+" .. amp .. "% de dano e +" .. critical .. "% de critico por " .. seconds .. " segundos depois de usar.", function(t) focusPlus(t, amp, critical, seconds) end)
end

function g.haste(slot, name, seconds)
	return node(slot, "haste", "wing", name, 2, 30, "You gain haste for " .. seconds .. " seconds after the cast.", "Voce ganha haste por " .. seconds .. " segundos depois de usar.",
		function(t) hasten(t, seconds) end)
end

-- --- 1. Elemental Shot (spam spell) ---------------------------------------------------------------------------------------------------------
-- glyph A Frugal Quiver (refund), glyph B Sharpshot (far)
SpellTree.define("archer/elemental shot", {
	g.edge(1, "Steady Aim"), g.sniper(2, "Long Eye"), g.power(3, "Searing Tips"),
	g.reaction(4, "Chain Reactor"), g.cull(5, "Finishing Arrow", 35, 1.25), g.exploit(6, "Marked Prey", "mark"),

	branch("A", 7, "lighter", "shield", "Lighter Quiver", "The chance of getting the mana back goes up by 15%.", "A chance de recuperar a mana sobe 15%.",
		function(t) t.refund = {chance = t.refund.chance + 15} end),
	branch("A", 8, "sip", "drop", "Mana Sip", "You recover 1% of your maximum mana when the shot hits.", "Voce recupera 1% da sua mana maxima quando o tiro acerta.",
		function(t) t.manaHit = {percent = 1, targets = 3} end),
	branch("A", 9, "endless", "star", "Endless Quiver", "The chance of getting the mana back is 60%.", "A chance de recuperar a mana e de 60%.",
		function(t) t.refund = {chance = 60} end, true),

	branch("B", 10, "farsight", "star", "Farsight", "The distance bonus is 15% bigger.", "O bonus de distancia e 15% maior.",
		function(t) t.far = {distance = t.far.distance, damage = t.far.damage + 0.15} end),
	branch("B", 11, "eagle", "wing", "Eagle Eye", "The distance bonus works from 4 sqm instead of 5.", "O bonus de distancia vale a partir de 4 sqm em vez de 5.",
		function(t) t.far = {distance = 4, damage = t.far.damage} end),
	branch("B", 12, "creed", "star", "Sniper's Creed", "The distance bonus is 35% bigger and works from 4 sqm.", "O bonus de distancia e 35% maior e vale a partir de 4 sqm.",
		function(t) t.far = {distance = 4, damage = t.far.damage + 0.35} end, true)
}, {icon = "sword"})

-- --- 2. Piercing Arrow ----------------------------------------------------------------------------------------------------------------------
-- glyph A Longbow Pierce (long), glyph B Hunter's Tempo (tempo)
SpellTree.define("archer/piercing arrow", {
	g.edge(1, "Heavy Shaft"), g.sniper(2, "Long Draw"), g.shred(3, "Armor Piercer", 1),
	g.stack(4, "Overdose"), g.exploit(5, "Pyre Hunter", "burn"), g.freeze(6, "Frozen Tips"),

	branch("A", 7, "heavier", "sword", "Heavier Arrowhead", "The arrow deals 15% more damage.", "A flecha causa 15% a mais de dano.",
		function(t) t.long = {length = t.long.length, damage = t.long.damage + 0.15} end),
	branch("A", 8, "flight", "wing", "Fletched Flight", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "skewer", "star", "Skewer", "The arrow deals 30% more damage and the monsters hit lose 15% more resistance for 6 seconds.",
		"A flecha causa 30% a mais de dano e os monstros atingidos perdem 15% a mais de resistencia por 6 segundos.",
		function(t) t.long = {length = t.long.length, damage = t.long.damage + 0.3} shred(t, 15, 6) end, true),

	branch("B", 10, "swift", "burst", "Swift Hunter", "The tempo gives 8% more damage.", "O tempo da 8% a mais de dano.",
		function(t) t.tempo = {amp = t.tempo.amp + 8, critical = t.tempo.critical, duration = t.tempo.duration} end),
	branch("B", 11, "keen", "star", "Keen Eye", "The tempo gives 10% more critical chance.", "O tempo da 10% a mais de critico.",
		function(t) t.tempo = {amp = t.tempo.amp, critical = t.tempo.critical + 10, duration = t.tempo.duration} end),
	branch("B", 12, "rhythm", "star", "Hunter's Rhythm", "The tempo gives 10% more damage and critical chance and lasts 4 seconds longer.", "O tempo da 10% a mais de dano e critico e dura 4 segundos a mais.",
		function(t) t.tempo = {amp = t.tempo.amp + 10, critical = t.tempo.critical + 10, duration = t.tempo.duration + 4000} end, true)
}, {icon = "star"})

-- --- 3. Twin Shot ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Triple Shot (triple), glyph B Leeching Arrow (leech)
SpellTree.define("archer/twin shot", {
	g.edge(1, "Matched Pair"), g.power(2, "Searing Tips"), g.thrift(3, "Thrifty Quiver"),
	g.reaction(4, "Chain Reactor"), g.exploit(5, "Venom Hunter", "poison"), g.stack(6, "Overdose"),

	branch("A", 7, "steady", "sword", "Steady Hands", "Each arrow deals 15% more damage.", "Cada flecha causa 15% a mais de dano.",
		function(t) t.triple = {damage = t.triple.damage * 1.15} end),
	branch("A", 8, "barbed", "crack", "Barbed Heads", "The monsters hit lose 8% resistance for 5 seconds.", "Os monstros atingidos perdem 8% de resistencia por 5 segundos.",
		function(t) shred(t, 8, 5) end),
	branch("A", 9, "volley", "star", "Volley", "Each arrow deals 40% more damage and every status gets one extra stack.", "Cada flecha causa 40% a mais de dano e todo status ganha 1 stack extra.",
		function(t) t.triple = {damage = t.triple.damage * 1.4} add(t, "extraStack", 1) end, true),

	branch("B", 10, "hungrier", "drop", "Hungrier Arrows", "Each arrow heals 1% more of your maximum health.", "Cada flecha cura 1% a mais da sua vida maxima.",
		function(t) t.leech = {percent = t.leech.percent + 1} end),
	branch("B", 11, "manaarrow", "drop", "Mana Arrows", "You recover 1% of your maximum mana when the arrows hit.", "Voce recupera 1% da sua mana maxima quando as flechas acertam.",
		function(t) t.manaHit = {percent = 1, targets = 3} end),
	branch("B", 12, "kiss", "star", "Vampire Arrows", "Each arrow heals 3% more of your maximum health.", "Cada flecha cura 3% a mais da sua vida maxima.",
		function(t) t.leech = {percent = t.leech.percent + 3} end, true)
}, {icon = "burst"})

-- --- 4. Elemental Trap ----------------------------------------------------------------------------------------------------------------------
-- glyph A Lasting Trap (lasting), glyph B Sticky Net (net)
SpellTree.define("archer/elemental trap", {
	g.edge(1, "Potent Trap"), g.long(2, "Lingering Elements"), g.shred(3, "Rotting Snare", 1),
	g.freeze(4, "Snap Trap"), g.stack(5, "Toxic Spores"), g.exploit(6, "Frostbite", "chill"),

	branch("A", 7, "snare", "wing", "Longer Snare", "The trap lasts 4 seconds longer.", "A armadilha dura 4 segundos a mais.",
		function(t) t.lasting = {duration = t.lasting.duration + 4, damage = t.lasting.damage} end),
	branch("A", 8, "barbedsnare", "crack", "Barbed Snare", "The trap hurts 20% more each second.", "A armadilha causa 20% a mais de dano por segundo.",
		function(t) t.lasting = {duration = t.lasting.duration, damage = t.lasting.damage + 0.2} end),
	branch("A", 9, "deathtrap", "star", "Death Trap", "The trap lasts 4 seconds longer and hurts 40% more each second.", "A armadilha dura 4 segundos a mais e causa 40% a mais de dano por segundo.",
		function(t) t.lasting = {duration = t.lasting.duration + 4, damage = t.lasting.damage + 0.4} end, true),

	branch("B", 10, "stickier", "crack", "Stickier Net", "The slow is 20% stronger.", "A lentidao e 20% mais forte.",
		function(t) t.net = {percent = t.net.percent + 0.2, duration = t.net.duration} end),
	branch("B", 11, "longnet", "wing", "Long Net", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.",
		function(t) t.net = {percent = t.net.percent, duration = t.net.duration + 2000} end),
	branch("B", 12, "iron", "star", "Iron Net", "The slow becomes 80% and the monsters caught lose 15% resistance for 6 seconds.", "A lentidao passa a 80% e os monstros presos perdem 15% de resistencia por 6 segundos.",
		function(t) t.net = {percent = 0.8, duration = t.net.duration} shred(t, 15, 6) end, true)
}, {icon = "crack"})

-- --- 5. Disengage ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Rolling Retreat (retreat), glyph B Smoke Veil (veil)
SpellTree.define("archer/disengage", {
	g.edge(1, "Parting Shot"), g.thrift(2, "Thrifty Roll"), g.mend(3, "Quick Breath", 5),
	g.screen(4, "Smoke Screen", 15, 4), g.focus(5, "Predator's Retreat", 8, 8, 6), g.haste(6, "Quickstep", 3),

	branch("A", 7, "heels", "wing", "Spry Heels", "The haste after the jump lasts 2 seconds longer.", "O haste depois do salto dura 2 segundos a mais.",
		function(t) t.retreat = {distance = t.retreat.distance, haste = t.retreat.haste + 2000} end),
	branch("A", 8, "momentum", "sword", "Momentum", "+6% damage and +6% critical chance for 6 seconds after the jump.", "+6% de dano e +6% de critico por 6 segundos depois do salto.",
		function(t) focusPlus(t, 6, 6, 6) end),
	branch("A", 9, "phantom", "star", "Phantom Roll", "The haste lasts 3 seconds longer and you take 20% less damage for 5 seconds.", "O haste dura 3 segundos a mais e voce recebe 20% menos dano por 5 segundos.",
		function(t) t.retreat = {distance = t.retreat.distance, haste = t.retreat.haste + 3000} screenPlus(t, 20, 5) end, true),

	branch("B", 10, "thickersmoke", "shield", "Thicker Smoke", "The veil blocks 8% more damage.", "O veu bloqueia 8% a mais de dano.",
		function(t) t.veil = {percent = t.veil.percent + 8, duration = t.veil.duration} end),
	branch("B", 11, "lingersmoke", "wing", "Lingering Smoke", "The veil lasts 3 seconds longer.", "O veu dura 3 segundos a mais.",
		function(t) t.veil = {percent = t.veil.percent, duration = t.veil.duration + 3000} end),
	branch("B", 12, "impenetrable", "star", "Impenetrable", "The veil blocks 12% more damage and you heal 10% of your maximum health.", "O veu bloqueia 12% a mais de dano e voce cura 10% da sua vida maxima.",
		function(t) t.veil = {percent = t.veil.percent + 12, duration = t.veil.duration} add(t, "mend", 10) end, true)
}, {icon = "wing"})

-- --- 6. Arrow Fan ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Fan (wide), glyph B Scatter Shot (scatter)
SpellTree.define("archer/arrow fan", {
	g.edge(1, "Broad Heads"), g.slow(2, "Entangling Arrows", 0.3, 2), g.shred(3, "Splintering Fan", 1),
	g.cull(4, "Culling Fan", 35, 1.25), g.exploit(5, "Marked Prey", "mark"), g.reaction(6, "Chain Reactor"),

	branch("A", 7, "wideedge", "sword", "Wider Edge", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("A", 8, "searing", "flame", "Searing Fan", "Burn and venom deal 25% more damage per second.", "Queimadura e veneno causam 25% a mais de dano por segundo.",
		function(t) t.statusPower = (t.statusPower or 1) + 0.25 end),
	branch("A", 9, "hail", "star", "Hailstorm", "+25% damage and every status gets one extra stack.", "+25% de dano e todo status ganha 1 stack extra.",
		function(t) mult(t, 1.25) add(t, "extraStack", 1) end, true),

	branch("B", 10, "scatterslow", "crack", "Herding Shot", "The creatures hit are slowed by 30% for 3 seconds.", "As criaturas atingidas ficam 30% mais lentas por 3 segundos.",
		function(t) t.slowAll = {percent = 0.3, duration = 3000} end),
	branch("B", 11, "scatterbreak", "crack", "Armor Scatter", "The monsters hit lose 10% resistance for 6 seconds.", "Os monstros atingidos perdem 10% de resistencia por 6 segundos.",
		function(t) shred(t, 10, 6) end),
	branch("B", 12, "pinning", "star", "Pinning Shot", "Each creature hit has a 35% chance to be frozen for 1 second, and +10% damage.", "Cada criatura atingida tem 35% de chance de ficar congelada por 1 segundo, e +10% de dano.",
		function(t) t.freezeAll = {chance = 35, ms = 1000} mult(t, 1.1) end, true)
}, {icon = "spread"})

-- --- 7. Rain of Arrows ----------------------------------------------------------------------------------------------------------------------
-- glyph A Storm of Arrows (storm), glyph B Armor-Piercing Rain (pierce)
SpellTree.define("archer/rain of arrows", {
	g.edge(1, "Heavy Rain"), g.siphon(2, "Quiver Sip"), g.slow(3, "Mud Rain", 0.3, 2),
	g.stack(4, "Overdose"), g.reaction(5, "Chain Reactor"), g.exploit(6, "Venom Hunter", "poison"),

	branch("A", 7, "denser", "burst", "Denser Storm", "Each hit deals 10% more damage.", "Cada acerto causa 10% a mais de dano.",
		function(t) t.storm = {ticks = t.storm.ticks, damage = t.storm.damage * 1.1} end),
	branch("A", 8, "widesky", "sword", "Heavy Sky", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "monsoon", "star", "Arrow Monsoon", "3 more hits in the same time.", "Mais 3 acertos no mesmo tempo.",
		function(t) t.storm = {ticks = t.storm.ticks + 3, damage = t.storm.damage} end, true),

	branch("B", 10, "sharperrain", "crack", "Sharper Rain", "The monsters lose 8% more resistance.", "Os monstros perdem 8% a mais de resistencia.",
		function(t) t.pierce = {percent = t.pierce.percent + 8, duration = t.pierce.duration} end),
	branch("B", 11, "lingerrain", "wing", "Lingering Rain", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.",
		function(t) t.pierce = {percent = t.pierce.percent, duration = t.pierce.duration + 4000} end),
	branch("B", 12, "armorrain", "star", "Armor Rain", "The monsters lose 12% more resistance for 4 seconds longer.", "Os monstros perdem 12% a mais de resistencia por 4 segundos a mais.",
		function(t) t.pierce = {percent = t.pierce.percent + 12, duration = t.pierce.duration + 4000} end, true)
}, {icon = "drop"})

-- --- 8. Elemental Surge (buff) --------------------------------------------------------------------------------------------------------------
-- glyph A Swift Surge (haste), glyph B Warding Surge (ward)
SpellTree.define("archer/elemental surge", {
	g.lengthen(1, "Long Surge"), g.thrift(2, "Thrifty Surge"), g.mend(3, "Surge Breath", 5),
	g.focus(4, "Elemental Focus", 8, 8, 8), g.screen(5, "Elemental Screen", 10, 6), g.haste(6, "Quick Surge", 3),

	branch("A", 7, "longerpace", "wing", "Lasting Pace", "The surge lasts 25% longer.", "O surge dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 8, "hotblood", "sword", "Hot Blood", "+6% damage and +6% critical chance for 8 seconds after the cast.", "+6% de dano e +6% de critico por 8 segundos depois de usar.",
		function(t) focusPlus(t, 6, 6, 8) end),
	branch("A", 9, "wildfire", "star", "Wildfire Pace", "The surge lasts 25% longer and you gain +10% damage for 8 seconds.", "O surge dura 25% mais e voce ganha +10% de dano por 8 segundos.",
		function(t) lengthen(t) focusPlus(t, 10, 0, 8) end, true),

	branch("B", 10, "thickerward", "shield", "Thicker Ward", "The ward blocks 8% more damage.", "A protecao bloqueia 8% a mais de dano.",
		function(t) t.ward = {percent = t.ward.percent + 8} end),
	branch("B", 11, "lastingward", "wing", "Lasting Ward", "The surge lasts 25% longer.", "O surge dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "aegis", "star", "Elemental Aegis", "The ward blocks 12% more damage and you heal 10% of your maximum health.", "A protecao bloqueia 12% a mais de dano e voce cura 10% da sua vida maxima.",
		function(t) t.ward = {percent = t.ward.percent + 12} add(t, "mend", 10) end, true)
}, {icon = "star"})

-- --- 9. Overcharge Shot ---------------------------------------------------------------------------------------------------------------------
-- glyph A Unflinching Charge (steady), glyph B Quick Charge (quick)
SpellTree.define("archer/overcharge shot", {
	g.edge(1, "Heavy Charge"), g.sniper(2, "Long Charge"), g.thrift(3, "Thrifty Charge"),
	g.cull(4, "Killing Shot", 40, 1.3), g.exploit(5, "Pyre Hunter", "burn"), g.reaction(6, "Chain Reactor"),

	branch("A", 7, "firmer", "shield", "Firmer Stance", "The charge blocks 8% more damage.", "A carga bloqueia 8% a mais de dano.",
		function(t) t.steady = {percent = t.steady.percent + 8} end),
	branch("A", 8, "calm", "drop", "Calm Breath", "You heal 6% of your maximum health when you cast it.", "Voce cura 6% da sua vida maxima ao usar a magia.",
		function(t) add(t, "mend", 6) end),
	branch("A", 9, "unshakeable", "star", "Unshakeable", "The charge blocks 12% more damage and you take 15% less damage for 5 seconds after it.", "A carga bloqueia 12% a mais de dano e voce recebe 15% menos dano por 5 segundos depois dela.",
		function(t) t.steady = {percent = t.steady.percent + 12} screenPlus(t, 15, 5) end, true),

	branch("B", 10, "faster", "wing", "Faster Draw", "The charge takes 0.45 second.", "A carga leva 0,45 segundo.", function(t) t.quick = {charge = 450} end),
	branch("B", 11, "heavyquick", "sword", "Heavy Release", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "instant", "star", "Instant Release", "The charge takes 0.3 second and the shot deals 15% more damage.", "A carga leva 0,3 segundo e o tiro causa 15% a mais de dano.",
		function(t) t.quick = {charge = 300} mult(t, 1.15) end, true)
}, {icon = "bolt"})

-- --- 10. Convergence ------------------------------------------------------------------------------------------------------------------------
-- glyph A Prismatic Burst (burst), glyph B Harmonic Mark (mark)
SpellTree.define("archer/convergence", {
	g.edge(1, "Prism Edge"), g.power(2, "Searing Tips"), g.siphon(3, "Prism Sip"),
	node(4, "reactor", "bolt", "Resonance Master", 2, 30, "The elemental reactions deal 50% more damage.", "As reacoes elementais causam 50% a mais de dano.",
		function(t) t.reaction = (t.reaction or 1) * 1.5 end),
	g.stack(5, "Overdose"), g.exploit(6, "Marked Prey", "mark"),

	branch("A", 7, "wider", "burst", "Wider Burst", "The explosion deals 15% more of the damage to the others.", "A explosao causa 15% a mais do dano nos outros.",
		function(t) t.burst = {share = t.burst.share + 0.15} end),
	branch("A", 8, "shatterburst", "crack", "Shattering Burst", "The monsters hit lose 8% resistance for 6 seconds.", "Os monstros atingidos perdem 8% de resistencia por 6 segundos.",
		function(t) shred(t, 8, 6) end),
	branch("A", 9, "nova", "star", "Prismatic Nova", "The explosion deals 80% of the damage to the others.", "A explosao causa 80% do dano nos outros.",
		function(t) t.burst = {share = 0.8} end, true),

	branch("B", 10, "deepermark", "mark", "Deeper Mark", "The target loses 8% more resistance.", "O alvo perde 8% a mais de resistencia.",
		function(t) t.mark = {percent = t.mark.percent + 8, duration = t.mark.duration} end),
	branch("B", 11, "longmark", "wing", "Lasting Mark", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.",
		function(t) t.mark = {percent = t.mark.percent, duration = t.mark.duration + 4000} end),
	branch("B", 12, "harmony", "star", "Perfect Harmony", "The target loses 12% more resistance and the elemental reactions deal 50% more damage.", "O alvo perde 12% a mais de resistencia e as reacoes elementais causam 50% a mais de dano.",
		function(t) t.mark = {percent = t.mark.percent + 12, duration = t.mark.duration} t.reaction = (t.reaction or 1) * 1.5 end, true)
}, {icon = "meteor"})

-- --- 11. Arrow Tempest ----------------------------------------------------------------------------------------------------------------------
-- glyph A Relentless Tempest (relentless), glyph B Rising Gale (rising)
SpellTree.define("archer/arrow tempest", {
	g.edge(1, "Gale Edge"), g.thrift(2, "Thrifty Gale"), g.long(3, "Lingering Elements"),
	g.stack(4, "Overdose"), g.cull(5, "Culling Gale", 35, 1.25), g.freeze(6, "Frozen Gale"),

	branch("A", 7, "bouncier", "spread", "Bouncier Arrow", "The arrow bounces 2 more times.", "A flecha ricocheteia mais 2 vezes.",
		function(t) t.relentless = {bounces = t.relentless.bounces + 2, falloff = t.relentless.falloff} end),
	branch("A", 8, "keeps", "burst", "Keeps Its Edge", "The arrow loses less damage on each bounce (4% instead of 7%).", "A flecha perde menos dano a cada ricochete (4% em vez de 7%).",
		function(t) t.relentless = {bounces = t.relentless.bounces, falloff = 0.96} end),
	branch("A", 9, "eternal", "star", "Eternal Storm", "3 more bounces and only 2% of the damage lost on each one.", "Mais 3 ricochetes e so 2% do dano perdido em cada um.",
		function(t) t.relentless = {bounces = t.relentless.bounces + 3, falloff = 0.98} end, true),

	branch("B", 10, "risinger", "sword", "Fiercer Gale", "The gale gives 8% more damage.", "A ventania da 8% a mais de dano.",
		function(t) t.rising = {amp = t.rising.amp + 8, critical = t.rising.critical, duration = t.rising.duration} end),
	branch("B", 11, "longgale", "wing", "Lasting Gale", "The gale lasts 4 seconds longer.", "A ventania dura 4 segundos a mais.",
		function(t) t.rising = {amp = t.rising.amp, critical = t.rising.critical, duration = t.rising.duration + 4000} end),
	branch("B", 12, "eye", "star", "Eye of the Storm", "The gale gives 12% more damage, 10% more critical chance and haste for 4 seconds.", "A ventania da 12% a mais de dano, 10% a mais de critico e haste por 4 segundos.",
		function(t) t.rising = {amp = t.rising.amp + 12, critical = t.rising.critical + 10, duration = t.rising.duration} hasten(t, 4) end, true)
}, {icon = "spread"})

-- --- 12. Elemental Avatar (buff) ------------------------------------------------------------------------------------------------------------
-- glyph A Radiant Avatar (radiant), glyph B Living Element (regen)
SpellTree.define("archer/elemental avatar", {
	g.lengthen(1, "Long Avatar"), g.thrift(2, "Thrifty Avatar"), g.mend(3, "Avatar Breath", 5),
	g.focus(4, "Elemental Fury", 8, 8, 8), g.screen(5, "Elemental Skin", 10, 8), g.stack(6, "Ascended"),

	branch("A", 7, "brighter", "sword", "Brighter Avatar", "The avatar gives 8% more damage.", "O avatar da 8% a mais de dano.",
		function(t) t.radiant = {amp = t.radiant.amp + 8, critical = t.radiant.critical} end),
	branch("A", 8, "keeneye", "burst", "Keen Avatar", "The avatar gives 10% more critical chance.", "O avatar da 10% a mais de critico.",
		function(t) t.radiant = {amp = t.radiant.amp, critical = t.radiant.critical + 10} end),
	branch("A", 9, "lord", "star", "Prism Lord", "The avatar gives 12% more damage, 10% more critical chance and lasts 25% longer.", "O avatar da 12% a mais de dano, 10% a mais de critico e dura 25% mais.",
		function(t) t.radiant = {amp = t.radiant.amp + 12, critical = t.radiant.critical + 10} lengthen(t) end, true),

	branch("B", 10, "livingmore", "drop", "Richer Element", "You recover 0.5% more of your maximum health per second.", "Voce recupera 0,5% a mais da sua vida maxima por segundo.",
		function(t) t.regen = {percent = t.regen.percent + 0.5} end),
	branch("B", 11, "livinglong", "wing", "Lasting Element", "The avatar lasts 25% longer.", "O avatar dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "living", "star", "Living Elements", "You recover 1% more of your maximum health per second and heal 12% when you cast it.", "Voce recupera 1% a mais da vida por segundo e cura 12% ao usar.",
		function(t) t.regen = {percent = t.regen.percent + 1} add(t, "mend", 12) end, true)
}, {icon = "star"})

-- --- 13. Spirit Falcon (buff) -----------------------------------------------------------------------------------------------------------------
-- glyph A Twin Falcons (fast), glyph B Falcon's Focus (focus)
SpellTree.define("archer/spirit falcon", {
	g.lengthen(1, "Long Hunt"), g.thrift(2, "Thrifty Falcon"), g.power(3, "Searing Talons"),
	g.focus(4, "Hawk's Gaze", 8, 8, 8), g.reaction(5, "Chain Reactor"), g.stack(6, "Overdose"),

	branch("A", 7, "swifter", "wing", "Swifter Wings", "The falcon strikes every 0.85 second.", "O falcao ataca a cada 0,85 segundo.",
		function(t) t.fast = {interval = 850} end),
	branch("A", 8, "talons", "sword", "Sharp Talons", "The falcon deals 12% more damage.", "O falcao causa 12% a mais de dano.", function(t) mult(t, 1.12) end),
	branch("A", 9, "swarm", "star", "Falcon Swarm", "The falcon strikes every 0.7 second and deals 10% more damage.", "O falcao ataca a cada 0,7 segundo e causa 10% a mais de dano.",
		function(t) t.fast = {interval = 700} mult(t, 1.1) end, true),

	branch("B", 10, "keenfocus", "sword", "Keener Focus", "The focus gives 6% more damage.", "O foco da 6% a mais de dano.",
		function(t) t.focus = {amp = t.focus.amp + 6, critical = t.focus.critical} end),
	branch("B", 11, "steadyfocus", "burst", "Steady Focus", "The focus gives 8% more critical chance.", "O foco da 8% a mais de critico.",
		function(t) t.focus = {amp = t.focus.amp, critical = t.focus.critical + 8} end),
	branch("B", 12, "hawkeye", "star", "Hawk's Eye", "The focus gives 10% more damage and critical chance.", "O foco da 10% a mais de dano e de critico.",
		function(t) t.focus = {amp = t.focus.amp + 10, critical = t.focus.critical + 10} end, true)
}, {icon = "mark"})

-- --- 14. Perfect Shot -----------------------------------------------------------------------------------------------------------------------
-- glyph A Deadeye (execute), glyph B Hunter's Rush (rush)
SpellTree.define("archer/perfect shot", {
	g.edge(1, "Perfect Edge"), g.sniper(2, "Far Sight"), g.thrift(3, "Thrifty Shot"),
	g.exploit(4, "Marked Prey", "mark"), g.cull(5, "Mercy Shot", 40, 1.25), g.reaction(6, "Chain Reactor"),

	branch("A", 7, "wider", "skull", "Wider Sights", "The execute starts at 38% health instead of 30%.", "O execute comeca em 38% de vida em vez de 30%.",
		function(t) t.execute = {below = t.execute.below + 8, damage = t.execute.damage} end),
	branch("A", 8, "heavier", "sword", "Heavier Bolt", "The execute deals 25% more damage.", "O execute causa 25% a mais de dano.",
		function(t) t.execute = {below = t.execute.below, damage = t.execute.damage + 0.25} end),
	branch("A", 9, "sentence", "star", "Deadeye Sentence", "The execute starts at 45% health and deals 2.2x damage.", "O execute comeca em 45% de vida e causa 2,2x de dano.",
		function(t) t.execute = {below = 45, damage = 2.2} end, true),

	branch("B", 10, "moremana", "drop", "Mana Hunter", "A kill gives back 25% more of the mana cost.", "Uma morte devolve 25% a mais da mana da magia.",
		function(t) t.rush = {mana = t.rush.mana + 25, haste = t.rush.haste} end),
	branch("B", 11, "longrush", "wing", "Long Rush", "The haste after the kill lasts 2 seconds longer.", "O haste depois da morte dura 2 segundos a mais.",
		function(t) t.rush = {mana = t.rush.mana, haste = t.rush.haste + 2000} end),
	branch("B", 12, "triumph", "star", "Hunter's Triumph", "A kill gives back 25% more of the mana cost, 3 more seconds of haste and 5% of your maximum mana.", "Uma morte devolve 25% a mais da mana da magia, 3 segundos a mais de haste e 5% da sua mana maxima.",
		function(t) t.rush = {mana = t.rush.mana + 25, haste = t.rush.haste + 3000} t.slain = {mana = 5} end, true)
}, {icon = "star"})
