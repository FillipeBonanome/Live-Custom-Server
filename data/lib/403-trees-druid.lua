-- Skill trees of the 10 Druid spells (keys "attack/ice wave", "attack/stone shower", "attack/avalanche", "attack/terra wave", "attack/wrath of nature",
-- "attack/eternal winter", "healing/heal friend", "healing/mass healing", "summon/undead legion", "support/wild growth rune"). The spells that the Druid
-- shares with the sorcerer (the Strikes) already have their trees. Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Druid different: the PARTY (healing it, ward, haste, being stronger with it), NATURE (roots, thorns, regrowth) and
-- ICE / EARTH. The nodes write the GENERIC fields described in data/lib/403-druid.lua; the scripts call Druid.cast / Druid.strike.
-- Dynamic nodes (Glyphs.multiplier is extended below): grove = {percent, max} +percent% damage / healing per party member within 5 sqm,
-- solo = x times while nobody of your party is within 5 sqm.
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "healing", "grove", "solo", "thrift", "mend", "partyMend", "partyWard", "aegis", "partyHaste", "shred", "slowAll",
	"stunAll", "rootAll", "manaHit", "sede", "leechParty", "slain", "hotAll", "cleanseHealed", "hasteHealed", "vitality", "bornGuard", "bornHaste",
	"renews", "thornSlow", "thornHeal",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"paralyze", "haste", "stun", "armor", "roll", "resist", "zone", "regrowth", "summon", "buff", "rain", "ring", "hot", "cleanse", "ward", "wide",
	"tiers", "harvest", "thorns", "lasting"}) do
	SpellTree.knownFields[name] = true
end

-- dynamic nodes of the Druid spells
local druidKeys = {
	["attack/ice wave"] = true, ["attack/stone shower"] = true, ["attack/avalanche"] = true, ["attack/terra wave"] = true,
	["attack/wrath of nature"] = true, ["attack/eternal winter"] = true, ["healing/heal friend"] = true, ["healing/mass healing"] = true,
	["support/wild growth rune"] = true
}

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(druidKeys[key] and (kind == "damage" or kind == "healing")) then
		local glyph = Glyphs.get(cid, key)
		if(glyph and (glyph.grove or glyph.solo)) then
			local others = #Glyphs.allies(cid, Druid.partyRadius) - 1
			if(glyph.grove) then
				value = value * (1 + glyph.grove.percent / 100 * math.min(others, glyph.grove.max))
			end

			if(glyph.solo and others == 0) then
				value = value * glyph.solo
			end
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

local function copy(source)
	local result = {}
	for key, value in pairs(source) do
		result[key] = value
	end

	return result
end

local function shred(t, percent, seconds)
	local old = t.shred
	t.shred = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, seconds * 1000)}
end

local function slowAll(t, percent, seconds)
	t.slowAll = {percent = math.max(t.slowAll and t.slowAll.percent or 0, percent), duration = math.max(t.slowAll and t.slowAll.duration or 0, seconds * 1000)}
end

local function stun(t, chance, ms)
	t.stunAll = {chance = math.max(t.stunAll and t.stunAll.chance or 0, chance), ms = math.max(t.stunAll and t.stunAll.ms or 0, ms)}
end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "flame", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.", function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.heal(slot, name)
	return node(slot, "edge", "drop", name, 1, 10, "+8% healing per rank.", "+8% de cura por rank.", function(t, rank) heals(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.thrift(slot, name)
	return node(slot, "thrift", "shield", name, 1, 15, "25% of the mana cost of the spell comes back.", "25% da mana gasta na magia volta.", function(t) add(t, "thrift", 25) end)
end

function g.siphon(slot, name)
	return node(slot, "siphon", "drop", name, 1, 15, "You recover 1% of your maximum mana for each enemy hit (up to 3).",
		"Voce recupera 1% da sua mana maxima por inimigo atingido (ate 3).", function(t) t.manaHit = {percent = 1, targets = 3} end)
end

function g.sede(slot, name)
	return node(slot, "leech", "drop", name, 1, 15, "You recover 1.5% of your maximum health for each enemy hit (up to 3).",
		"Voce recupera 1,5% da sua vida maxima por inimigo atingido (ate 3).", function(t) t.sede = {percent = 1.5, targets = 3} end)
end

function g.partyLeech(slot, name)
	return node(slot, "bounty", "spread", name, 1, 15, "You and your party within 4 sqm recover 1% of their health for each enemy hit (up to 5).",
		"Voce e sua party a ate 4 sqm recuperam 1% da vida por inimigo atingido (ate 5).", function(t) t.leechParty = {percent = 1, targets = 5, range = 4} end)
end

function g.shred(slot, name, tier)
	local percent, seconds = tier == 1 and 8 or 10, tier == 1 and 6 or 8
	return node(slot, "shred", "crack", name, tier, tier == 1 and 15 or 30,
		"The monsters hit lose " .. percent .. "% ice and earth resistance for " .. seconds .. " seconds.",
		"Os monstros atingidos perdem " .. percent .. "% de resistencia a gelo e terra por " .. seconds .. " segundos.", function(t) shred(t, percent, seconds) end)
end

function g.slow(slot, name, percent, seconds)
	return node(slot, "slow", "crack", name, 1, 15, "The enemies hit are slowed by " .. math.floor(percent * 100) .. "% for " .. seconds .. " seconds.",
		"Os inimigos atingidos ficam " .. math.floor(percent * 100) .. "% mais lentos por " .. seconds .. " segundos.", function(t) slowAll(t, percent, seconds) end)
end

function g.root(slot, name)
	return node(slot, "root", "mark", name, 2, 30, "The monsters hit cannot walk for 1.5 seconds (they can still attack).", "Os monstros atingidos nao conseguem andar por 1,5 segundo (ainda podem atacar).",
		function(t) t.rootAll = {ms = 1500} end)
end

function g.stun(slot, name)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a 20% chance to be stopped for 1 second.", "Cada inimigo atingido tem 20% de chance de ficar parado por 1 segundo.",
		function(t) stun(t, 20, 1000) end)
end

function g.grove(slot, name)
	return node(slot, "grove", "spread", name, 2, 30, "+4% damage and healing for each other party member within 5 sqm (up to 5).",
		"+4% de dano e cura por outro membro da party a ate 5 sqm (ate 5).", function(t) t.grove = {percent = 4, max = 5} end)
end

function g.solo(slot, name)
	return node(slot, "solo", "mark", name, 2, 30, "+25% damage and healing while nobody of your party is within 5 sqm.", "+25% de dano e cura enquanto ninguem da sua party estiver a ate 5 sqm.",
		function(t) t.solo = 1.25 end)
end

function g.slain(slot, name)
	return node(slot, "slain", "skull", name, 2, 30, "Each kill with the spell gives back 3% of your maximum mana and heals you 4% of your maximum health.",
		"Cada morte com a magia devolve 3% da sua mana maxima e cura 4% da sua vida maxima.", function(t) t.slain = {mana = 3, heal = 4} end)
end

function g.mend(slot, name, percent, tier)
	return node(slot, "mend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "mend", percent) end)
end

function g.partyMend(slot, name, percent)
	return node(slot, "partymend", "drop", name, 2, 30, "You and your party within 5 sqm recover " .. percent .. "% of their health when you cast it.",
		"Voce e sua party a ate 5 sqm recuperam " .. percent .. "% da vida ao usar a magia.", function(t) add(t, "partyMend", percent) end)
end

function g.partyWard(slot, name, percent, seconds)
	return node(slot, "partyward", "shield", name, 2, 30, "You and your party within 5 sqm take " .. percent .. "% less damage from every element for " .. seconds .. " seconds.",
		"Voce e sua party a ate 5 sqm recebem " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos.",
		function(t) t.partyWard = {percent = (t.partyWard and t.partyWard.percent or 0) + percent, duration = seconds * 1000} end)
end

function g.partyHaste(slot, name, seconds)
	return node(slot, "partyhaste", "wing", name, 2, 30, "You and your party within 5 sqm gain haste for " .. seconds .. " seconds.", "Voce e sua party a ate 5 sqm ganham haste por " .. seconds .. " segundos.",
		function(t) t.partyHaste = math.max(t.partyHaste or 0, seconds * 1000) end)
end

function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.",
		function(t) t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + percent, duration = seconds * 1000} end)
end

-- --- 1. Ice Wave ------------------------------------------------------------------------------------------------------------------------
-- glyph A Frostbite (paralyze), glyph B Glacial Slide (haste)
SpellTree.define("attack/ice wave", {
	g.edge(1, "Biting Frost"), g.shred(2, "Brittle Ice", 1), g.sede(3, "Frost Leech"),
	g.grove(4, "Frost Pack"), g.root(5, "Frozen Roots"), g.stun(6, "Cold Snap"),

	branch("A", 7, "deeper", "crack", "Deeper Frostbite", "The slow is 15% stronger.", "A lentidao e 15% mais forte.",
		function(t) t.paralyze = {percent = math.min(0.9, t.paralyze.percent + 0.15), duration = t.paralyze.duration} end),
	branch("A", 8, "lasting", "wing", "Lasting Frostbite", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.",
		function(t) t.paralyze = {percent = t.paralyze.percent, duration = t.paralyze.duration + 2000} end),
	branch("A", 9, "zero", "star", "Absolute Zero", "The slow becomes 80% and each enemy has a 25% chance to be stopped for 1 second.", "A lentidao passa a 80% e cada inimigo tem 25% de chance de ficar parado por 1 segundo.",
		function(t) t.paralyze = {percent = 0.8, duration = t.paralyze.duration} stun(t, 25, 1000) end, true),

	branch("B", 10, "slidelong", "wing", "Longer Slide", "The haste lasts 2 seconds longer.", "O haste dura 2 segundos a mais.", function(t) t.haste = {duration = t.haste.duration + 2000} end),
	branch("B", 11, "glacialfocus", "drop", "Glacial Focus", "You recover 1% of your maximum mana for each enemy hit.", "Voce recupera 1% da sua mana maxima por inimigo atingido.",
		function(t) t.manaHit = {percent = 1, targets = 3} end),
	branch("B", 12, "skater", "star", "Ice Skater", "The haste lasts 4 seconds longer and your party within 5 sqm gains haste for 3 seconds.", "O haste dura 4 segundos a mais e sua party a ate 5 sqm ganha haste por 3 segundos.",
		function(t) t.haste = {duration = t.haste.duration + 4000} t.partyHaste = math.max(t.partyHaste or 0, 3000) end, true)
}, {icon = "crack"})

-- --- 2. Stone Shower --------------------------------------------------------------------------------------------------------------------
-- glyph A Stunning Stones (stun), glyph B Gravel Armor (armor)
SpellTree.define("attack/stone shower", {
	g.edge(1, "Heavy Stones"), g.thrift(2, "Thrifty Shower"), g.slow(3, "Mud Shower", 0.3, 2),
	g.grove(4, "Rockslide Pack"), g.solo(5, "Lone Mountain"), g.root(6, "Rock Roots"),

	branch("A", 7, "chancemore", "push", "Heavier Stones", "The stun chance goes up by 15%.", "A chance de paralisia sobe 15%.",
		function(t) t.stun = {chance = t.stun.chance + 15, percent = t.stun.percent, duration = t.stun.duration} end),
	branch("A", 8, "stunlong", "wing", "Lasting Stun", "The stun lasts 0.7 second longer.", "A paralisia dura 0,7 segundo a mais.",
		function(t) t.stun = {chance = t.stun.chance, percent = t.stun.percent, duration = t.stun.duration + 700} end),
	branch("A", 9, "landslide", "star", "Landslide", "The stun chance goes up by 25% and it lasts 1 second longer.", "A chance de paralisia sobe 25% e ela dura 1 segundo a mais.",
		function(t) t.stun = {chance = t.stun.chance + 25, percent = t.stun.percent, duration = t.stun.duration + 1000} end, true),

	branch("B", 10, "gravelmore", "shield", "Thicker Gravel", "You take 10% less physical and earth damage more.", "Voce recebe 10% menos dano fisico e de terra a mais.",
		function(t) t.armor = {duration = t.armor.duration, physical = t.armor.physical + 10, earth = t.armor.earth + 10} end),
	branch("B", 11, "gravellong", "wing", "Lasting Gravel", "The armor lasts 4 seconds longer.", "A armadura dura 4 segundos a mais.",
		function(t) t.armor = {duration = t.armor.duration + 4000, physical = t.armor.physical, earth = t.armor.earth} end),
	branch("B", 12, "mountainhide", "star", "Mountain Hide", "You take 15% less physical and earth damage more and heal 8% of your maximum health.", "Voce recebe 15% menos dano fisico e de terra a mais e cura 8% da sua vida maxima.",
		function(t) t.armor = {duration = t.armor.duration, physical = t.armor.physical + 15, earth = t.armor.earth + 15} add(t, "mend", 8) end, true)
}, {icon = "shield"})

-- --- 3. Avalanche -----------------------------------------------------------------------------------------------------------------------
-- glyph A Rolling Avalanche (roll), glyph B Shatterfrost (resist)
SpellTree.define("attack/avalanche", {
	g.edge(1, "Heavy Ice"), g.shred(2, "Cracking Ice", 1), g.siphon(3, "Avalanche Sip"),
	g.grove(4, "Avalanche Pack"), g.stun(5, "Cold Impact"), g.slain(6, "Frozen Harvest"),

	branch("A", 7, "rollmore", "burst", "Heavier Roll", "The second impact deals 20% more of the damage.", "O segundo impacto causa 20% a mais do dano.",
		function(t) t.roll = {distance = t.roll.distance, delay = t.roll.delay, percent = t.roll.percent + 20} end),
	branch("A", 8, "rollfast", "wing", "Faster Roll", "The second impact comes 0.2 second earlier.", "O segundo impacto vem 0,2 segundo antes.",
		function(t) t.roll = {distance = t.roll.distance, delay = t.roll.delay - 200, percent = t.roll.percent} end),
	branch("A", 9, "endless", "star", "Endless Avalanche", "The second impact deals 40% more of the damage and goes 2 sqm further.", "O segundo impacto causa 40% a mais do dano e vai 2 sqm mais longe.",
		function(t) t.roll = {distance = t.roll.distance + 2, delay = t.roll.delay, percent = t.roll.percent + 40} end, true),

	branch("B", 10, "shattermore", "crack", "Deeper Shatter", "The monsters lose 10% more ice resistance.", "Os monstros perdem 10% a mais de resistencia a gelo.",
		function(t) t.resist = {percent = t.resist.percent + 10, duration = t.resist.duration} end),
	branch("B", 11, "shatterlong", "wing", "Lasting Shatter", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent, duration = t.resist.duration + 4000} end),
	branch("B", 12, "deepfreeze", "star", "Deep Freeze", "The monsters lose 15% more resistance for 4 seconds longer and are slowed by 40% for 3 seconds.", "Os monstros perdem 15% a mais de resistencia por 4 segundos a mais e ficam 40% mais lentos por 3 segundos.",
		function(t) t.resist = {percent = t.resist.percent + 15, duration = t.resist.duration + 4000} slowAll(t, 0.4, 3) end, true)
}, {icon = "drop"})

-- --- 4. Terra Wave ----------------------------------------------------------------------------------------------------------------------
-- glyph A Thorn Field (zone), glyph B Regrowth (regrowth)
SpellTree.define("attack/terra wave", {
	g.edge(1, "Heavy Roots"), g.partyLeech(2, "Wave of Life"), g.shred(3, "Eroding Earth", 1),
	g.grove(4, "Grove Wave"), g.root(5, "Binding Roots"), g.slain(6, "Earthly Harvest"),

	branch("A", 7, "morethorns", "spread", "More Thorns", "The chance of a tile turning into thorns goes up by 20%.", "A chance de um tile virar espinhos sobe 20%.",
		function(t) t.zone = {chance = math.min(100, t.zone.chance + 20), ticks = t.zone.ticks, interval = t.zone.interval, percent = t.zone.percent} end),
	branch("A", 8, "sharperthorns", "sword", "Sharper Thorns", "The thorns deal 40% more of the damage in total.", "Os espinhos causam 40% a mais do dano no total.",
		function(t) t.zone = {chance = t.zone.chance, ticks = t.zone.ticks, interval = t.zone.interval, percent = t.zone.percent + 40} end),
	branch("A", 9, "briar", "star", "Briar Patch", "The chance of thorns goes up by 30% and they deal 80% more of the damage in total.", "A chance de espinhos sobe 30% e eles causam 80% a mais do dano no total.",
		function(t) t.zone = {chance = math.min(100, t.zone.chance + 30), ticks = t.zone.ticks, interval = t.zone.interval, percent = t.zone.percent + 80} end, true),

	branch("B", 10, "regrowmore", "drop", "Richer Regrowth", "The healing is 3% of the damage bigger.", "A cura e 3% do dano maior.",
		function(t) t.regrowth = {percent = t.regrowth.percent + 3, targets = t.regrowth.targets, range = t.regrowth.range} end),
	branch("B", 11, "regrowtargets", "spread", "Wider Regrowth", "The healing counts up to 3 more enemies.", "A cura conta ate 3 inimigos a mais.",
		function(t) t.regrowth = {percent = t.regrowth.percent, targets = t.regrowth.targets + 3, range = t.regrowth.range} end),
	branch("B", 12, "overgrowth", "star", "Overgrowth", "The healing is 5% of the damage bigger, counts 3 more enemies and reaches 2 sqm further.", "A cura e 5% do dano maior, conta 3 inimigos a mais e alcanca 2 sqm a mais.",
		function(t) t.regrowth = {percent = t.regrowth.percent + 5, targets = t.regrowth.targets + 3, range = t.regrowth.range + 2} end, true)
}, {icon = "spread"})

-- --- 5. Wrath of Nature ------------------------------------------------------------------------------------------------------------------
-- glyph A Living Forest (summon), glyph B Primal Fury (buff)
SpellTree.define("attack/wrath of nature", {
	g.edge(1, "Heavy Wrath"), g.thrift(2, "Thrifty Wrath"), g.partyLeech(3, "Breath of the Forest"),
	g.grove(4, "Grove Wrath"), g.solo(5, "Lone Wolf"), g.aegis(6, "Bark Skin", 10, 6),

	branch("A", 7, "forestlong", "wing", "Longer Forest", "The creatures of the forest last 4 seconds longer.", "As criaturas da floresta duram 4 segundos a mais.",
		function(t) local s = copy(t.summon) s.duration = s.duration + 4000 t.summon = s end),
	branch("A", 8, "forestmore", "spread", "Wider Forest", "Up to 5 more creatures.", "Ate 5 criaturas a mais.",
		function(t) local s = copy(t.summon) s.max = s.max + 5 t.summon = s end),
	branch("A", 9, "ancient", "star", "Ancient Forest", "The creatures last 6 seconds longer and up to 5 more come.", "As criaturas duram 6 segundos a mais e vem ate 5 a mais.",
		function(t) local s = copy(t.summon) s.duration = s.duration + 6000 s.max = s.max + 5 t.summon = s end, true),

	branch("B", 10, "furymore", "flame", "Fiercer Fury", "+10% earth damage more.", "+10% de dano de terra a mais.",
		function(t) t.buff = {duration = t.buff.duration, amp = t.buff.amp + 10, regen = t.buff.regen} end),
	branch("B", 11, "regenmore", "drop", "Deeper Roots", "1% more of your health back every second.", "Mais 1% da sua vida de volta por segundo.",
		function(t) t.buff = {duration = t.buff.duration, amp = t.buff.amp, regen = t.buff.regen + 1} end),
	branch("B", 12, "primalrage", "star", "Primal Rage", "+20% earth damage more, 2% more health back every second and the buff lasts 5 seconds longer.", "+20% de dano de terra a mais, 2% a mais de vida por segundo e o buff dura 5 segundos a mais.",
		function(t) t.buff = {duration = t.buff.duration + 5000, amp = t.buff.amp + 20, regen = t.buff.regen + 2} end, true)
}, {icon = "star"})

-- --- 6. Eternal Winter -------------------------------------------------------------------------------------------------------------------
-- glyph A Hailstorm (rain), glyph B Glacial Cyclone (ring)
SpellTree.define("attack/eternal winter", {
	g.edge(1, "Heavy Winter"), g.slow(2, "Bitter Cold", 0.3, 3), g.shred(3, "Brittle Winter", 1),
	g.grove(4, "Winter Pack"), g.root(5, "Frozen Ground"), g.stun(6, "Deep Freeze"),

	branch("A", 7, "moreshards", "burst", "More Shards", "30 more shards fall.", "Caem mais 30 estilhacos.",
		function(t) local r = copy(t.rain) r.drops = r.drops + 30 t.rain = r end),
	branch("A", 8, "sharpershards", "sword", "Sharper Shards", "Each shard deals 10% more of the damage.", "Cada estilhaco causa 10% a mais do dano.",
		function(t) local r = copy(t.rain) r.share = r.share + 0.1 t.rain = r end),
	branch("A", 9, "blizzard", "star", "Blizzard", "60 more shards fall and each one deals 10% more of the damage.", "Caem mais 60 estilhacos e cada um causa 10% a mais do dano.",
		function(t) local r = copy(t.rain) r.drops = r.drops + 60 r.share = r.share + 0.1 t.rain = r end, true),

	branch("B", 10, "cyclonemore", "sword", "Fiercer Cyclone", "Each turn deals 15% more damage.", "Cada volta causa 15% a mais de dano.", function(t) mult(t, 1.15) end),
	branch("B", 11, "cyclonefast", "wing", "Faster Cyclone", "Each turn is 0.3 second faster.", "Cada volta e 0,3 segundo mais rapida.",
		function(t) local r = copy(t.ring) r.sweep = r.sweep - 300 t.ring = r end),
	branch("B", 12, "absolute", "star", "Absolute Cyclone", "The disc sweeps 3 times, each turn with 5% less of the damage.", "O disco varre 3 vezes, cada volta com 5% a menos do dano.",
		function(t) local r = copy(t.ring) r.turns = 3 t.ring = r mult(t, 0.95) end, true)
}, {icon = "bolt"})

-- --- 7. Heal Friend -----------------------------------------------------------------------------------------------------------------------
-- glyph A Rejuvenation (hot), glyph B Swift Remedy (cleanse, haste)
SpellTree.define("healing/heal friend", {
	g.heal(1, "Deeper Heal"), g.thrift(2, "Thrifty Heal"), g.mend(3, "Shared Warmth", 5),
	g.grove(4, "Circle of Life"), g.partyMend(5, "Nature's Touch", 5), g.partyWard(6, "Verdant Guard", 10, 6),

	branch("A", 7, "hotmore", "drop", "Richer Rejuvenation", "The heal over time is 20% bigger.", "A cura ao longo do tempo e 20% maior.",
		function(t) t.hot = {percent = t.hot.percent + 20, ticks = t.hot.ticks, interval = t.hot.interval} end),
	branch("A", 8, "hotlong", "wing", "Lasting Rejuvenation", "The heal over time lasts 2 seconds longer.", "A cura ao longo do tempo dura 2 segundos a mais.",
		function(t) t.hot = {percent = t.hot.percent, ticks = t.hot.ticks + 2, interval = t.hot.interval} end),
	branch("A", 9, "spring", "star", "Eternal Spring", "The heal over time is 40% bigger and lasts 3 seconds longer.", "A cura ao longo do tempo e 40% maior e dura 3 segundos a mais.",
		function(t) t.hot = {percent = t.hot.percent + 40, ticks = t.hot.ticks + 3, interval = t.hot.interval} end, true),

	branch("B", 10, "hastemore", "wing", "Longer Remedy", "The haste lasts 3 seconds longer.", "O haste dura 3 segundos a mais.",
		function(t) t.haste = {duration = t.haste.duration + 3000} end),
	branch("B", 11, "cleansing", "shield", "Cleansing Aura", "You take 10% less damage from every element for 6 seconds after the cast.", "Voce recebe 10% menos dano de todo elemento por 6 segundos depois de usar.",
		function(t) t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + 10, duration = 6000} end),
	branch("B", 12, "panacea", "star", "Panacea", "The haste lasts 4 seconds longer, the heal is 15% bigger and your party within 5 sqm recovers 5% of their health.", "O haste dura 4 segundos a mais, a cura e 15% maior e sua party a ate 5 sqm recupera 5% da vida.",
		function(t) t.haste = {duration = t.haste.duration + 4000} heals(t, 1.15) add(t, "partyMend", 5) end, true)
}, {icon = "drop"})

-- --- 8. Mass Healing ----------------------------------------------------------------------------------------------------------------------
-- glyph A Verdant Ward (ward), glyph B Blooming Circle (wide, healing)
SpellTree.define("healing/mass healing", {
	g.heal(1, "Fuller Circle"), g.thrift(2, "Thrifty Circle"),
	node(3, "gentle", "drop", "Gentle Rain", 1, 15, "Every player healed recovers 1% of their health every second for 5 seconds.", "Todo jogador curado recupera 1% da vida por segundo por 5 segundos.",
		function(t) t.hotAll = {percent = 1, ticks = 5} end),
	g.grove(4, "Circle of Friends"),
	node(5, "cleansehealed", "cross", "Purifying Rain", 2, 30, "Every player healed loses every harmful condition.", "Todo jogador curado perde toda condicao nociva.", function(t) t.cleanseHealed = true end),
	node(6, "hastehealed", "wing", "Rushing Rain", 2, 30, "Every player healed gains haste for 3 seconds.", "Todo jogador curado ganha haste por 3 segundos.", function(t) t.hasteHealed = 3000 end),

	branch("A", 7, "wardmore", "shield", "Thicker Ward", "The ward blocks 5% more damage.", "A protecao bloqueia 5% a mais de dano.",
		function(t) t.ward = {percent = t.ward.percent + 5, duration = t.ward.duration} end),
	branch("A", 8, "wardlong", "wing", "Lasting Ward", "The ward lasts 4 seconds longer.", "A protecao dura 4 segundos a mais.",
		function(t) t.ward = {percent = t.ward.percent, duration = t.ward.duration + 4000} end),
	branch("A", 9, "aegis", "star", "Verdant Aegis", "The ward blocks 10% more damage and lasts 4 seconds longer.", "A protecao bloqueia 10% a mais de dano e dura 4 segundos a mais.",
		function(t) t.ward = {percent = t.ward.percent + 10, duration = t.ward.duration + 4000} end, true),

	branch("B", 10, "bloomheal", "drop", "Fuller Bloom", "The healing is 10% higher.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 11, "bloomrain", "drop", "Lingering Bloom", "The healing over time is 1% stronger every second.", "A cura ao longo do tempo e 1% mais forte por segundo.",
		function(t) t.hotAll = {percent = (t.hotAll and t.hotAll.percent or 0) + 1, ticks = t.hotAll and t.hotAll.ticks or 5} end),
	branch("B", 12, "meadow", "star", "Blooming Meadow", "The healing is 20% higher and the healing over time lasts 3 seconds longer.", "A cura e 20% maior e a cura ao longo do tempo dura 3 segundos a mais.",
		function(t) heals(t, 1.2) t.hotAll = {percent = t.hotAll and t.hotAll.percent or 1, ticks = (t.hotAll and t.hotAll.ticks or 5) + 3} end, true)
}, {icon = "spread"})

-- --- 9. Undead Legion --------------------------------------------------------------------------------------------------------------------
-- glyph A Dread Legion (tiers), glyph B Soul Harvest (harvest)
SpellTree.define("summon/undead legion", {
	g.thrift(1, "Thrifty Legion"),
	node(2, "vigor", "shield", "Grave Vigor", 1, 15, "The raised creatures have 20% more health.", "As criaturas levantadas tem 20% a mais de vida.", function(t) t.vitality = (t.vitality or 1) + 0.2 end),
	node(3, "bornguard", "shield", "Cold Skin", 1, 15, "The raised creatures take 8% less damage from every element.", "As criaturas levantadas recebem 8% menos dano de todo elemento.", function(t) add(t, "bornGuard", 8) end),
	node(4, "bornhaste", "wing", "Restless Dead", 2, 30, "The raised creatures are raised with haste.", "As criaturas levantadas nascem com haste.", function(t) t.bornHaste = true end),
	g.mend(5, "Marrow Warmth", 8, 2), g.aegis(6, "Graveyard Mist", 10, 8),

	branch("A", 7, "vitality", "shield", "Fleshier Dead", "The raised creatures have 20% more health.", "As criaturas levantadas tem 20% a mais de vida.", function(t) t.vitality = (t.vitality or 1) + 0.2 end),
	branch("A", 8, "guardmore", "shield", "Frozen Skin", "The raised creatures take 8% less damage more.", "As criaturas levantadas recebem 8% menos dano a mais.", function(t) add(t, "bornGuard", 8) end),
	branch("A", 9, "dread", "star", "Dread Army", "The raised creatures have 40% more health, take 8% less damage more and are raised with haste.", "As criaturas levantadas tem 40% a mais de vida, recebem 8% menos dano a mais e nascem com haste.",
		function(t) t.vitality = (t.vitality or 1) + 0.4 add(t, "bornGuard", 8) t.bornHaste = true end, true),

	branch("B", 10, "harvestmore", "drop", "Richer Harvest", "Each creature gives back 2% more.", "Cada criatura devolve 2% a mais.",
		function(t) t.harvest = {percent = t.harvest.percent + 2, max = t.harvest.max} end),
	branch("B", 11, "harvestcap", "spread", "Wider Harvest", "The harvest counts up to 3 more creatures.", "A colheita conta ate 3 criaturas a mais.",
		function(t) t.harvest = {percent = t.harvest.percent, max = t.harvest.max + 3} end),
	branch("B", 12, "reaper", "star", "Soul Reaper", "Each creature gives back 3% more and the harvest counts up to 5 more.", "Cada criatura devolve 3% a mais e a colheita conta ate 5 a mais.",
		function(t) t.harvest = {percent = t.harvest.percent + 3, max = t.harvest.max + 5} end, true)
}, {icon = "skull"})

-- --- 10. Wild Growth ---------------------------------------------------------------------------------------------------------------------
-- glyph A Thornwall (thorns), glyph B Lasting Growth (lasting)
SpellTree.define("support/wild growth rune", {
	g.edge(1, "Sharp Thorns"),
	node(2, "vines", "crack", "Clinging Vines", 1, 15, "The wild growth has thorns (5 seconds if it had none) that slow the creatures they hurt by 30% for 2 seconds.",
		"A vegetacao tem espinhos (5 segundos se nao tinha) que deixam as criaturas que ferem 30% mais lentas por 2 segundos.",
		function(t) t.thornSlow = {percent = 0.3, duration = 2000} t.thorns = t.thorns or {ticks = 5, interval = 1000} end),
	node(3, "roots", "drop", "Nourishing Roots", 1, 15, "The wild growth has thorns (5 seconds if it had none); each pulse that hurts somebody heals you 2% of your maximum health.",
		"A vegetacao tem espinhos (5 segundos se nao tinha); cada pulso que fere alguem cura voce em 2% da sua vida maxima.",
		function(t) add(t, "thornHeal", 2) t.thorns = t.thorns or {ticks = 5, interval = 1000} end),
	node(4, "evergrowth", "wing", "Evergrowth", 2, 30, "The wild growth is renewed once more before it decays.", "A vegetacao e renovada mais uma vez antes de sumir.", function(t) add(t, "renews", 1) end),
	g.aegis(5, "Bark Skin", 10, 6), g.partyWard(6, "Forest Ward", 10, 6),

	branch("A", 7, "thornlong", "wing", "Longer Thorns", "The thorns hurt for 5 pulses more.", "Os espinhos ferem por 5 pulsos a mais.",
		function(t) t.thorns = {ticks = t.thorns.ticks + 5, interval = t.thorns.interval} end),
	branch("A", 8, "thornedge", "sword", "Sharper Thornwall", "+15% damage.", "+15% de dano.", function(t) mult(t, 1.15) end),
	branch("A", 9, "fortress", "star", "Thorn Fortress", "The thorns hurt for 10 pulses more and deal 25% more damage.", "Os espinhos ferem por 10 pulsos a mais e causam 25% a mais de dano.",
		function(t) t.thorns = {ticks = t.thorns.ticks + 10, interval = t.thorns.interval} mult(t, 1.25) end, true),

	branch("B", 10, "evermore", "wing", "Longer Growth", "The wild growth is renewed once more.", "A vegetacao e renovada mais uma vez.", function(t) add(t, "renews", 1) end),
	branch("B", 11, "rootsmore", "drop", "Deeper Roots", "The thorns heal you 2% more of your maximum health per pulse that hurts somebody.", "Os espinhos curam voce em 2% a mais da vida maxima por pulso que fere alguem.",
		function(t) add(t, "thornHeal", 2) end),
	branch("B", 12, "ancientroots", "star", "Ancient Roots", "The wild growth is renewed twice more and the thorns slow 20% more.", "A vegetacao e renovada mais duas vezes e os espinhos deixam 20% mais lento.",
		function(t) add(t, "renews", 2) t.thornSlow = {percent = (t.thornSlow and t.thornSlow.percent or 0.3) + 0.2, duration = t.thornSlow and t.thornSlow.duration or 2000} end, true)
}, {icon = "flame"})
