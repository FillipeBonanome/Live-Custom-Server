-- Skill trees of the 16 Assassin spells (keys "assassin/<script>"; the Nightblade shares them). Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Assassin different: MOMENTUM, the MARK, bleeding / poison, stealth and mana. The nodes write the GENERIC fields
-- described in data/lib/374-assassin.lua ("Tree: generic fields"); Assassin.hit / cast / strike read them.
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"edge", "perStack", "dual", "ambush", "opener", "cull", "rot", "surrounded", "mark", "bleedOn", "poisonOn", "refund", "manaHit",
	"sede", "momentumGain", "mend", "dodgeBuff", "edgeBuff", "cloakCast", "hasteCast", "lengthen", "keep", "slain", "slowAll", "stunAll",
	"doubleAt", "dotPlus", "cloak",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"flurry", "momentum", "longDodge", "paralyze", "bleed", "leech", "poison", "resist", "cutDamage", "ticks", "spread", "buff", "side",
	"linger", "wide", "heal", "execute", "bounty", "below", "reaper", "haste", "lethal", "splash", "count", "duration", "challenge", "swift", "guard"}) do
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

local function dodgePlus(t, percent, seconds) bump(t, "dodgeBuff", {percent = 0, duration = seconds * 1000}, {percent = percent}) end
local function edgePlus(t, critical, amp, seconds) bump(t, "edgeBuff", {critical = 0, amp = 0, duration = seconds * 1000}, {critical = critical, amp = amp}) end
local function markPlus(t, percent, seconds) bump(t, "mark", {percent = 0, duration = seconds * 1000}, {percent = percent}) end

-- kills: momentum / mana add up, haste and invisibility keep the longest
local function slain(t, key, value)
	local old = t.slain or {}
	local new = {momentum = old.momentum, haste = old.haste, mana = old.mana, invisible = old.invisible}
	if(key == "momentum" or key == "mana") then
		new[key] = (new[key] or 0) + value
	else
		new[key] = math.max(new[key] or 0, value)
	end

	t.slain = new
end

local function stun(t, chance, ms) t.stunAll = {chance = math.max(t.stunAll and t.stunAll.chance or 0, chance), ms = math.max(t.stunAll and t.stunAll.ms or 0, ms)} end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "sword", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.",
		function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.tempo(slot, name)
	return node(slot, "tempo", "burst", name, 1, 15, "+4% damage for each Momentum stack you have when you cast it.",
		"+4% de dano por stack de Momentum que voce tiver ao usar a magia.", function(t) add(t, "perStack", 4) end)
end

function g.thrift(slot, name)
	return node(slot, "thrift", "shield", name, 1, 15, "25% of the mana cost of the spell comes back.", "25% da mana gasta na magia volta.",
		function(t) add(t, "refund", 25) end)
end

function g.siphon(slot, name)
	return node(slot, "siphon", "drop", name, 1, 15, "You recover 1% of your maximum mana for each enemy hit (up to 3).",
		"Voce recupera 1% da sua mana maxima por inimigo atingido (ate 3).", function(t) t.manaHit = {percent = 1, targets = 3} end)
end

function g.leech(slot, name)
	return node(slot, "leech", "drop", name, 1, 15, "You recover 1.5% of your maximum health for each enemy hit (up to 3).",
		"Voce recupera 1,5% da sua vida maxima por inimigo atingido (ate 3).", function(t) t.sede = {percent = 1.5, targets = 3} end)
end

function g.dual(slot, name)
	return node(slot, "dual", "sword", name, 1, 10, "+15% damage while you wield two swords.", "+15% de dano enquanto voce usar duas espadas.",
		function(t) t.dual = 1.15 end)
end

function g.mark(slot, name, tier)
	local percent, seconds = tier == 1 and 8 or 10, tier == 1 and 6 or 8
	return node(slot, "mark", "mark", name, tier, tier == 1 and 15 or 30,
		"MARK: the enemies hit take " .. percent .. "% more damage from you for " .. seconds .. " seconds.",
		"MARCA: os inimigos atingidos recebem " .. percent .. "% a mais de dano seu por " .. seconds .. " segundos.",
		function(t) markPlus(t, percent, seconds) end)
end

function g.bleedOn(slot, name)
	return node(slot, "rend", "drop", name, 1, 15, "The enemies hit bleed for 12% of the damage of the spell per second, for 4 seconds.",
		"Os inimigos atingidos sangram por 12% do dano da magia por segundo, por 4 segundos.", function(t) t.bleedOn = {percent = 12, ticks = 4} end)
end

function g.poisonOn(slot, name)
	return node(slot, "toxin", "drop", name, 1, 15, "The enemies hit are poisoned for 40% of the damage of the spell, over 4 seconds.",
		"Os inimigos atingidos sao envenenados por 40% do dano da magia, ao longo de 4 segundos.", function(t) t.poisonOn = {percent = 40, ticks = 4} end)
end

function g.slow(slot, name, percent, seconds)
	return node(slot, "slow", "crack", name, 1, 15, "The enemies hit are slowed by " .. math.floor(percent * 100) .. "% for " .. seconds .. " seconds.",
		"Os inimigos atingidos ficam " .. math.floor(percent * 100) .. "% mais lentos por " .. seconds .. " segundos.",
		function(t) t.slowAll = {percent = percent, duration = seconds * 1000} end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The buffs of the spell last 25% longer.", "Os buffs da magia duram 25% mais.", function(t) lengthen(t) end)
end

function g.momentum(slot, name, stacks, tier)
	return node(slot, "gain", "burst", name, tier or 1, tier == 2 and 30 or 15, "The spell gives " .. stacks .. " extra Momentum stack" .. (stacks > 1 and "s" or "") .. ".",
		"A magia da " .. stacks .. " stack" .. (stacks > 1 and "s" or "") .. " extra" .. (stacks > 1 and "s" or "") .. " de Momentum.", function(t) add(t, "momentumGain", stacks) end)
end

function g.ambush(slot, name)
	return node(slot, "ambush", "skull", name, 2, 30, "+25% damage when you are behind or at the side of the target.", "+25% de dano quando voce estiver atras ou ao lado do alvo.",
		function(t) t.ambush = 1.25 end)
end

function g.opener(slot, name)
	return node(slot, "opener", "sword", name, 2, 30, "+30% damage against a target with 90% health or more.", "+30% de dano em alvo com 90% de vida ou mais.",
		function(t) t.opener = 1.3 end)
end

function g.cull(slot, name, below, damage)
	local percent = math.floor((damage - 1) * 100 + 0.5)
	return node(slot, "cull", "skull", name, 2, 30, "+" .. percent .. "% damage against a target with " .. below .. "% health or less.",
		"+" .. percent .. "% de dano em alvo com " .. below .. "% de vida ou menos.", function(t) t.cull = {below = below, damage = damage} end)
end

function g.rot(slot, name)
	return node(slot, "rot", "spread", name, 2, 30, "+15% damage against a target that is bleeding or poisoned.", "+15% de dano em alvo sangrando ou envenenado.",
		function(t) t.rot = 1.15 end)
end

function g.surrounded(slot, name)
	return node(slot, "surrounded", "spread", name, 2, 30, "+6% damage for each enemy within 2 sqm of you (up to 5).", "+6% de dano por inimigo a ate 2 sqm de voce (ate 5).",
		function(t) t.surrounded = {percent = 6, max = 5} end)
end

function g.keep(slot, name)
	return node(slot, "keep", "wing", name, 2, 30, "The spell gives back half of the Momentum stacks it spends (the damage still counts all of them).",
		"A magia devolve metade dos stacks de Momentum que gasta (o dano ainda conta todos).", function(t) t.keep = 0.5 end)
end

function g.trophy(slot, name, stacks)
	return node(slot, "trophy", "burst", name, 2, 30, "Each kill with the spell gives " .. stacks .. " Momentum stacks.", "Cada morte com a magia da " .. stacks .. " stacks de Momentum.",
		function(t) slain(t, "momentum", stacks) end)
end

function g.rush(slot, name)
	return node(slot, "rush", "wing", name, 2, 30, "Killing an enemy with the spell gives you haste for 3 seconds.", "Matar um inimigo com a magia da haste por 3 segundos.",
		function(t) slain(t, "haste", 3000) end)
end

function g.dodge(slot, name, percent, seconds)
	return node(slot, "dodge", "shield", name, 2, 30, "+" .. percent .. "% dodge for " .. seconds .. " seconds after the cast.",
		"+" .. percent .. "% de esquiva por " .. seconds .. " segundos depois de usar.", function(t) dodgePlus(t, percent, seconds) end)
end

function g.edgeBuff(slot, name, critical, amp, seconds)
	return node(slot, "killer", "sword", name, 2, 30, "+" .. critical .. "% critical chance and +" .. amp .. "% physical damage for " .. seconds .. " seconds after the cast.",
		"+" .. critical .. "% de chance de critico e +" .. amp .. "% de dano fisico por " .. seconds .. " segundos depois de usar.", function(t) edgePlus(t, critical, amp, seconds) end)
end

function g.cloak(slot, name, seconds)
	return node(slot, "cloak", "mark", name, 2, 30, "You turn invisible for " .. seconds .. " seconds when you cast it.", "Voce fica invisivel por " .. seconds .. " segundos ao usar a magia.",
		function(t) t.cloakCast = math.max(t.cloakCast or 0, seconds * 1000) end)
end

function g.mend(slot, name, percent, tier)
	return node(slot, "mend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "mend", percent) end)
end

-- --- 1. Quick Slash (spam spell) ---------------------------------------------------------------------------------------------------------
-- glyph A Rapid Flurry (flurry), glyph B Opening Cut (momentum)
SpellTree.define("assassin/quick slash", {
	g.edge(1, "Keen Edge"), g.tempo(2, "Rhythm"), g.thrift(3, "Light Touch"),
	g.opener(4, "First Blood"), g.momentum(5, "Quickening", 1, 2), g.cull(6, "Finishing Flick", 35, 1.25),

	branch("A", 7, "sequence", "sword", "Rapid Sequence", "The chance of a second cut goes up by 15%.", "A chance de um segundo corte sobe 15%.",
		function(t) t.flurry = {chance = t.flurry.chance + 15, percent = t.flurry.percent} end),
	branch("A", 8, "whirl", "burst", "Blade Whirl", "The second cut deals 25% more of the damage.", "O segundo corte causa 25% a mais do dano.",
		function(t) t.flurry = {chance = t.flurry.chance, percent = t.flurry.percent + 25} end),
	branch("A", 9, "storm", "star", "Storm of Steel", "Every slash cuts twice, the second one with 15% more damage.", "Todo golpe corta duas vezes, o segundo com 15% a mais de dano.",
		function(t) t.flurry = {chance = 100, percent = t.flurry.percent + 15} end, true),

	branch("B", 10, "instinct", "burst", "Honed Instinct", "The chance of 2 Momentum stacks goes up by 20%.", "A chance de 2 stacks de Momentum sobe 20%.",
		function(t) t.momentum = {chance = t.momentum.chance + 20, amount = t.momentum.amount} end),
	branch("B", 11, "breath", "wing", "Deep Breath", "The bonus gives 1 more stack.", "O bonus da 1 stack a mais.",
		function(t) t.momentum = {chance = t.momentum.chance, amount = t.momentum.amount + 1} end),
	branch("B", 12, "perpetual", "star", "Perpetual Motion", "Every slash gives 2 extra Momentum stacks.", "Todo golpe da 2 stacks extras de Momentum.",
		function(t) add(t, "momentumGain", 2) end, true)
}, {icon = "sword"})

-- --- 2. Shadow Step (no damage: utility) -------------------------------------------------------------------------------------------------
-- glyph A Fleeting Shade (longDodge), glyph B Lingering Fear (paralyze)
SpellTree.define("assassin/shadow step", {
	g.thrift(1, "Silent Feet"), g.momentum(2, "Quick Study", 1), g.slow(3, "Spooked", 0.3, 2),
	g.edgeBuff(4, "Predator's Gaze", 10, 8, 6), g.dodge(5, "Phantom Dodge", 20, 4), g.mark(6, "Hunter's Mark", 2),

	branch("A", 7, "dash", "wing", "Shadow Dash", "You gain haste for 3 seconds after the step.", "Voce ganha haste por 3 segundos depois do passo.",
		function(t) t.hasteCast = math.max(t.hasteCast or 0, 3000) end),
	branch("A", 8, "trail", "mark", "Smoke Trail", "You turn invisible for 1.5 seconds after the step.", "Voce fica invisivel por 1,5 segundo depois do passo.",
		function(t) t.cloakCast = math.max(t.cloakCast or 0, 1500) end),
	branch("A", 9, "ghost", "star", "Ghost Step", "Invisible for 3 seconds and +30% more dodge for 4 seconds after the step.", "Invisivel por 3 segundos e +30% de esquiva por 4 segundos depois do passo.",
		function(t) t.cloakCast = math.max(t.cloakCast or 0, 3000) dodgePlus(t, 30, 4) end, true),

	branch("B", 10, "deeper", "crack", "Deeper Fear", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.",
		function(t) t.paralyze = {percent = t.paralyze.percent, duration = t.paralyze.duration + 2000} end),
	branch("B", 11, "cold", "crack", "Cold Dread", "The slow is 20% stronger.", "A lentidao e 20% mais forte.",
		function(t) t.paralyze = {percent = t.paralyze.percent + 0.2, duration = t.paralyze.duration} end),
	branch("B", 12, "terror", "star", "Paralyzing Terror", "The target is paralyzed for 1.5 seconds and marked: +12% damage from you for 6 seconds.",
		"O alvo fica paralisado por 1,5 segundo e marcado: +12% de dano seu por 6 segundos.", function(t) stun(t, 100, 1500) markPlus(t, 12, 6) end, true)
}, {icon = "wing"})

-- --- 3. Twin Fang -----------------------------------------------------------------------------------------------------------------------
-- glyph A Serrated Fangs (bleed), glyph B Hungry Fangs (leech)
SpellTree.define("assassin/twin fang", {
	g.edge(1, "Sharp Fangs"), g.dual(2, "Matched Pair"), g.poisonOn(3, "Venom Coat"),
	g.ambush(4, "Flank Fangs"), g.rot(5, "Festering Fangs"), g.momentum(6, "Fang Dance", 1, 2),

	branch("A", 7, "deepfang", "drop", "Deep Fangs", "The bleeding of each cut is 20% stronger.", "O sangramento de cada corte e 20% mais forte.",
		function(t) t.bleed = {percent = t.bleed.percent + 20, ticks = t.bleed.ticks, interval = t.bleed.interval} end),
	branch("A", 8, "slowbleed", "wing", "Slow Bleed", "The bleeding lasts 3 seconds longer.", "O sangramento dura 3 segundos a mais.",
		function(t) t.bleed = {percent = t.bleed.percent, ticks = t.bleed.ticks + 3, interval = t.bleed.interval} end),
	branch("A", 9, "crimson", "star", "Crimson Fangs", "The bleeding is 40% stronger and lasts 2 seconds longer.", "O sangramento e 40% mais forte e dura 2 segundos a mais.",
		function(t) t.bleed = {percent = t.bleed.percent + 40, ticks = t.bleed.ticks + 2, interval = t.bleed.interval} end, true),

	branch("B", 10, "hungrier", "drop", "Hungrier Fangs", "Each cut heals 1.5% more of your maximum health.", "Cada corte cura 1,5% a mais da sua vida maxima.",
		function(t) t.leech = {percent = t.leech.percent + 1.5} end),
	branch("B", 11, "manafang", "drop", "Mana Fangs", "You recover 1% of your maximum mana for each enemy hit.", "Voce recupera 1% da sua mana maxima por inimigo atingido.",
		function(t) t.manaHit = {percent = 1, targets = 3} end),
	branch("B", 12, "kiss", "star", "Vampire's Kiss", "Each cut heals 3% more of your maximum health.", "Cada corte cura 3% a mais da sua vida maxima.",
		function(t) t.leech = {percent = t.leech.percent + 3} end, true)
}, {icon = "drop"})

-- --- 4. Venom Edge ----------------------------------------------------------------------------------------------------------------------
-- glyph A Lethal Dose (poison), glyph B Creeping Toxin (paralyze + resist)
SpellTree.define("assassin/venom edge", {
	g.edge(1, "Potent Edge"), g.tempo(2, "Rhythm"), g.thrift(3, "Thrifty Poison"),
	g.rot(4, "Weakened Prey"), g.trophy(5, "Toxic Trophy", 2), g.mark(6, "Tainted Mark", 2),

	branch("A", 7, "strong", "drop", "Strong Dose", "The poison hits 50% harder.", "O veneno causa 50% a mais de dano.",
		function(t) t.poison = {multiplier = t.poison.multiplier + 0.5, ticks = t.poison.ticks} end),
	branch("A", 8, "lasting", "wing", "Lasting Dose", "The poison lasts 4 seconds longer.", "O veneno dura 4 segundos a mais.",
		function(t) t.poison = {multiplier = t.poison.multiplier, ticks = t.poison.ticks + 4} end),
	branch("A", 9, "cocktail", "star", "Lethal Cocktail", "The poison hits twice as hard again and lasts 4 seconds longer.", "O veneno causa o dobro de dano de novo e dura 4 segundos a mais.",
		function(t) t.poison = {multiplier = t.poison.multiplier + 1, ticks = t.poison.ticks + 4} end, true),

	branch("B", 10, "numbing", "crack", "Numbing Toxin", "The slow is 15% stronger.", "A lentidao e 15% mais forte.",
		function(t) t.paralyze = {percent = t.paralyze.percent + 0.15, duration = t.paralyze.duration} end),
	branch("B", 11, "corroding", "crack", "Corroding Venom", "The target loses 8% more earth resistance for 4 seconds longer.", "O alvo perde 8% a mais de resistencia a terra por 4 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent + 8, duration = t.resist.duration + 4000} end),
	branch("B", 12, "total", "star", "Total Paralysis", "The slow becomes 60% and each enemy hit has a 25% chance to be paralyzed for 1.5 seconds.",
		"A lentidao passa a 60% e cada inimigo atingido tem 25% de chance de ficar paralisado por 1,5 segundo.",
		function(t) t.paralyze = {percent = 0.6, duration = t.paralyze.duration} stun(t, 25, 1500) end, true)
}, {icon = "star"})

-- --- 5. Bleeding Cut --------------------------------------------------------------------------------------------------------------------
-- glyph A Open Wound (cutDamage, ticks), glyph B Hemorrhage (spread)
SpellTree.define("assassin/bleeding cut", {
	g.edge(1, "Deeper Cut"), g.tempo(2, "Rhythm of Blood"), g.siphon(3, "Blood Scent"),
	g.rot(4, "Open Veins"), g.cull(5, "Opportunist", 35, 1.25),
	node(6, "sanguine", "burst", "Sanguine Rhythm", 2, 30, "The bleeding doubles with just 2 Momentum stacks (instead of 3).",
		"O sangramento dobra com apenas 2 stacks de Momentum (em vez de 3).", function(t) t.doubleAt = 2 end),

	branch("A", 7, "widecut", "sword", "Wide Cut", "The cut deals 20% more damage.", "O corte causa 20% a mais de dano.",
		function(t) t.cutDamage = t.cutDamage + 0.2 end),
	branch("A", 8, "lingering", "wing", "Lingering Wounds", "The bleeding lasts 3 seconds longer.", "O sangramento dura 3 segundos a mais.",
		function(t) t.ticks = t.ticks + 3 end),
	branch("A", 9, "exsang", "star", "Exsanguinate", "The bleeding hurts 50% more each second.", "O sangramento causa 50% a mais de dano por segundo.",
		function(t) t.dotPlus = 1.5 end, true),

	branch("B", 10, "wider", "spread", "Wider Spread", "The bleeding spreads 1 sqm further.", "O sangramento se espalha 1 sqm a mais.",
		function(t) t.spread = {range = t.spread.range + 1, percent = t.spread.percent} end),
	branch("B", 11, "virulent", "drop", "Virulent Spread", "The spread bleeding is 25% stronger.", "O sangramento espalhado e 25% mais forte.",
		function(t) t.spread = {range = t.spread.range, percent = t.spread.percent + 25} end),
	branch("B", 12, "pandemic", "star", "Pandemic", "The bleeding spreads 3 sqm with 100% of the damage.", "O sangramento se espalha por 3 sqm com 100% do dano.",
		function(t) t.spread = {range = 3, percent = 100} end, true)
}, {icon = "drop"})

-- --- 6. Backstab ------------------------------------------------------------------------------------------------------------------------
-- glyph A Assassin's Prey (buff), glyph B Shadowed Strike (side)
SpellTree.define("assassin/backstab", {
	g.edge(1, "Cruel Edge"), g.thrift(2, "Quiet Work"), g.tempo(3, "Rhythm"),
	g.opener(4, "Cold Open"), g.mark(5, "Marked for Death", 2), g.trophy(6, "Trophy", 2),

	branch("A", 7, "focus", "sword", "Sharp Focus", "+10% critical chance for 6 seconds after the blow.", "+10% de critico por 6 segundos depois do golpe.",
		function(t) edgePlus(t, 10, 0, 6) end),
	branch("A", 8, "poise", "burst", "Deadly Poise", "The blow gives 1 extra Momentum stack.", "O golpe da 1 stack extra de Momentum.",
		function(t) add(t, "momentumGain", 1) end),
	branch("A", 9, "perfect", "star", "Perfect Execution", "+30% damage and +10% more critical chance after the blow.", "+30% de dano e +10% a mais de critico depois do golpe.",
		function(t) mult(t, 1.3) edgePlus(t, 10, 0, 6) end, true),

	branch("B", 10, "slippery", "shield", "Slippery", "+20% dodge for 3 seconds after the blow.", "+20% de esquiva por 3 segundos depois do golpe.",
		function(t) dodgePlus(t, 20, 3) end),
	branch("B", 11, "shadowvenom", "drop", "Shadowed Venom", "The target is poisoned for 40% of the damage, over 5 seconds.", "O alvo e envenenado por 40% do dano, ao longo de 5 segundos.",
		function(t) t.poisonOn = {percent = 40, ticks = 5} end),
	branch("B", 12, "anywhere", "star", "Anywhere, Anytime", "+25% damage and the target is marked: +10% damage from you for 6 seconds.", "+25% de dano e o alvo e marcado: +10% de dano seu por 6 segundos.",
		function(t) mult(t, 1.25) markPlus(t, 10, 6) end, true)
}, {icon = "skull"})

-- --- 7. Smoke Bomb ----------------------------------------------------------------------------------------------------------------------
-- glyph A Choking Smoke (paralyze), glyph B Lingering Haze (linger)
SpellTree.define("assassin/smoke bomb", {
	g.edge(1, "Acrid Smoke"), g.thrift(2, "Cheap Smoke"),
	node(3, "thicker", "mark", "Thicker Smoke", 1, 15, "You stay invisible for 2 seconds longer.", "Voce fica invisivel por 2 segundos a mais.", function(t) add(t, "cloak", 2000) end),
	g.mark(4, "Smoke Mark", 2), g.dodge(5, "Evasive Cloud", 25, 4), g.surrounded(6, "Cornered Prey"),

	branch("A", 7, "heavier", "crack", "Heavier Smoke", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.",
		function(t) t.paralyze = {percent = t.paralyze.percent, duration = t.paralyze.duration + 2000} end),
	branch("A", 8, "fog", "crack", "Thick Fog", "The slow is 20% stronger.", "A lentidao e 20% mais forte.",
		function(t) t.paralyze = {percent = t.paralyze.percent + 0.2, duration = t.paralyze.duration} end),
	branch("A", 9, "choking", "star", "Choking Fog", "Each enemy hit has a 30% chance to be paralyzed for 1.5 seconds and is marked: +10% damage from you for 6 seconds.",
		"Cada inimigo atingido tem 30% de chance de ficar paralisado por 1,5 segundo e e marcado: +10% de dano seu por 6 segundos.",
		function(t) stun(t, 30, 1500) markPlus(t, 10, 6) end, true),

	branch("B", 10, "longer", "wing", "Longer Haze", "3 more pulses of smoke.", "Mais 3 pulsos de fumaca.",
		function(t) t.linger = {pulses = t.linger.pulses + 3, percent = t.linger.percent, interval = t.linger.interval} end),
	branch("B", 11, "denser", "burst", "Denser Haze", "Each pulse deals 15% more of the damage.", "Cada pulso causa 15% a mais do dano.",
		function(t) t.linger = {pulses = t.linger.pulses, percent = t.linger.percent + 15, interval = t.linger.interval} end),
	branch("B", 12, "eternal", "star", "Eternal Haze", "4 more pulses, each with 15% more of the damage.", "Mais 4 pulsos, cada um com 15% a mais do dano.",
		function(t) t.linger = {pulses = t.linger.pulses + 4, percent = t.linger.percent + 15, interval = t.linger.interval} end, true)
}, {icon = "spread"})

-- --- 8. Blade Dance (spends Momentum) -----------------------------------------------------------------------------------------------------
-- glyph A Whirling Blades (wide), glyph B Dance of Steel (heal)
SpellTree.define("assassin/blade dance", {
	g.edge(1, "Whirling Steel"), g.dual(2, "Dual Dance"), g.siphon(3, "Dancer's Focus"),
	g.keep(4, "Graceful Finish"), g.surrounded(5, "Cutting Circle"), g.trophy(6, "Encore", 2),

	branch("A", 7, "razor", "sword", "Razor Circle", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("A", 8, "spinning", "drop", "Spinning Hurt", "The enemies hit bleed for 12% of the damage per second, for 4 seconds.", "Os inimigos atingidos sangram por 12% do dano por segundo, por 4 segundos.",
		function(t) t.bleedOn = {percent = 12, ticks = 4} end),
	branch("A", 9, "knives", "star", "Whirlwind of Knives", "+8% damage for each enemy within 2 sqm (up to 6), on top of Cutting Circle.", "+8% de dano por inimigo a ate 2 sqm (ate 6), somado ao Cutting Circle.",
		function(t) bump(t, "surrounded", {percent = 0, max = 5}, {percent = 8}) t.surrounded.max = 6 end, true),

	branch("B", 10, "partners", "drop", "Dancer's Heal", "You recover 1% more of your maximum health per enemy hit.", "Voce recupera 1% a mais da sua vida maxima por inimigo atingido.",
		function(t) t.heal = {percent = t.heal.percent + 1, targets = t.heal.targets} end),
	branch("B", 11, "many", "burst", "Many Partners", "The heal counts up to 3 more enemies.", "A cura conta ate 3 inimigos a mais.",
		function(t) t.heal = {percent = t.heal.percent, targets = t.heal.targets + 3} end),
	branch("B", 12, "life", "star", "Dance of Life", "You recover 2% more of your maximum health per enemy hit and 1% of your maximum mana.", "Voce recupera 2% a mais da vida por inimigo atingido e 1% da mana maxima.",
		function(t) t.heal = {percent = t.heal.percent + 2, targets = t.heal.targets} t.manaHit = {percent = 1, targets = 3} end, true)
}, {icon = "burst"})

-- --- 9. Bloodthirst (buff) --------------------------------------------------------------------------------------------------------------
-- glyph A Crimson Thirst (20% leech), glyph B Predator's Edge (critical, damage)
SpellTree.define("assassin/bloodthirst", {
	g.lengthen(1, "Long Thirst"), g.thrift(2, "Thrifty Thirst"), g.momentum(3, "Hunger", 2),
	g.dodge(4, "Slippery Prey", 15, 6), g.mend(5, "Gulp", 6, 2), g.cloak(6, "Shroud", 1.5),

	branch("A", 7, "deeper", "wing", "Deeper Thirst", "The buff lasts 25% longer.", "O buff dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 8, "feast", "drop", "Feast", "You heal 8% of your maximum health when you cast it.", "Voce cura 8% da sua vida maxima ao usar a magia.",
		function(t) add(t, "mend", 8) end),
	branch("A", 9, "embrace", "star", "Vampiric Embrace", "The buff lasts 25% longer and you heal 10% of your maximum health when you cast it.", "O buff dura 25% mais e voce cura 10% da sua vida maxima ao usar.",
		function(t) lengthen(t) add(t, "mend", 10) end, true),

	branch("B", 10, "eye", "sword", "Predator's Eye", "+8% critical chance and +6% physical damage for 8 seconds after the cast.", "+8% de critico e +6% de dano fisico por 8 segundos depois de usar.",
		function(t) edgePlus(t, 8, 6, 8) end),
	branch("B", 11, "patient", "wing", "Patient Hunter", "The buff lasts 25% longer.", "O buff dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "apex", "star", "Apex Predator", "+10% more critical chance and +10% more physical damage after the cast.", "+10% a mais de critico e +10% a mais de dano fisico depois de usar.",
		function(t) edgePlus(t, 10, 10, 8) end, true)
}, {icon = "mark"})

-- --- 10. Execute (spends Momentum) --------------------------------------------------------------------------------------------------------
-- glyph A Merciless (execute), glyph B Bounty (bounty)
SpellTree.define("assassin/execute", {
	g.edge(1, "Honed Knife"), g.tempo(2, "Rhythm"), g.thrift(3, "Thrifty Knife"),
	g.cull(4, "Death Sentence", 50, 1.2), g.keep(5, "Efficient Killer"), g.mark(6, "Marked Prey", 2),

	branch("A", 7, "mercy", "skull", "Wider Mercy", "The bonus applies to targets below 45% health (instead of 40%).", "O bonus vale para alvos abaixo de 45% de vida (em vez de 40%).",
		function(t) t.execute = {below = t.execute.below + 5, damage = t.execute.damage} end),
	branch("A", 8, "heavier", "sword", "Heavier Knife", "The bonus is x0.25 bigger.", "O bonus e 0,25 maior.",
		function(t) t.execute = {below = t.execute.below, damage = t.execute.damage + 0.25} end),
	branch("A", 9, "verdict", "star", "Merciless Verdict", "The bonus applies below 50% health and is x2.5.", "O bonus vale abaixo de 50% de vida e e x2,5.",
		function(t) t.execute = {below = 50, damage = 2.5} end, true),

	branch("B", 10, "greedy", "drop", "Greedy Knife", "The bounty gives 5% more of your maximum mana.", "O bounty da 5% a mais da sua mana maxima.",
		function(t) t.bounty = {mana = t.bounty.mana + 5, haste = t.bounty.haste} end),
	branch("B", 11, "reclaimed", "burst", "Reclaimed Rhythm", "Killing with the knife also gives 2 extra Momentum stacks.", "Matar com a faca tambem da 2 stacks extras de Momentum.",
		function(t) slain(t, "momentum", 2) end),
	branch("B", 12, "collector", "star", "Collector", "The bounty gives 10% more mana and haste for 4 seconds.", "O bounty da 10% a mais de mana e haste por 4 segundos.",
		function(t) t.bounty = {mana = t.bounty.mana + 10, haste = 4000} end, true)
}, {icon = "skull"})

-- --- 11. Deathblow ----------------------------------------------------------------------------------------------------------------------
-- glyph A Final Mercy (below), glyph B Reaper's Rush (reaper)
SpellTree.define("assassin/deathblow", {
	g.edge(1, "Heavy Hand"), g.tempo(2, "Rhythm"), g.thrift(3, "Thrifty Reaper"),
	g.ambush(4, "From the Dark"), g.keep(5, "Reaper's Economy"), g.mark(6, "Last Mark", 2),

	branch("A", 7, "further", "skull", "Further Mercy", "The target can have 5% more health.", "O alvo pode ter 5% a mais de vida.",
		function(t) t.below = t.below + 5 end),
	branch("A", 8, "weight", "sword", "Crushing Weight", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("A", 9, "ledger", "star", "Reaper's Ledger", "The target can have 15% more health and the blow deals 20% more damage.", "O alvo pode ter 15% a mais de vida e o golpe causa 20% a mais de dano.",
		function(t) t.below = t.below + 15 mult(t, 1.2) end, true),

	branch("B", 10, "longer", "wing", "Longer Rush", "The haste after the kill lasts 3 seconds longer.", "O haste depois da morte dura 3 segundos a mais.",
		function(t) t.reaper = {haste = t.reaper.haste + 3000, invisible = t.reaper.invisible} end),
	branch("B", 11, "shadow", "mark", "Deeper Shadow", "The invisibility after the kill lasts 2 seconds longer.", "A invisibilidade depois da morte dura 2 segundos a mais.",
		function(t) t.reaper = {haste = t.reaper.haste, invisible = t.reaper.invisible + 2000} end),
	branch("B", 12, "death", "star", "Death's Shadow", "The kill gives 5 Momentum stacks, 3 more seconds of haste and 2 more of invisibility.", "A morte da 5 stacks de Momentum, 3 segundos a mais de haste e 2 a mais de invisibilidade.",
		function(t)
			t.reaper = {haste = t.reaper.haste + 3000, invisible = t.reaper.invisible + 2000}
			slain(t, "momentum", 5)
		end, true)
}, {icon = "skull"})

-- --- 12. Vanish (buff) ------------------------------------------------------------------------------------------------------------------
-- glyph A Ghost Walk (haste), glyph B Lethal Shadow (lethal)
SpellTree.define("assassin/vanish", {
	g.lengthen(1, "Longer Shadow"), g.thrift(2, "Thrifty Vanish"), g.momentum(3, "Held Breath", 2),
	g.dodge(4, "Phantom Veil", 25, 5), g.mend(5, "Reset", 8, 2), g.mark(6, "Stalker's Mark", 2),

	branch("A", 7, "dash", "wing", "Longer Dash", "The haste lasts 3 seconds longer.", "O haste dura 3 segundos a mais.", function(t) t.haste = t.haste + 3000 end),
	branch("A", 8, "run", "mark", "Silent Run", "You stay invisible for 2 seconds longer.", "Voce fica invisivel por 2 segundos a mais.", function(t) add(t, "cloak", 2000) end),
	branch("A", 9, "ghostwalk", "star", "Ghost Walker", "The haste lasts 4 seconds longer and you get +30% dodge for 6 seconds.", "O haste dura 4 segundos a mais e voce ganha +30% de esquiva por 6 segundos.",
		function(t) t.haste = t.haste + 4000 dodgePlus(t, 30, 6) end, true),

	branch("B", 10, "sharper", "sword", "Sharper Shadow", "The first hit deals 20% more damage.", "O primeiro golpe causa 20% a mais de dano.",
		function(t) t.lethal = {damage = t.lethal.damage + 0.2, duration = t.lethal.duration} end),
	branch("B", 11, "patient", "wing", "Patient Shadow", "The window of the first hit lasts 3 seconds longer.", "A janela do primeiro golpe dura 3 segundos a mais.",
		function(t) t.lethal = {damage = t.lethal.damage, duration = t.lethal.duration + 3000} end),
	branch("B", 12, "promise", "star", "Lethal Promise", "The first hit deals 60% more damage.", "O primeiro golpe causa 60% a mais de dano.",
		function(t) t.lethal = {damage = t.lethal.damage + 0.6, duration = t.lethal.duration} end, true)
}, {icon = "mark"})

-- --- 13. Thousand Cuts (spends Momentum) ----------------------------------------------------------------------------------------------------
-- glyph A Rending Flurry (bleed), glyph B Whirling Cuts (splash)
SpellTree.define("assassin/thousand cuts", {
	g.edge(1, "Thin Blades"), g.thrift(2, "Thrifty Flurry"), g.siphon(3, "Cutter's Focus"),
	g.keep(4, "Flowing Steel"), g.rot(5, "Wound Seeker"), g.trophy(6, "Bloodbath", 3),

	branch("A", 7, "deepcuts", "drop", "Deeper Cuts", "The bleeding of each cut is 15% stronger.", "O sangramento de cada corte e 15% mais forte.",
		function(t) t.bleed = {percent = t.bleed.percent + 15, ticks = t.bleed.ticks, interval = t.bleed.interval} end),
	branch("A", 8, "rending", "wing", "Longer Rending", "The bleeding lasts 3 seconds longer.", "O sangramento dura 3 segundos a mais.",
		function(t) t.bleed = {percent = t.bleed.percent, ticks = t.bleed.ticks + 3, interval = t.bleed.interval} end),
	branch("A", 9, "ribbon", "star", "Ribbon of Red", "The bleeding is 30% stronger and lasts 2 seconds longer.", "O sangramento e 30% mais forte e dura 2 segundos a mais.",
		function(t) t.bleed = {percent = t.bleed.percent + 30, ticks = t.bleed.ticks + 2, interval = t.bleed.interval} end, true),

	branch("B", 10, "range", "spread", "Whirling Range", "The cuts reach 1 sqm further.", "Os cortes alcancam 1 sqm a mais.",
		function(t) t.splash = {range = t.splash.range + 1, percent = t.splash.percent} end),
	branch("B", 11, "sharpsplash", "sword", "Sharper Splash", "The cuts that splash deal 20% more of the damage.", "Os cortes que respingam causam 20% a mais do dano.",
		function(t) t.splash = {range = t.splash.range, percent = t.splash.percent + 20} end),
	branch("B", 12, "bladestorm", "star", "Bladestorm", "The cuts reach 2 sqm with 80% of the damage.", "Os cortes alcancam 2 sqm com 80% do dano.",
		function(t) t.splash = {range = 2, percent = 80} end, true)
}, {icon = "burst"})

-- --- 14. Death Mark -----------------------------------------------------------------------------------------------------------------------
-- glyph A Marked for Ruin (resist), glyph B Spreading Doom (wide)
SpellTree.define("assassin/death mark", {
	g.edge(1, "Heavy Doom"), g.thrift(2, "Thrifty Doom"), g.siphon(3, "Reaper's Focus"),
	g.surrounded(4, "Doomed Crowd"), g.mark(5, "Lingering Brand", 2), g.trophy(6, "Harvest", 2),

	branch("A", 7, "ruin", "crack", "Deeper Ruin", "The marked monster loses 10% more death resistance.", "O monstro marcado perde 10% a mais de resistencia a morte.",
		function(t) t.resist = {percent = t.resist.percent + 10, duration = t.resist.duration} end),
	branch("A", 8, "longdoom", "wing", "Longer Doom", "The resistance loss lasts 3 seconds longer.", "A perda de resistencia dura 3 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent, duration = t.resist.duration + 3000} end),
	branch("A", 9, "herald", "star", "Doom's Herald", "The marked monster loses 15% more resistance and takes 15% more damage from you for 6 seconds.", "O monstro marcado perde 15% a mais de resistencia e recebe 15% a mais de dano seu por 6 segundos.",
		function(t) t.resist = {percent = t.resist.percent + 15, duration = t.resist.duration} markPlus(t, 15, 6) end, true),

	branch("B", 10, "bigger", "meteor", "Bigger Blast", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("B", 11, "plague", "drop", "Spreading Plague", "The enemies in the blast are poisoned for 40% of the damage, over 5 seconds.", "Os inimigos na explosao sao envenenados por 40% do dano, ao longo de 5 segundos.",
		function(t) t.poisonOn = {percent = 40, ticks = 5} end),
	branch("B", 12, "apocalypse", "star", "Apocalypse", "+30% damage and each enemy in the blast has a 30% chance to be paralyzed for 1.5 seconds.", "+30% de dano e cada inimigo na explosao tem 30% de chance de ficar paralisado por 1,5 segundo.",
		function(t) mult(t, 1.3) stun(t, 30, 1500) end, true)
}, {icon = "meteor"})

-- --- 15. Phantom Clones -----------------------------------------------------------------------------------------------------------------
-- glyph A Legion of Shadows (count), glyph B Enduring Illusion (duration, challenge)
SpellTree.define("assassin/phantom clones", {
	g.thrift(1, "Thrifty Illusion"),
	node(2, "lasting", "wing", "Lasting Illusion", 1, 15, "The clones last 3 seconds longer.", "Os clones duram 3 segundos a mais.", function(t) t.duration = (t.duration or 12000) + 3000 end),
	g.momentum(3, "Mirrored Rhythm", 2),
	g.dodge(4, "Blurred Steps", 20, 6), g.edgeBuff(5, "Shared Edge", 10, 8, 8), g.mend(6, "Reflected Vigor", 8, 2),

	branch("A", 7, "another", "spread", "Another Shade", "1 more clone.", "Mais 1 clone.", function(t) t.count = (t.count or 2) + 1 end),
	branch("A", 8, "frenzy", "sword", "Clone Frenzy", "+10% critical chance and +10% physical damage for 8 seconds after the cast.", "+10% de critico e +10% de dano fisico por 8 segundos depois de usar.",
		function(t) edgePlus(t, 10, 10, 8) end),
	branch("A", 9, "army", "star", "Army of Shadows", "2 more clones.", "Mais 2 clones.", function(t) t.count = (t.count or 2) + 2 end, true),

	branch("B", 10, "phantoms", "wing", "Lingering Phantoms", "The clones last 4 seconds longer.", "Os clones duram 4 segundos a mais.",
		function(t) t.duration = (t.duration or 12000) + 4000 end),
	branch("B", 11, "taunt", "push", "Greater Taunt", "The clones challenge monsters 2 sqm further.", "Os clones desafiam monstros a 2 sqm a mais.",
		function(t) t.challenge = (t.challenge or 0) + 2 end),
	branch("B", 12, "eternal", "star", "Eternal Illusion", "The clones last 8 seconds longer and you turn invisible for 3 seconds.", "Os clones duram 8 segundos a mais e voce fica invisivel por 3 segundos.",
		function(t) t.duration = (t.duration or 12000) + 8000 t.cloakCast = math.max(t.cloakCast or 0, 3000) end, true)
}, {icon = "spread"})

-- --- 16. Night Veil (buff) ----------------------------------------------------------------------------------------------------------------
-- glyph A Veil of Swiftness (swift), glyph B Veil of Reflection (guard)
SpellTree.define("assassin/night veil", {
	g.lengthen(1, "Longer Veil"), g.thrift(2, "Thrifty Veil"), g.momentum(3, "Veiled Rhythm", 2),
	g.dodge(4, "Deeper Shadow", 15, 8), g.edgeBuff(5, "Hidden Blade", 10, 8, 8), g.cloak(6, "Veiled Step", 2),

	branch("A", 7, "fleeting", "wing", "Lingering Veil", "The veil lasts 25% longer.", "O veu dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 8, "windwalker", "wing", "Windwalker", "You gain haste for 4 seconds after the cast.", "Voce ganha haste por 4 segundos depois de usar.",
		function(t) t.hasteCast = math.max(t.hasteCast or 0, 4000) end),
	branch("A", 9, "wind", "star", "Veil of Wind", "+20% more dodge for 8 seconds and haste for 6 seconds.", "+20% a mais de esquiva por 8 segundos e haste por 6 segundos.",
		function(t) dodgePlus(t, 20, 8) t.hasteCast = math.max(t.hasteCast or 0, 6000) end, true),

	branch("B", 10, "thicker", "shield", "Thicker Veil", "The reflection blocks 5% more damage.", "A reflexao bloqueia 5% a mais de dano.",
		function(t) t.guard = {percent = t.guard.percent + 5, duration = t.guard.duration} end),
	branch("B", 11, "reflection", "wing", "Long Reflection", "The reflection lasts 5 seconds longer.", "A reflexao dura 5 segundos a mais.",
		function(t) t.guard = {percent = t.guard.percent, duration = t.guard.duration + 5000} end),
	branch("B", 12, "mirror", "star", "Mirror Veil", "The reflection blocks 10% more damage and you heal 10% of your maximum health.", "A reflexao bloqueia 10% a mais de dano e voce cura 10% da sua vida maxima.",
		function(t) t.guard = {percent = t.guard.percent + 10, duration = t.guard.duration} add(t, "mend", 10) end, true)
}, {icon = "shield"})
