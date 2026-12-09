-- Skill trees of the 11 Blood Mage spells (keys "bloodmage/blood bolt" ... "bloodmage/last rite"; the Sanguinarch shares them). Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Blood Mage different: BLOOD (the spells cost health, so the nodes give it back, make it work for you and reward the wounds), BLEEDING (stacks, duration,
-- power), SATIETY (the puddles and the tiers), FRENZY (low health) and the wounds of the enemies (vulnerability to physical damage). The nodes write the GENERIC fields described in
-- data/lib/403-bloodmage.lua; the scripts call BloodMage.cast / BloodMage.strike.
-- Dynamic nodes (Glyphs.multiplier is extended below, for the kind "damage"):
--   gorge = {percent}              +percent% for each 10 points of Satiety
--   desperation = {percent, max}   +percent% for each 10% of health you have lost (up to max%)
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "healing", "gorge", "desperation", "rending", "scent", "frenzyEdge", "frenzyBoost", "bleedLong", "bleedMax", "bleedPower",
	"bleedAll", "taste", "rebate", "selfMend", "aegis", "rush", "thorns", "lengthen", "shred", "slowAll", "stunAll", "sede", "feed", "slain",
	"pactAmp", "pactLeech", "contagion", "feastMagic", "feastRegen", "rainBleed", "rainPulses", "soak",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"leech", "bleed", "stacks", "mark", "long", "siphon", "haste", "ward", "wide", "pools", "guard", "mend", "slow", "weak", "reach", "sated", "light", "heal"}) do
	SpellTree.knownFields[name] = true
end

local bloodKeys = {}
for _, key in ipairs({"blood bolt", "hemorrhage", "blood lance", "crimson pact", "sanguine burst", "sanguine shield", "bloodletting", "blood wave", "blood feast",
	"blood rain", "last rite"}) do
	bloodKeys["bloodmage/" .. key] = true
end

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(bloodKeys[key] and kind == "damage") then
		local glyph = Glyphs.get(cid, key)
		if(glyph and glyph.gorge) then
			value = value * (1 + glyph.gorge.percent / 100 * math.floor(BloodMage.satiety(cid) / 10))
		end

		if(glyph and glyph.desperation) then
			local maxHealth = math.max(1, getCreatureMaxHealth(cid))
			local lost = math.max(0, 100 - getCreatureHealth(cid) * 100 / maxHealth)
			value = value * (1 + math.min(glyph.desperation.max, glyph.desperation.percent / 100 * math.floor(lost / 10)))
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

local function bleedAll(t, stacks)
	t.bleedAll = {stacks = (t.bleedAll and t.bleedAll.stacks or 0) + stacks}
end

local function feed(t, satiety, targets)
	t.feed = {satiety = (t.feed and t.feed.satiety or 0) + satiety, targets = math.max(t.feed and t.feed.targets or 0, targets)}
end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "flame", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.", function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.heal(slot, name)
	return node(slot, "heal", "drop", name, 1, 10, "+8% healing and leech per rank.", "+8% de cura e leech por rank.", function(t, rank) heals(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.rebate(slot, name)
	return node(slot, "rebate", "shield", name, 1, 15, "25% of the health the spell cost comes back.", "25% da vida gasta na magia volta.", function(t) add(t, "rebate", 25) end)
end

function g.taste(slot, name, points)
	return node(slot, "taste", "drop", name, 1, 15, "You gain " .. points .. " points of Satiety when you cast it.", "Voce ganha " .. points .. " pontos de Saciedade ao usar a magia.",
		function(t) add(t, "taste", points) end)
end

function g.feed(slot, name)
	return node(slot, "feed", "drop", name, 1, 15, "You gain 1 point of Satiety for each enemy hit (up to 4).", "Voce ganha 1 ponto de Saciedade por inimigo atingido (ate 4).",
		function(t) feed(t, 1, 4) end)
end

function g.sede(slot, name)
	return node(slot, "sede", "drop", name, 1, 15, "You recover 1.5% of your maximum health for each enemy hit (up to 3).", "Voce recupera 1,5% da sua vida maxima por inimigo atingido (ate 3).",
		function(t) t.sede = {percent = 1.5, targets = 3} end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The effects of the spell last 25% longer.", "Os efeitos da magia duram 25% mais.", function(t) lengthen(t) end)
end

function g.shred(slot, name, tier)
	local percent, seconds = tier == 1 and 8 or 10, tier == 1 and 6 or 8
	return node(slot, "shred", "crack", name, tier, tier == 1 and 15 or 30,
		"The monsters hit lose " .. percent .. "% physical resistance for " .. seconds .. " seconds.",
		"Os monstros atingidos perdem " .. percent .. "% de resistencia fisica por " .. seconds .. " segundos.", function(t) shred(t, percent, seconds) end)
end

function g.bleedAll(slot, name, tier)
	return node(slot, "bleedall", "mark", name, tier, tier == 1 and 15 or 30, "Every enemy hit gets 1 stack of Bleeding.", "Todo inimigo atingido recebe 1 stack de Sangramento.",
		function(t) bleedAll(t, 1) end)
end

function g.bleedLong(slot, name, tier)
	return node(slot, "bleedlong", "wing", name, tier, tier == 1 and 15 or 30, "The Bleeding the spell opens lasts 2 seconds longer.", "O Sangramento que a magia abre dura 2 segundos a mais.",
		function(t) add(t, "bleedLong", 2) end)
end

function g.bleedMax(slot, name)
	return node(slot, "bleedmax", "mark", name, 2, 30, "You can have up to 2 more stacks of Bleeding on a target while casting it.", "Voce pode ter ate 2 stacks a mais de Sangramento no alvo ao usar a magia.",
		function(t) add(t, "bleedMax", 2) end)
end

function g.bleedPower(slot, name)
	return node(slot, "bleedpower", "burst", name, 2, 30, "The Bleeding the spell opens deals 20% more damage.", "O Sangramento que a magia abre causa 20% a mais de dano.",
		function(t) add(t, "bleedPower", 20) end)
end

function g.rending(slot, name)
	return node(slot, "rending", "mark", name, 2, 30, "+8% damage for each stack of Bleeding on the target (up to 5).", "+8% de dano por stack de Sangramento no alvo (ate 5).",
		function(t) t.rending = {percent = 8, max = 5} end)
end

function g.scent(slot, name)
	return node(slot, "scent", "skull", name, 2, 30, "+30% damage against a target with 30% health or less.", "+30% de dano em alvo com 30% de vida ou menos.",
		function(t) t.scent = {below = 30, damage = 1.3} end)
end

function g.gorge(slot, name)
	return node(slot, "gorge", "star", name, 2, 30, "+1.5% damage for each 10 points of Satiety you have (up to +15%).", "+1,5% de dano a cada 10 pontos de Saciedade que voce tiver (ate +15%).",
		function(t) t.gorge = {percent = 1.5} end)
end

function g.desperation(slot, name)
	return node(slot, "desperation", "flame", name, 2, 30, "+2% damage for each 10% of health you have lost (up to +18%).", "+2% de dano a cada 10% de vida que voce perdeu (ate +18%).",
		function(t) t.desperation = {percent = 2, max = 0.18} end)
end

function g.frenzyEdge(slot, name)
	return node(slot, "frenzyedge", "burst", name, 2, 30, "The Frenzy starts at 50% health (instead of 40%) while you cast it.", "O Frenesi comeca com 50% de vida (em vez de 40%) ao usar a magia.",
		function(t) add(t, "frenzyEdge", 10) end)
end

function g.frenzyBoost(slot, name)
	return node(slot, "frenzyboost", "burst", name, 2, 30, "The Frenzy gives +10% more damage to the spell.", "O Frenesi da +10% a mais de dano na magia.",
		function(t) add(t, "frenzyBoost", 10) end)
end

function g.slain(slot, name)
	return node(slot, "slain", "skull", name, 2, 30, "Each kill with the spell (up to 3) heals you 3% of your maximum health and gives 4 points of Satiety.",
		"Cada morte com a magia (ate 3) cura 3% da sua vida maxima e da 4 pontos de Saciedade.", function(t) t.slain = {heal = 3, satiety = 4} end)
end

function g.stun(slot, name)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a 20% chance to be stopped for 1 second.", "Cada inimigo atingido tem 20% de chance de ficar parado por 1 segundo.",
		function(t) stun(t, 20, 1000) end)
end

function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.",
		function(t) t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + percent, duration = seconds * 1000} end)
end

function g.rush(slot, name)
	return node(slot, "rush", "wing", name, 2, 30, "You gain haste for 4 seconds when you cast it.", "Voce ganha haste por 4 segundos ao usar a magia.",
		function(t) t.rush = math.max(t.rush or 0, 4000) end)
end

function g.selfMend(slot, name, percent, tier)
	return node(slot, "selfmend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", percent) end)
end

function g.thorns(slot, name)
	return node(slot, "thorns", "spread", name, 2, 30, "The enemies within 3 sqm of you get 1 stack of Bleeding when you cast it.", "Os inimigos a ate 3 sqm de voce recebem 1 stack de Sangramento ao usar a magia.",
		function(t) t.thorns = {radius = 3, stacks = 1} end)
end

-- =============================================================== SPELLS ========================================================================

-- --- 1. Blood Bolt (spam spell) --------------------------------------------------------------------------------------------------------------
-- glyph A Hungry Bolt (leech), glyph B Rending Bolt (bleed)
SpellTree.define("bloodmage/blood bolt", {
	g.edge(1, "Keen Bolt"), g.heal(2, "Warm Blood"), g.rebate(3, "Frugal Bolt"),
	g.rending(4, "Rending Thirst"), g.gorge(5, "Gorged Bolt"), g.desperation(6, "Reckless Bolt"),

	branch("A", 7, "leechmore", "drop", "Hungrier Bolt", "The bolt heals you 10% more of the damage.", "O raio cura voce em 10% a mais do dano.",
		function(t) t.leech = {percent = t.leech.percent + 10} end),
	branch("A", 8, "warmblood", "drop", "Thick Blood", "The bolt heals 10% more.", "O raio cura 10% a mais.", function(t) heals(t, 1.1) end),
	branch("A", 9, "vampiric", "star", "Vampiric Bolt", "The bolt heals you 15% more of the damage and its healing is 10% bigger.", "O raio cura voce em 15% a mais do dano e a cura dele e 10% maior.",
		function(t) t.leech = {percent = t.leech.percent + 15} heals(t, 1.1) end, true),

	branch("B", 10, "deepwound", "mark", "Deeper Wound", "The bolt gives 1 more stack of Bleeding.", "O raio da 1 stack a mais de Sangramento.", function(t) t.bleed = {stacks = t.bleed.stacks + 1} end),
	branch("B", 11, "lingering", "wing", "Lingering Wound", "The Bleeding lasts 3 seconds longer.", "O Sangramento dura 3 segundos a mais.", function(t) add(t, "bleedLong", 3) end),
	branch("B", 12, "hemorrhagic", "star", "Hemorrhagic Bolt", "The bolt gives 1 more stack of Bleeding and the Bleeding deals 25% more damage.", "O raio da 1 stack a mais de Sangramento e o Sangramento causa 25% a mais de dano.",
		function(t) t.bleed = {stacks = t.bleed.stacks + 1} add(t, "bleedPower", 25) end, true)
}, {icon = "drop"})

-- --- 2. Hemorrhage ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Wound (stacks), glyph B Crimson Mark (mark)
SpellTree.define("bloodmage/hemorrhage", {
	g.edge(1, "Keen Cut"), g.bleedLong(2, "Slow Hemorrhage", 1), g.rebate(3, "Frugal Cut"),
	g.bleedMax(4, "Open Arteries"), g.bleedPower(5, "Festering Cut"), g.slain(6, "Scent of Death"),

	branch("A", 7, "stackmore", "mark", "Deeper Cut", "The wound gives 1 more stack of Bleeding.", "A ferida da 1 stack a mais de Sangramento.", function(t) t.stacks = t.stacks + 1 end),
	branch("A", 8, "festering", "burst", "Hemophilia", "The Bleeding deals 15% more damage.", "O Sangramento causa 15% a mais de dano.", function(t) add(t, "bleedPower", 15) end),
	branch("A", 9, "shock", "star", "Hemorrhagic Shock", "The wound gives 1 more stack of Bleeding and the spell deals 15% more damage.", "A ferida da 1 stack a mais de Sangramento e a magia causa 15% a mais de dano.",
		function(t) t.stacks = t.stacks + 1 mult(t, 1.15) end, true),

	branch("B", 10, "markmore", "crack", "Deeper Mark", "The monster takes 6% more physical damage.", "O monstro recebe 6% a mais de dano fisico.", function(t) t.mark = {percent = t.mark.percent + 6, duration = t.mark.duration} end),
	branch("B", 11, "marklong", "wing", "Lasting Mark", "The mark lasts 4 seconds longer.", "A marca dura 4 segundos a mais.", function(t) t.mark = {percent = t.mark.percent, duration = t.mark.duration + 4000} end),
	branch("B", 12, "brand", "star", "Crimson Brand", "The monster takes 10% more physical damage for 4 seconds longer.", "O monstro recebe 10% a mais de dano fisico por 4 segundos a mais.",
		function(t) t.mark = {percent = t.mark.percent + 10, duration = t.mark.duration + 4000} end, true)
}, {icon = "mark"})

-- --- 3. Blood Lance --------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Lance (long), glyph B Siphon Lance (siphon)
SpellTree.define("bloodmage/blood lance", {
	g.edge(1, "Keen Lance"), g.shred(2, "Flaying Lance", 1), g.rebate(3, "Frugal Lance"),
	g.bleedAll(4, "Barbed Lance", 2), g.gorge(5, "Gorged Lance"), g.frenzyEdge(6, "Wrathful Lance"),

	branch("A", 7, "sharper", "sword", "Sharper Lance", "The lance deals 10% more damage.", "A lanca causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "pinning", "push", "Pinning Lance", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "skewer", "star", "Skewer", "The lance deals 15% more damage and the slow is 30% for 3 seconds.", "A lanca causa 15% a mais de dano e a lentidao e de 30% por 3 segundos.",
		function(t) mult(t, 1.15) slowAll(t, 0.3, 3) end, true),

	branch("B", 10, "siphonmore", "drop", "Deeper Siphon", "You heal 2% more of your maximum health for each enemy hit.", "Voce cura 2% a mais da sua vida maxima por inimigo atingido.",
		function(t) t.siphon = {percent = t.siphon.percent + 2, targets = t.siphon.targets} end),
	branch("B", 11, "siphonwide", "spread", "Wider Siphon", "The siphon counts up to 2 more enemies.", "O siphon conta ate 2 inimigos a mais.",
		function(t) t.siphon = {percent = t.siphon.percent, targets = t.siphon.targets + 2} end),
	branch("B", 12, "crimsonsiphon", "star", "Crimson Siphon", "You heal 3% more of your maximum health for each enemy hit and the siphon counts up to 2 more enemies.", "Voce cura 3% a mais da sua vida maxima por inimigo atingido e o siphon conta ate 2 inimigos a mais.",
		function(t) t.siphon = {percent = t.siphon.percent + 3, targets = t.siphon.targets + 2} end, true)
}, {icon = "sword"})

-- --- 4. Crimson Pact -------------------------------------------------------------------------------------------------------------------------
-- glyph A Pact of Swiftness (haste), glyph B Pact of Warding (ward)
SpellTree.define("bloodmage/crimson pact", {
	g.lengthen(1, "Lasting Pact"), g.rebate(2, "Frugal Pact"), g.taste(3, "Taste of Blood", 3),
	node(4, "pactamp", "burst", "Deeper Pact", 2, 30, "The pact gives +5% more physical damage.", "O pacto da +5% a mais de dano fisico.", function(t) add(t, "pactAmp", 5) end),
	node(5, "pactleech", "drop", "Crimson Thirst", 2, 30, "The pact gives +4% more leech on the spells.", "O pacto da +4% a mais de leech nas magias.", function(t) add(t, "pactLeech", 4) end),
	g.aegis(6, "Pact Aegis", 10, 8),

	branch("A", 7, "swifter", "wing", "Swifter Pact", "The haste of the pact is +10% stronger.", "O haste do pacto e +10% mais forte.", function(t) t.haste = {factor = t.haste.factor + 0.1} end),
	branch("A", 8, "surging", "burst", "Surging Blood", "The pact gives +4% more physical damage.", "O pacto da +4% a mais de dano fisico.", function(t) add(t, "pactAmp", 4) end),
	branch("A", 9, "hunt", "star", "Pact of the Hunt", "The haste is +15% stronger and the pact gives +3% more leech.", "O haste e +15% mais forte e o pacto da +3% a mais de leech.",
		function(t) t.haste = {factor = t.haste.factor + 0.15} add(t, "pactLeech", 3) end, true),

	branch("B", 10, "thickpact", "shield", "Thicker Pact", "The pact blocks 5% more damage.", "O pacto bloqueia 5% a mais de dano.", function(t) t.ward = {percent = t.ward.percent + 5} end),
	branch("B", 11, "soothing", "drop", "Soothing Pact", "You heal 4% of your maximum health when you cast it.", "Voce cura 4% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 4) end),
	branch("B", 12, "bastion", "star", "Pact of Bastion", "The pact blocks 8% more damage and you heal 4% more of your maximum health when you cast it.", "O pacto bloqueia 8% a mais de dano e voce cura 4% a mais da sua vida maxima ao usar a magia.",
		function(t) t.ward = {percent = t.ward.percent + 8} add(t, "selfMend", 4) end, true)
}, {icon = "burst"})

-- --- 5. Sanguine Burst -----------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Burst (wide), glyph B Pooling Burst (pools)
SpellTree.define("bloodmage/sanguine burst", {
	g.edge(1, "Bursting Blood"), g.rebate(2, "Frugal Burst"), g.feed(3, "Blood Sip"),
	g.rending(4, "Rending Burst"), g.scent(5, "Scent of the Weak"), g.frenzyBoost(6, "Frenzied Burst"),

	branch("A", 7, "shocking", "push", "Shocking Burst", "Each enemy hit has a 20% chance to be stopped for 1 second.", "Cada inimigo atingido tem 20% de chance de ficar parado por 1 segundo.", function(t) stun(t, 20, 1000) end),
	branch("A", 8, "searing", "crack", "Flaying Burst", "The monsters hit lose 8% physical resistance for 6 seconds.", "Os monstros atingidos perdem 8% de resistencia fisica por 6 segundos.", function(t) shred(t, 8, 6) end),
	branch("A", 9, "cataclysm", "star", "Cataclysm", "The burst deals 20% more damage and each enemy has a 20% chance to be stopped for 1 second.", "A explosao causa 20% a mais de dano e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) mult(t, 1.2) stun(t, 20, 1000) end, true),

	branch("B", 10, "morepools", "spread", "More Pools", "The burst leaves 2 more blood puddles.", "A explosao deixa 2 pocas de sangue a mais.", function(t) t.pools = {count = t.pools.count + 2, satiety = t.pools.satiety} end),
	branch("B", 11, "richpools", "drop", "Richer Pools", "You gain 2 more points of Satiety.", "Voce ganha 2 pontos a mais de Saciedade.", function(t) t.pools = {count = t.pools.count, satiety = t.pools.satiety + 2} end),
	branch("B", 12, "lake", "star", "Blood Lake", "The burst leaves 3 more puddles and gives 4 more points of Satiety.", "A explosao deixa 3 pocas a mais e da 4 pontos a mais de Saciedade.",
		function(t) t.pools = {count = t.pools.count + 3, satiety = t.pools.satiety + 4} end, true)
}, {icon = "burst"})

-- --- 6. Sanguine Shield ----------------------------------------------------------------------------------------------------------------------
-- glyph A Scarlet Aegis (guard), glyph B Mending Aegis (mend)
SpellTree.define("bloodmage/sanguine shield", {
	g.lengthen(1, "Lasting Shield"), g.rebate(2, "Frugal Shield"), g.taste(3, "Taste of Blood", 3),
	g.thorns(4, "Thorned Blood"), g.rush(5, "Quickened Blood"), g.selfMend(6, "Mending Blood", 5, 2),

	branch("A", 7, "guardmore", "shield", "Scarlet Plating", "The shield blocks 4% more damage.", "O escudo bloqueia 4% a mais de dano.", function(t) t.guard = {percent = t.guard.percent + 4} end),
	branch("A", 8, "shieldlong", "wing", "Lasting Plating", "The shield lasts 25% longer.", "O escudo dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "fortress", "star", "Crimson Fortress", "The shield blocks 6% more damage and lasts 25% longer.", "O escudo bloqueia 6% a mais de dano e dura 25% mais.",
		function(t) t.guard = {percent = t.guard.percent + 6} lengthen(t) end, true),

	branch("B", 10, "mendmore", "drop", "Deeper Mending", "The shield heals 5% more of your maximum health.", "O escudo cura 5% a mais da sua vida maxima.", function(t) t.mend = {percent = t.mend.percent + 5} end),
	branch("B", 11, "mendlong", "wing", "Lasting Mending", "The shield lasts 25% longer.", "O escudo dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "heart", "star", "Pulsing Heart", "The shield heals 10% more of your maximum health and its healing is 15% bigger.", "O escudo cura 10% a mais da sua vida maxima e a cura dele e 15% maior.",
		function(t) t.mend = {percent = t.mend.percent + 10} heals(t, 1.15) end, true)
}, {icon = "shield"})

-- --- 7. Bloodletting -------------------------------------------------------------------------------------------------------------------------
-- glyph A Crippling Letting (slow), glyph B Open Veins (weak)
SpellTree.define("bloodmage/bloodletting", {
	g.lengthen(1, "Lasting Curse"), g.rebate(2, "Frugal Letting"), g.taste(3, "Taste of Blood", 3),
	g.shred(4, "Flayed Skin", 2), g.stun(5, "Paralyzing Letting"),
	node(6, "contagion", "spread", "Contagious Blood", 2, 30, "The curse also hits the enemies within 2 sqm of the target, with half the strength.", "A maldicao tambem atinge os inimigos a ate 2 sqm do alvo, com metade da forca.",
		function(t) t.contagion = {radius = 2} end),

	branch("A", 7, "slowmore", "push", "Deeper Cripple", "The target is 10% more slowed.", "O alvo fica 10% mais lento.", function(t) t.slow = {percent = math.min(0.8, t.slow.percent + 0.1)} end),
	branch("A", 8, "slowlong", "wing", "Lasting Cripple", "The curse lasts 25% longer.", "A maldicao dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "hamstring", "star", "Hamstring", "The target is 15% more slowed and has a 25% chance to be stopped for 1 second.", "O alvo fica 15% mais lento e tem 25% de chance de ficar parado por 1 segundo.",
		function(t) t.slow = {percent = math.min(0.8, t.slow.percent + 0.15)} stun(t, 25, 1000) end, true),

	branch("B", 10, "weakmore", "crack", "Deeper Veins", "The monster takes 6% more physical damage.", "O monstro recebe 6% a mais de dano fisico.", function(t) t.weak = {percent = t.weak.percent + 6} end),
	branch("B", 11, "weaklong", "wing", "Lasting Veins", "The curse lasts 25% longer.", "A maldicao dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "exsanguinate", "star", "Exsanguinate", "The monster takes 10% more physical damage and gets 1 stack of Bleeding.", "O monstro recebe 10% a mais de dano fisico e 1 stack de Sangramento.",
		function(t) t.weak = {percent = t.weak.percent + 10} bleedAll(t, 1) end, true)
}, {icon = "crack"})

-- --- 8. Blood Wave ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Great Blood Wave (wide), glyph B Pooling Wave (pools)
SpellTree.define("bloodmage/blood wave", {
	g.edge(1, "Crimson Tide"), g.shred(2, "Flaying Wave", 1), g.rebate(3, "Frugal Wave"),
	g.gorge(4, "Gorged Wave"), g.bleedPower(5, "Gushing Wave"), g.slain(6, "Scent of Death"),

	branch("A", 7, "tide", "sword", "Heavier Tide", "The wave deals 10% more damage.", "A onda causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "heavytide", "push", "Dragging Tide", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "tsunami", "star", "Crimson Tsunami", "The wave deals 15% more damage and gives 1 more stack of Bleeding.", "A onda causa 15% a mais de dano e da 1 stack a mais de Sangramento.",
		function(t) mult(t, 1.15) bleedAll(t, 1) end, true),

	branch("B", 10, "morepools", "spread", "More Pools", "The wave leaves up to 2 more blood puddles.", "A onda deixa ate 2 pocas de sangue a mais.", function(t) t.pools = {count = t.pools.count + 2} end),
	branch("B", 11, "tidefeed", "drop", "Tide of Plenty", "You gain 1 point of Satiety for each enemy hit (up to 4).", "Voce ganha 1 ponto de Saciedade por inimigo atingido (ate 4).", function(t) feed(t, 1, 4) end),
	branch("B", 12, "bloodlake", "star", "Lake of Blood", "The wave leaves up to 3 more puddles and gives 1 more point of Satiety per enemy hit.", "A onda deixa ate 3 pocas a mais e da 1 ponto a mais de Saciedade por inimigo atingido.",
		function(t) t.pools = {count = t.pools.count + 3} feed(t, 1, 4) end, true)
}, {icon = "spread"})

-- --- 9. Blood Feast --------------------------------------------------------------------------------------------------------------------------
-- glyph A Far Feast (reach), glyph B Sating Feast (sated)
SpellTree.define("bloodmage/blood feast", {
	g.lengthen(1, "Lasting Feast"), g.rebate(2, "Frugal Feast"), g.selfMend(3, "Hearty Feast", 4),
	node(4, "feastmagic", "star", "Greedy Feast", 2, 30, "The feast can give up to 3 more magic levels.", "O banquete pode dar ate 3 niveis de magia a mais.", function(t) add(t, "feastMagic", 3) end),
	node(5, "feastregen", "drop", "Pulsing Feast", 2, 30, "Each puddle heals 1 more health per second (up to 8 more).", "Cada poca cura 1 de vida a mais por segundo (ate 8 a mais).", function(t) add(t, "feastRegen", 1) end),
	g.aegis(6, "Feast Aegis", 10, 8),

	branch("A", 7, "reachmore", "spread", "Longer Reach", "The feast reaches 1 more sqm.", "O banquete alcanca 1 sqm a mais.", function(t) t.reach = {radius = t.reach.radius + 1} end),
	branch("A", 8, "pull", "push", "Dragging Hunger", "The enemies within the reach of the feast are slowed by 20% for 3 seconds.", "Os inimigos no alcance do banquete ficam 20% mais lentos por 3 segundos.", function(t) slowAll(t, 0.2, 3) end),
	branch("A", 9, "maw", "star", "Insatiable Maw", "The feast reaches 2 more sqm and can give up to 2 more magic levels.", "O banquete alcanca 2 sqm a mais e pode dar ate 2 niveis de magia a mais.",
		function(t) t.reach = {radius = t.reach.radius + 2} add(t, "feastMagic", 2) end, true),

	branch("B", 10, "sweeter", "drop", "Sweeter Blood", "Every puddle is worth 25% more Satiety.", "Cada poca vale 25% a mais de Saciedade.", function(t) t.sated = {multiplier = t.sated.multiplier + 0.25} end),
	branch("B", 11, "feastlong", "wing", "Lasting Gorge", "The buff of the feast lasts 25% longer.", "O buff do banquete dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "gluttony", "star", "Gluttony", "Every puddle is worth 50% more Satiety and you heal 5% of your maximum health.", "Cada poca vale 50% a mais de Saciedade e voce cura 5% da sua vida maxima.",
		function(t) t.sated = {multiplier = t.sated.multiplier + 0.5} add(t, "selfMend", 5) end, true)
}, {icon = "star"})

-- --- 10. Blood Rain --------------------------------------------------------------------------------------------------------------------------
-- glyph A Heavy Rain (light), glyph B Rain of Pools (pools)
SpellTree.define("bloodmage/blood rain", {
	g.edge(1, "Heavy Drops"), g.shred(2, "Flaying Rain", 1), g.rebate(3, "Frugal Rain"),
	g.gorge(4, "Gorged Rain"), g.desperation(5, "Reckless Rain"),
	node(6, "rainbleed", "mark", "Festering Rain", 2, 30, "Each pulse has 15% more chance to open a wound (Bleeding).", "Cada pulso tem 15% a mais de chance de abrir uma ferida (Sangramento).", function(t) add(t, "rainBleed", 15) end),

	branch("A", 7, "lighter", "wing", "Lighter Step", "You are 10% less slowed while it rains.", "Voce fica 10% menos lento durante a chuva.", function(t) t.light = {percent = math.max(0, t.light.percent - 0.1)} end),
	branch("A", 8, "heavier", "sword", "Heavier Rain", "The rain deals 10% more damage.", "A chuva causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "stormwalker", "star", "Storm Walker", "You are not slowed, the rain lasts 2 pulses longer and deals 15% more damage.", "Voce nao fica lento, a chuva dura 2 pulsos a mais e causa 15% a mais de dano.",
		function(t) t.light = {percent = 0} add(t, "rainPulses", 2) mult(t, 1.15) end, true),

	branch("B", 10, "morechance", "spread", "Richer Drops", "10% more of the drops leave a blood puddle.", "10% a mais das gotas deixam uma poca de sangue.", function(t) t.pools = {chance = t.pools.chance + 10} end),
	branch("B", 11, "soak", "drop", "Soaked in Blood", "You gain 1 point of Satiety each pulse while there are enemies in the rain.", "Voce ganha 1 ponto de Saciedade por pulso enquanto houver inimigos na chuva.", function(t) add(t, "soak", 1) end),
	branch("B", 12, "rainlake", "star", "Lake of Blood", "20% more of the drops leave a puddle and you gain 1 more point of Satiety per pulse.", "20% a mais das gotas deixam uma poca e voce ganha 1 ponto a mais de Saciedade por pulso.",
		function(t) t.pools = {chance = t.pools.chance + 20} add(t, "soak", 1) end, true)
}, {icon = "meteor"})

-- --- 11. Last Rite (ultimate) ----------------------------------------------------------------------------------------------------------------
-- glyph A Merciless Rite (damage), glyph B Rite of Renewal (heal)
SpellTree.define("bloodmage/last rite", {
	g.edge(1, "Final Edge"), g.rebate(2, "Frugal Rite"), g.shred(3, "Flaying Rite", 1),
	g.rending(4, "Rending Rite"), g.scent(5, "Scent of the Dying"), g.slain(6, "Harvest of Blood"),

	branch("A", 7, "mercilessmore", "sword", "Crueler Rite", "The rite deals 10% more damage.", "O rito causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "shockrite", "push", "Shocking Rite", "Each enemy hit has a 30% chance to be stopped for 1 second.", "Cada inimigo atingido tem 30% de chance de ficar parado por 1 segundo.", function(t) stun(t, 30, 1000) end),
	branch("A", 9, "verdict", "star", "Final Verdict", "The rite deals 20% more damage and the monsters hit lose 10% physical resistance for 8 seconds.", "O rito causa 20% a mais de dano e os monstros atingidos perdem 10% de resistencia fisica por 8 segundos.",
		function(t) mult(t, 1.2) shred(t, 10, 8) end, true),

	branch("B", 10, "renewmore", "drop", "Deeper Renewal", "You heal 8% more of your maximum health.", "Voce cura 8% a mais da sua vida maxima.", function(t) t.heal = {percent = t.heal.percent + 8} end),
	branch("B", 11, "bottomless", "drop", "Bottomless Cup", "You gain 10 more points of Satiety.", "Voce ganha 10 pontos a mais de Saciedade.", function(t) add(t, "taste", 10) end),
	branch("B", 12, "rebirth", "star", "Rite of Rebirth", "You heal 12% more of your maximum health and take 15% less damage for 8 seconds.", "Voce cura 12% a mais da sua vida maxima e recebe 15% menos dano por 8 segundos.",
		function(t) t.heal = {percent = t.heal.percent + 12} t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + 15, duration = 8000} end, true)
}, {icon = "skull"})
