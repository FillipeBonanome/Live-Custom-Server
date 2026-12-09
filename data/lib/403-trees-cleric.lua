-- Skill trees of the 19 Cleric spells (keys "attack/holy ray" ... "support/radiant strikes"; the Hierophant shares them). Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Cleric different: FAITH (the stacks that the holy spells build), the PARTY (healing, ward, haste, mana) and HOLY damage
-- that heals. The nodes write the GENERIC fields described in data/lib/403-cleric.lua; the scripts call Cleric.cast / Cleric.strike.
-- Dynamic nodes (Glyphs.multiplier is extended below, for damage and healing):
--   devotion = {percent}        +percent% for each stack of Faith you have
--   fellowship = {percent, max}  +percent% for each other party member within 5 sqm
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "healing", "devotion", "fellowship", "faithGain", "faithLong", "faithMax", "thrift", "selfMend", "partyMend", "partyWard",
	"partyHaste", "partyMana", "aegis", "lengthen", "shred", "slowAll", "stunAll", "manaHit", "sede", "smite", "slain",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"mend", "faith", "long", "haste", "wide", "echo", "longer", "mana", "cleave", "stun", "delay", "mass", "pulses", "mercy", "resist", "paralyze", "slow",
	"grace", "twin", "cleanse", "ward", "radius", "regen", "immune", "ticks", "salvation", "reinforced", "burst", "critical", "share", "buff", "heal"}) do
	SpellTree.knownFields[name] = true
end

local clericKeys = {}
for _, key in ipairs({"attack/holy ray", "attack/divine lance", "attack/holy nova", "attack/rain of light", "attack/celestial hammer", "attack/judgment",
	"attack/pillar of light", "attack/sacred wave", "attack/divine tempest", "healing/soothing touch", "healing/group blessing", "healing/purify",
	"healing/final prayer", "support/shield of faith", "support/holy fury", "support/divine grace", "support/wall of light",
	"support/divine vitality", "support/radiant strikes"}) do
	clericKeys[key] = true
end

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(clericKeys[key] and (kind == "damage" or kind == "healing")) then
		local glyph = Glyphs.get(cid, key)
		if(glyph and glyph.devotion) then
			value = value * (1 + glyph.devotion.percent / 100 * Cleric.faithStacks(cid))
		end

		if(glyph and glyph.fellowship) then
			local others = #Cleric.allies(cid, getCreaturePosition(cid), Cleric.partyRadius) - 1
			value = value * (1 + glyph.fellowship.percent / 100 * math.min(others, glyph.fellowship.max))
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

local function partyWard(t, percent, seconds)
	local old = t.partyWard
	t.partyWard = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, seconds * 1000)}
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

function g.siphon(slot, name)
	return node(slot, "siphon", "star", name, 1, 15, "You recover 1% of your maximum mana for each enemy hit (up to 3).",
		"Voce recupera 1% da sua mana maxima por inimigo atingido (ate 3).", function(t) t.manaHit = {percent = 1, targets = 3} end)
end

function g.sede(slot, name)
	return node(slot, "leech", "drop", name, 1, 15, "You recover 1.5% of your maximum health for each enemy hit (up to 3).",
		"Voce recupera 1,5% da sua vida maxima por inimigo atingido (ate 3).", function(t) t.sede = {percent = 1.5, targets = 3} end)
end

function g.smite(slot, name)
	return node(slot, "smite", "spread", name, 1, 15, "You and your party within 5 sqm recover 1% of their health for each enemy hit (up to 5).",
		"Voce e sua party a ate 5 sqm recuperam 1% da vida por inimigo atingido (ate 5).", function(t) t.smite = {percent = 1, targets = 5} end)
end

function g.shred(slot, name, tier)
	local percent, seconds = tier == 1 and 8 or 10, tier == 1 and 6 or 8
	return node(slot, "shred", "crack", name, tier, tier == 1 and 15 or 30,
		"The monsters hit lose " .. percent .. "% holy resistance for " .. seconds .. " seconds.",
		"Os monstros atingidos perdem " .. percent .. "% de resistencia sagrada por " .. seconds .. " segundos.", function(t) shred(t, percent, seconds) end)
end

function g.slow(slot, name, percent, seconds)
	return node(slot, "slow", "crack", name, 1, 15, "The enemies hit are slowed by " .. math.floor(percent * 100) .. "% for " .. seconds .. " seconds.",
		"Os inimigos atingidos ficam " .. math.floor(percent * 100) .. "% mais lentos por " .. seconds .. " segundos.",
		function(t) t.slowAll = {percent = percent, duration = seconds * 1000} end)
end

function g.stun(slot, name)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a 20% chance to be stopped for 1 second.", "Cada inimigo atingido tem 20% de chance de ficar parado por 1 segundo.",
		function(t) stun(t, 20, 1000) end)
end

function g.slain(slot, name)
	return node(slot, "slain", "skull", name, 2, 30, "Each kill with the spell gives back 3% of your maximum mana and heals you 4% of your maximum health.",
		"Cada morte com a magia devolve 3% da sua mana maxima e cura 4% da sua vida maxima.", function(t) t.slain = {mana = 3, heal = 4} end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The buffs of the spell last 25% longer.", "Os buffs da magia duram 25% mais.", function(t) lengthen(t) end)
end

-- Faith
function g.faithGain(slot, name)
	return node(slot, "fervor", "burst", name, 1, 15, "The spell gives 1 extra stack of Faith.", "A magia da 1 stack extra de Faith.", function(t) add(t, "faithGain", 1) end)
end

function g.faithLong(slot, name)
	return node(slot, "faithlong", "wing", name, 2, 30, "The Faith lasts 50% longer.", "A Faith dura 50% mais.", function(t) t.faithLong = (t.faithLong or 1) + 0.5 end)
end

function g.faithMax(slot, name)
	return node(slot, "faithmax", "star", name, 2, 30, "You can have up to 2 more stacks of Faith.", "Voce pode ter ate 2 stacks a mais de Faith.", function(t) add(t, "faithMax", 2) end)
end

function g.devotion(slot, name)
	return node(slot, "devotion", "star", name, 2, 30, "+2% damage and healing for each stack of Faith you have.", "+2% de dano e cura por stack de Faith que voce tiver.",
		function(t) t.devotion = {percent = 2} end)
end

function g.fellowship(slot, name)
	return node(slot, "fellowship", "spread", name, 2, 30, "+4% damage and healing for each other party member within 5 sqm (up to 5).",
		"+4% de dano e cura por outro membro da party a ate 5 sqm (ate 5).", function(t) t.fellowship = {percent = 4, max = 5} end)
end

-- the party and you
function g.selfMend(slot, name, percent, tier)
	return node(slot, "selfmend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", percent) end)
end

function g.partyMend(slot, name, percent)
	return node(slot, "partymend", "drop", name, 2, 30, "You and your party within 5 sqm recover " .. percent .. "% of their health when you cast it.",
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

function g.partyMana(slot, name, percent)
	return node(slot, "partymana", "star", name, 2, 30, "You and your party within 5 sqm recover " .. percent .. "% of their maximum mana when you cast it.",
		"Voce e sua party a ate 5 sqm recuperam " .. percent .. "% da mana maxima ao usar a magia.", function(t) add(t, "partyMana", percent) end)
end

function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.",
		function(t) t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + percent, duration = seconds * 1000} end)
end

-- =============================================================== ATTACKS =======================================================================

-- --- 1. Holy Ray (spam spell) ---------------------------------------------------------------------------------------------------------------
-- glyph A Mending Ray (mend), glyph B Zealous Ray (faith)
SpellTree.define("attack/holy ray", {
	g.edge(1, "Piercing Light"), g.thrift(2, "Thrifty Ray"), g.smite(3, "Ray of Mercy"),
	g.devotion(4, "Devout Ray"), g.fellowship(5, "Choir of Light"), g.faithMax(6, "Zealot"),

	branch("A", 7, "mendmore", "drop", "Richer Mending", "The ray heals 15% more of the damage.", "O raio cura 15% a mais do dano.",
		function(t) t.mend = {percent = t.mend.percent + 15, radius = t.mend.radius} end),
	branch("A", 8, "mendwide", "spread", "Wider Mending", "The mending reaches 3 sqm further.", "A cura alcanca 3 sqm a mais.",
		function(t) t.mend = {percent = t.mend.percent, radius = t.mend.radius + 3} end),
	branch("A", 9, "radiantmend", "star", "Radiant Mending", "The ray heals 30% more of the damage and reaches 3 sqm further.", "O raio cura 30% a mais do dano e alcanca 3 sqm a mais.",
		function(t) t.mend = {percent = t.mend.percent + 30, radius = t.mend.radius + 3} end, true),

	branch("B", 10, "morefaith", "burst", "Deeper Zeal", "The ray gives 1 more stack of Faith.", "O raio da 1 stack a mais de Faith.", function(t) t.faith = t.faith + 1 end),
	branch("B", 11, "faithlasts", "wing", "Lasting Zeal", "The Faith lasts 50% longer.", "A Faith dura 50% mais.", function(t) t.faithLong = (t.faithLong or 1) + 0.5 end),
	branch("B", 12, "burning", "star", "Burning Zeal", "The ray gives 1 more stack of Faith and you can have up to 2 more stacks.", "O raio da 1 stack a mais de Faith e voce pode ter ate 2 stacks a mais.",
		function(t) t.faith = t.faith + 1 add(t, "faithMax", 2) end, true)
}, {icon = "flame"})

-- --- 2. Divine Lance -----------------------------------------------------------------------------------------------------------------------
-- glyph A Long Lance (damage, healing, long), glyph B Guiding Light (healing, haste)
SpellTree.define("attack/divine lance", {
	g.edge(1, "Keen Lance"), g.heal(2, "Warm Lance"), g.thrift(3, "Thrifty Lance"),
	g.devotion(4, "Devout Lance"), g.fellowship(5, "Lance of the Host"), g.shred(6, "Searing Light", 2),

	branch("A", 7, "dawnedge", "sword", "Sharper Dawn", "The lance deals 10% more damage.", "A lanca causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "dawnheal", "drop", "Warmer Dawn", "The lance heals 10% more.", "A lanca cura 10% a mais.", function(t) heals(t, 1.1) end),
	branch("A", 9, "spear", "star", "Spear of Dawn", "The lance deals 20% more damage and heals 20% more.", "A lanca causa 20% a mais de dano e cura 20% a mais.",
		function(t) mult(t, 1.2) heals(t, 1.2) end, true),

	branch("B", 10, "hastelong", "wing", "Longer Guidance", "The haste lasts 2 seconds longer.", "O haste dura 2 segundos a mais.", function(t) t.haste = {duration = t.haste.duration + 2000} end),
	branch("B", 11, "guideheal", "drop", "Warmer Guidance", "The lance heals 10% more.", "A lanca cura 10% a mais.", function(t) heals(t, 1.1) end),
	branch("B", 12, "guidingstar", "star", "Guiding Star", "The haste lasts 3 seconds longer and the lance heals 20% more.", "O haste dura 3 segundos a mais e a lanca cura 20% a mais.",
		function(t) t.haste = {duration = t.haste.duration + 3000} heals(t, 1.2) end, true)
}, {icon = "sword"})

-- --- 3. Holy Nova ------------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Nova (healing, wide), glyph B Echoing Nova (echo)
SpellTree.define("attack/holy nova", {
	g.edge(1, "Bright Nova"), g.heal(2, "Warm Nova"), g.siphon(3, "Nova Sip"),
	g.devotion(4, "Devout Nova"), g.fellowship(5, "Choir Nova"), g.stun(6, "Dazzling Nova"),

	branch("A", 7, "novaheal", "drop", "Warmer Nova", "The nova heals 10% more.", "A nova cura 10% a mais.", function(t) heals(t, 1.1) end),
	branch("A", 8, "novadamage", "sword", "Brighter Nova", "The nova deals 10% more damage.", "A nova causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "sunburst", "star", "Sunburst", "The nova deals 20% more damage and heals 20% more.", "A nova causa 20% a mais de dano e cura 20% a mais.",
		function(t) mult(t, 1.2) heals(t, 1.2) end, true),

	branch("B", 10, "echomore", "burst", "Stronger Echo", "The second pulse has 15% more of the damage and healing.", "O segundo pulso tem 15% a mais do dano e da cura.",
		function(t) t.echo = {delay = t.echo.delay, share = t.echo.share + 0.15} end),
	branch("B", 11, "echofast", "wing", "Quicker Echo", "The second pulse comes 0.3 second earlier.", "O segundo pulso vem 0,3 segundo antes.",
		function(t) t.echo = {delay = t.echo.delay - 300, share = t.echo.share} end),
	branch("B", 12, "resounding", "star", "Resounding Nova", "The second pulse has 30% more of the damage and healing and comes 0.3 second earlier.", "O segundo pulso tem 30% a mais do dano e da cura e vem 0,3 segundo antes.",
		function(t) t.echo = {delay = t.echo.delay - 300, share = t.echo.share + 0.3} end, true)
}, {icon = "burst"})

-- --- 4. Rain of Light -----------------------------------------------------------------------------------------------------------------------
-- glyph A Downpour (longer), glyph B Rain of Mana (mana)
SpellTree.define("attack/rain of light", {
	g.edge(1, "Bright Rain"), g.heal(2, "Warm Rain"), g.siphon(3, "Rain Sip"),
	g.devotion(4, "Devout Rain"), g.fellowship(5, "Congregation"), g.partyMana(6, "Spiritual Flow", 2),

	branch("A", 7, "moreticks", "wing", "Longer Rain", "The rain lasts 2 pulses longer.", "A chuva dura 2 pulsos a mais.", function(t) t.longer = {ticks = t.longer.ticks + 2, share = t.longer.share} end),
	branch("A", 8, "moreshare", "burst", "Heavier Rain", "Each pulse deals 10% more of the damage and healing.", "Cada pulso causa 10% a mais do dano e da cura.",
		function(t) t.longer = {ticks = t.longer.ticks, share = t.longer.share + 0.1} end),
	branch("A", 9, "torrential", "star", "Torrential Rain", "The rain lasts 3 pulses longer and each pulse deals 10% more.", "A chuva dura 3 pulsos a mais e cada pulso causa 10% a mais.",
		function(t) t.longer = {ticks = t.longer.ticks + 3, share = t.longer.share + 0.1} end, true),

	branch("B", 10, "manamore", "star", "Richer Rain", "You recover 1% more of your maximum mana per pulse.", "Voce recupera 1% a mais da sua mana maxima por pulso.", function(t) t.mana = {percent = t.mana.percent + 1} end),
	branch("B", 11, "graceheal", "drop", "Gentle Rain", "You and your party recover 4% of their health when you cast it.", "Voce e sua party recuperam 4% da vida ao usar a magia.", function(t) add(t, "partyMend", 4) end),
	branch("B", 12, "raingrace", "star", "Rain of Grace", "You recover 2% more of your maximum mana per pulse and your party recovers 5% of their health.", "Voce recupera 2% a mais da sua mana maxima por pulso e sua party recupera 5% da vida.",
		function(t) t.mana = {percent = t.mana.percent + 2} add(t, "partyMend", 5) end, true)
}, {icon = "drop"})

-- --- 5. Celestial Hammer --------------------------------------------------------------------------------------------------------------------
-- glyph A Cleaving Hammer (cleave), glyph B Heavy Hand (damage, stun)
SpellTree.define("attack/celestial hammer", {
	g.edge(1, "Heavy Hammer"), g.shred(2, "Blinding Hammer", 1), g.thrift(3, "Thrifty Hammer"),
	g.devotion(4, "Devout Hammer"), g.fellowship(5, "Hammer of the Host"), g.slain(6, "Judge's Spoils"),

	branch("A", 7, "cleavemore", "burst", "Wider Swing", "The hammer deals 20% more of the damage around the target.", "O martelo causa 20% a mais do dano ao redor do alvo.",
		function(t) t.cleave = {share = t.cleave.share + 0.2} end),
	branch("A", 8, "cleaveshred", "crack", "Searing Swing", "The monsters hit lose 8% holy resistance for 6 seconds.", "Os monstros atingidos perdem 8% de resistencia sagrada por 6 segundos.", function(t) shred(t, 8, 6) end),
	branch("A", 9, "heavens", "star", "Hammer of the Heavens", "The hammer deals 40% more of the damage around the target and 15% more damage.", "O martelo causa 40% a mais do dano ao redor do alvo e 15% a mais de dano.",
		function(t) t.cleave = {share = t.cleave.share + 0.4} mult(t, 1.15) end, true),

	branch("B", 10, "stunmore", "push", "Longer Stun", "The stun lasts 1 second longer.", "O stun dura 1 segundo a mais.", function(t) t.stun = {duration = t.stun.duration + 1000} end),
	branch("B", 11, "handmore", "sword", "Heavier Hand", "The hammer deals 10% more damage.", "O martelo causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "verdict", "star", "Crushing Verdict", "The stun lasts 2 seconds longer and the hammer deals 20% more damage.", "O stun dura 2 segundos a mais e o martelo causa 20% a mais de dano.",
		function(t) t.stun = {duration = t.stun.duration + 2000} mult(t, 1.2) end, true)
}, {icon = "push"})

-- --- 6. Judgment ------------------------------------------------------------------------------------------------------------------------------
-- glyph A Swift Verdict (delay), glyph B Mass Verdict (mass)
SpellTree.define("attack/judgment", {
	g.edge(1, "Heavy Verdict"), g.shred(2, "Marked Sinner", 1), g.siphon(3, "Verdict Sip"),
	g.devotion(4, "Devout Judge"), g.fellowship(5, "Tribunal"), g.slain(6, "Executioner's Due"),

	branch("A", 7, "quicker", "wing", "Quicker Verdict", "The sentence falls 0.15 second earlier.", "A sentenca cai 0,15 segundo antes.", function(t) t.delay = t.delay - 150 end),
	branch("A", 8, "verdictedge", "sword", "Heavier Verdict", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "instant", "star", "Instant Verdict", "The sentence falls after 0.3 second and deals 15% more damage.", "A sentenca cai depois de 0,3 segundo e causa 15% a mais de dano.",
		function(t) t.delay = 300 mult(t, 1.15) end, true),

	branch("B", 10, "massmore", "burst", "Harder Mass", "The others take 20% more of the damage.", "Os outros recebem 20% a mais do dano.", function(t) t.mass = {radius = t.mass.radius, share = t.mass.share + 0.2} end),
	branch("B", 11, "masswide", "spread", "Wider Mass", "The sentence reaches 1 sqm further.", "A sentenca alcanca 1 sqm a mais.", function(t) t.mass = {radius = t.mass.radius + 1, share = t.mass.share} end),
	branch("B", 12, "execution", "star", "Mass Execution", "The others take 40% more of the damage and the sentence reaches 1 sqm further.", "Os outros recebem 40% a mais do dano e a sentenca alcanca 1 sqm a mais.",
		function(t) t.mass = {radius = t.mass.radius + 1, share = t.mass.share + 0.4} end, true)
}, {icon = "skull"})

-- --- 7. Pillar of Light -----------------------------------------------------------------------------------------------------------------------
-- glyph A Enduring Pillar (pulses), glyph B Pillar of Mercy (mercy)
SpellTree.define("attack/pillar of light", {
	g.edge(1, "Bright Pillar"), g.heal(2, "Warm Pillar"), g.slow(3, "Binding Light", 0.3, 2),
	g.devotion(4, "Devout Pillar"), g.fellowship(5, "Pillar of the Host"), g.partyWard(6, "Pillar Ward", 10, 6),

	branch("A", 7, "morepulses", "wing", "Longer Pillar", "The circle lasts 2 pulses longer.", "O circulo dura 2 pulsos a mais.", function(t) t.pulses = t.pulses + 2 end),
	branch("A", 8, "pillaredge", "sword", "Brighter Pillar", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "endless", "star", "Endless Pillar", "The circle lasts 4 pulses longer and deals 15% more damage.", "O circulo dura 4 pulsos a mais e causa 15% a mais de dano.",
		function(t) t.pulses = t.pulses + 4 mult(t, 1.15) end, true),

	branch("B", 10, "mercyheal", "drop", "Fuller Mercy", "The healing of the circle is 50% bigger.", "A cura do circulo e 50% maior.", function(t) t.mercy = {heal = t.mercy.heal + 0.5, ward = t.mercy.ward} end),
	branch("B", 11, "mercyward", "shield", "Thicker Mercy", "The players inside take 5% less damage more.", "Os jogadores dentro recebem 5% menos dano a mais.", function(t) t.mercy = {heal = t.mercy.heal, ward = t.mercy.ward + 5} end),
	branch("B", 12, "sanctuary", "star", "Sanctuary Pillar", "The healing of the circle is 100% bigger and the players inside take 10% less damage more.", "A cura do circulo e 100% maior e os jogadores dentro recebem 10% menos dano a mais.",
		function(t) t.mercy = {heal = t.mercy.heal + 1, ward = t.mercy.ward + 10} end, true)
}, {icon = "meteor"})

-- --- 8. Sacred Wave --------------------------------------------------------------------------------------------------------------------------
-- glyph A Shattering Wave (resist), glyph B Slowing Light (paralyze)
SpellTree.define("attack/sacred wave", {
	g.edge(1, "Great Wave"), g.thrift(2, "Thrifty Wave"), g.smite(3, "Wave of Mercy"),
	g.devotion(4, "Devout Wave"), g.fellowship(5, "Wave of the Host"), g.stun(6, "Blinding Wave"),

	branch("A", 7, "resistmore", "crack", "Deeper Shattering", "The monsters lose 8% more holy resistance.", "Os monstros perdem 8% a mais de resistencia sagrada.",
		function(t) t.resist = {percent = t.resist.percent + 8, duration = t.resist.duration} end),
	branch("A", 8, "resistlong", "wing", "Lasting Shattering", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent, duration = t.resist.duration + 4000} end),
	branch("A", 9, "shatterlight", "star", "Shattering Light", "The monsters lose 12% more resistance for 4 seconds longer.", "Os monstros perdem 12% a mais de resistencia por 4 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent + 12, duration = t.resist.duration + 4000} end, true),

	branch("B", 10, "slowmore", "crack", "Deeper Slow", "The slow is 20% stronger.", "A lentidao e 20% mais forte.", function(t) t.paralyze = {percent = math.min(0.9, t.paralyze.percent + 0.2), duration = t.paralyze.duration} end),
	branch("B", 11, "slowlong", "wing", "Lasting Slow", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.", function(t) t.paralyze = {percent = t.paralyze.percent, duration = t.paralyze.duration + 2000} end),
	branch("B", 12, "blinding", "star", "Blinding Light", "The slow is 30% stronger and each enemy has a 25% chance to be stopped for 1 second.", "A lentidao e 30% mais forte e cada inimigo tem 25% de chance de ficar parado por 1 segundo.",
		function(t) t.paralyze = {percent = math.min(0.9, t.paralyze.percent + 0.3), duration = t.paralyze.duration} stun(t, 25, 1000) end, true)
}, {icon = "spread"})

-- --- 9. Divine Tempest -----------------------------------------------------------------------------------------------------------------------
-- glyph A Steady Footing (slow), glyph B Tempest of Grace (grace)
SpellTree.define("attack/divine tempest", {
	g.edge(1, "Great Tempest"), g.thrift(2, "Thrifty Tempest"), g.smite(3, "Tempest of Mercy"),
	g.devotion(4, "Devout Tempest"), g.fellowship(5, "Host of the Storm"), g.aegis(6, "Storm Aegis", 10, 8),

	branch("A", 7, "steadier", "shield", "Steadier Footing", "You are 15% less slowed during the tempest.", "Voce fica 15% menos lento durante a tempestade.", function(t) t.slow = math.max(0.1, t.slow - 0.15) end),
	branch("A", 8, "tempestedge", "sword", "Brighter Tempest", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "unshaken", "star", "Unshaken", "You are only 20% slower and the tempest deals 15% more damage.", "Voce fica so 20% mais lento e a tempestade causa 15% a mais de dano.",
		function(t) t.slow = 0.2 mult(t, 1.15) end, true),

	branch("B", 10, "gracemore", "drop", "Richer Grace", "The tempest heals 2% more of its damage each second.", "A tempestade cura 2% a mais do dano dela a cada segundo.",
		function(t) t.grace = {percent = t.grace.percent + 2, ticks = t.grace.ticks, interval = t.grace.interval, radius = t.grace.radius} end),
	branch("B", 11, "gracelong", "wing", "Lasting Grace", "The healing lasts 2 seconds longer.", "A cura dura 2 segundos a mais.",
		function(t) t.grace = {percent = t.grace.percent, ticks = t.grace.ticks + 2, interval = t.grace.interval, radius = t.grace.radius} end),
	branch("B", 12, "mercy", "star", "Tempest of Mercy", "The tempest heals 4% more of its damage each second and reaches 2 sqm further.", "A tempestade cura 4% a mais do dano dela a cada segundo e alcanca 2 sqm a mais.",
		function(t) t.grace = {percent = t.grace.percent + 4, ticks = t.grace.ticks, interval = t.grace.interval, radius = t.grace.radius + 2} end, true)
}, {icon = "bolt"})

-- =============================================================== HEALING =======================================================================

-- --- 10. Soothing Touch -------------------------------------------------------------------------------------------------------------------
-- glyph A Twin Souls (twin), glyph B Absolving Touch (cleanse, ward)
SpellTree.define("healing/soothing touch", {
	g.heal(1, "Deeper Touch"), g.thrift(2, "Thrifty Touch"), g.faithGain(3, "Fervent Touch"),
	g.devotion(4, "Devout Touch"), g.fellowship(5, "Touch of the Host"), g.partyMend(6, "Echo of Mercy", 5),

	branch("A", 7, "twinmore", "drop", "Stronger Twin", "You recover 25% more of the healing.", "Voce recupera 25% a mais da cura.", function(t) t.twin = {percent = t.twin.percent + 25} end),
	branch("A", 8, "twinheal", "drop", "Deeper Souls", "The spell heals 10% more.", "A magia cura 10% a mais.", function(t) heals(t, 1.1) end),
	branch("A", 9, "sharedsouls", "star", "Shared Souls", "You recover 50% more of the healing and the spell heals 15% more.", "Voce recupera 50% a mais da cura e a magia cura 15% a mais.",
		function(t) t.twin = {percent = t.twin.percent + 50} heals(t, 1.15) end, true),

	branch("B", 10, "wardmore", "shield", "Thicker Absolution", "The target takes 10% less damage more.", "O alvo recebe 10% menos dano a mais.", function(t) t.ward = {percent = t.ward.percent + 10, duration = t.ward.duration} end),
	branch("B", 11, "wardlong", "wing", "Lasting Absolution", "The protection lasts 3 seconds longer.", "A protecao dura 3 segundos a mais.", function(t) t.ward = {percent = t.ward.percent, duration = t.ward.duration + 3000} end),
	branch("B", 12, "absolution", "star", "Absolution", "The target takes 15% less damage more for 4 seconds longer.", "O alvo recebe 15% menos dano a mais por 4 segundos a mais.",
		function(t) t.ward = {percent = t.ward.percent + 15, duration = t.ward.duration + 4000} end, true)
}, {icon = "drop"})

-- --- 11. Group Blessing ----------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Blessing (healing, radius), glyph B Blessing of Renewal (regen)
SpellTree.define("healing/group blessing", {
	g.heal(1, "Fuller Blessing"), g.thrift(2, "Thrifty Blessing"), g.faithGain(3, "Fervent Blessing"),
	g.devotion(4, "Devout Blessing"), g.fellowship(5, "Blessing of the Host"), g.partyWard(6, "Blessed Ward", 10, 6),

	branch("A", 7, "radiusmore", "spread", "Wider Circle", "The blessing reaches 1 sqm further.", "A bencao alcanca 1 sqm a mais.", function(t) t.radius = t.radius + 1 end),
	branch("A", 8, "blessheal", "drop", "Fuller Circle", "The blessing heals 10% more.", "A bencao cura 10% a mais.", function(t) heals(t, 1.1) end),
	branch("A", 9, "multitudes", "star", "Blessing of Multitudes", "The blessing reaches 2 sqm further and heals 20% more.", "A bencao alcanca 2 sqm a mais e cura 20% a mais.",
		function(t) t.radius = t.radius + 2 heals(t, 1.2) end, true),

	branch("B", 10, "regenmore", "drop", "Richer Renewal", "The healing over time is 0.5% stronger every second.", "A cura ao longo do tempo e 0,5% mais forte por segundo.",
		function(t) t.regen = {percent = t.regen.percent + 0.5, ticks = t.regen.ticks, interval = t.regen.interval} end),
	branch("B", 11, "regenlong", "wing", "Lasting Renewal", "The healing over time lasts 4 seconds longer.", "A cura ao longo do tempo dura 4 segundos a mais.",
		function(t) t.regen = {percent = t.regen.percent, ticks = t.regen.ticks + 4, interval = t.regen.interval} end),
	branch("B", 12, "eternalrenewal", "star", "Eternal Renewal", "The healing over time is 1% stronger every second and lasts 4 seconds longer.", "A cura ao longo do tempo e 1% mais forte por segundo e dura 4 segundos a mais.",
		function(t) t.regen = {percent = t.regen.percent + 1, ticks = t.regen.ticks + 4, interval = t.regen.interval} end, true)
}, {icon = "spread"})

-- --- 12. Purify ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Purification (damage, radius, cleanse), glyph B Warding Purification (immune)
SpellTree.define("healing/purify", {
	g.edge(1, "Cleansing Fire"), g.thrift(2, "Thrifty Purify"), g.smite(3, "Purge of Mercy"),
	g.devotion(4, "Devout Purify"), g.fellowship(5, "Purify the Host"), g.partyWard(6, "Pure Ward", 10, 6),

	branch("A", 7, "purgedamage", "sword", "Purging Fire", "The spell deals 15% more damage.", "A magia causa 15% a mais de dano.", function(t) mult(t, 1.15) end),
	branch("A", 8, "purgeshred", "crack", "Searing Purge", "The monsters hit lose 8% holy resistance for 6 seconds.", "Os monstros atingidos perdem 8% de resistencia sagrada por 6 segundos.", function(t) shred(t, 8, 6) end),
	branch("A", 9, "purging", "star", "Purging Light", "The spell deals 30% more damage and each enemy has a 20% chance to be stopped for 1 second.", "A magia causa 30% a mais de dano e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) mult(t, 1.3) stun(t, 20, 1000) end, true),

	branch("B", 10, "immunemore", "shield", "Longer Ward", "The protection lasts 3 seconds longer.", "A protecao dura 3 segundos a mais.", function(t) t.immune = {duration = t.immune.duration + 3000} end),
	branch("B", 11, "immuneheal", "drop", "Cleansing Mercy", "You and your party recover 5% of their health when you cast it.", "Voce e sua party recuperam 5% da vida ao usar a magia.", function(t) add(t, "partyMend", 5) end),
	branch("B", 12, "aegispurity", "star", "Aegis of Purity", "The protection lasts 4 seconds longer and you and your party take 10% less damage for 6 seconds.", "A protecao dura 4 segundos a mais e voce e sua party recebem 10% menos dano por 6 segundos.",
		function(t) t.immune = {duration = t.immune.duration + 4000} partyWard(t, 10, 6) end, true)
}, {icon = "shield"})

-- --- 13. Final Prayer -------------------------------------------------------------------------------------------------------------------------
-- glyph A Endless Prayer (ticks), glyph B Prayer of Salvation (salvation)
SpellTree.define("healing/final prayer", {
	g.edge(1, "Fiery Prayer"), g.heal(2, "Warm Prayer"), g.thrift(3, "Thrifty Prayer"),
	g.devotion(4, "Devout Prayer"), g.fellowship(5, "Prayer of the Host"), g.partyWard(6, "Prayer Ward", 10, 6),

	branch("A", 7, "tickmore", "wing", "Longer Litany", "The prayer lasts 1 pulse longer.", "A prece dura 1 pulso a mais.", function(t) t.ticks = t.ticks + 1 end),
	branch("A", 8, "tickheal", "drop", "Warmer Litany", "The prayer heals 10% more.", "A prece cura 10% a mais.", function(t) heals(t, 1.1) end),
	branch("A", 9, "endlesslitany", "star", "Endless Litany", "The prayer lasts 2 pulses longer and heals 15% more.", "A prece dura 2 pulsos a mais e cura 15% a mais.",
		function(t) t.ticks = t.ticks + 2 heals(t, 1.15) end, true),

	branch("B", 10, "thresholdmore", "skull", "Wider Salvation", "Players below 45% health get the extra healing.", "Jogadores abaixo de 45% de vida recebem a cura extra.",
		function(t) t.salvation = {threshold = t.salvation.threshold + 10, bonus = t.salvation.bonus} end),
	branch("B", 11, "bonusmore", "drop", "Deeper Salvation", "The extra healing is 50% bigger.", "A cura extra e 50% maior.", function(t) t.salvation = {threshold = t.salvation.threshold, bonus = t.salvation.bonus + 50} end),
	branch("B", 12, "lastrites", "star", "Last Rites", "Players below 50% health get the extra healing, which is 100% bigger.", "Jogadores abaixo de 50% de vida recebem a cura extra, que e 100% maior.",
		function(t) t.salvation = {threshold = t.salvation.threshold + 15, bonus = t.salvation.bonus + 100} end, true)
}, {icon = "star"})

-- =============================================================== SUPPORT =======================================================================

-- --- 14. Shield of Faith --------------------------------------------------------------------------------------------------------------------
-- glyph A Reinforced Faith (reinforced), glyph B Burst of Faith (burst)
SpellTree.define("support/shield of faith", {
	g.heal(1, "Deeper Shield"), g.thrift(2, "Thrifty Shield"), g.faithGain(3, "Fervent Shield"),
	g.partyWard(4, "Shared Shield", 8, 6), g.partyMend(5, "Shield of Mercy", 5), g.aegis(6, "Faith Aegis", 10, 6),

	branch("A", 7, "shieldlong", "wing", "Longer Shield", "The shield lasts 2 seconds longer.", "O escudo dura 2 segundos a mais.",
		function(t) t.reinforced = {duration = t.reinforced.duration + 2000, armor = t.reinforced.armor, defense = t.reinforced.defense} end),
	branch("A", 8, "shieldarmor", "shield", "Thicker Shield", "+4 armor and +3 defense.", "+4 de armor e +3 de defense.",
		function(t) t.reinforced = {duration = t.reinforced.duration, armor = t.reinforced.armor + 4, defense = t.reinforced.defense + 3} end),
	branch("A", 9, "bastion", "star", "Bastion of Faith", "The shield lasts 4 seconds longer and gives +6 armor and +5 defense more.", "O escudo dura 4 segundos a mais e da +6 de armor e +5 de defense a mais.",
		function(t) t.reinforced = {duration = t.reinforced.duration + 4000, armor = t.reinforced.armor + 6, defense = t.reinforced.defense + 5} end, true),

	branch("B", 10, "burstmore", "burst", "Brighter Burst", "The burst has 20% more of the heal.", "A explosao tem 20% a mais da cura.", function(t) t.burst = {radius = t.burst.radius, share = t.burst.share + 0.2} end),
	branch("B", 11, "burstheal", "drop", "Warmer Burst", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 12, "detonation", "star", "Holy Detonation", "The burst has 40% more of the heal and the heal is 10% bigger.", "A explosao tem 40% a mais da cura e a cura e 10% maior.",
		function(t) t.burst = {radius = t.burst.radius, share = t.burst.share + 0.4} heals(t, 1.1) end, true)
}, {icon = "shield"})

-- --- 15. Holy Fury --------------------------------------------------------------------------------------------------------------------------
-- glyph A Righteous Fury (critical), glyph B Shared Fury (share)
SpellTree.define("support/holy fury", {
	g.lengthen(1, "Lasting Fury"), g.thrift(2, "Thrifty Fury"), g.faithGain(3, "Fervent Fury"),
	g.aegis(4, "Fury Aegis", 10, 8), g.partyMend(5, "Fury of Mercy", 5), g.partyHaste(6, "Rushing Fury", 3),

	branch("A", 7, "critmore", "burst", "Keener Fury", "+5% critical chance more.", "+5% de critico a mais.", function(t) t.critical = t.critical + 5 end),
	branch("A", 8, "critlong", "wing", "Lasting Wrath", "The fury lasts 25% longer.", "A furia dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "wrath", "star", "Righteous Wrath", "+10% critical chance more and the fury lasts 25% longer.", "+10% de critico a mais e a furia dura 25% mais.",
		function(t) t.critical = t.critical + 10 lengthen(t) end, true),

	branch("B", 10, "shareamp", "sword", "Fiercer Share", "The party gets 5% more holy damage.", "A party recebe 5% a mais de dano sagrado.", function(t) t.share = {radius = t.share.radius, amp = t.share.amp + 5} end),
	branch("B", 11, "sharewide", "spread", "Wider Share", "The fury reaches the party 2 sqm further.", "A furia alcanca a party 2 sqm a mais.", function(t) t.share = {radius = t.share.radius + 2, amp = t.share.amp} end),
	branch("B", 12, "host", "star", "Fury of the Host", "The party gets 10% more holy damage and the fury reaches them 2 sqm further.", "A party recebe 10% a mais de dano sagrado e a furia os alcanca 2 sqm a mais.",
		function(t) t.share = {radius = t.share.radius + 2, amp = t.share.amp + 10} end, true)
}, {icon = "flame"})

-- --- 16. Divine Grace --------------------------------------------------------------------------------------------------------------------------
-- glyph A Radiant Grace (buff), glyph B Graceful Flow (buff, mana)
SpellTree.define("support/divine grace", {
	g.lengthen(1, "Lasting Grace"), g.thrift(2, "Thrifty Grace"), g.faithGain(3, "Fervent Grace"),
	g.partyMend(4, "Grace of Mercy", 5), g.partyWard(5, "Warding Grace", 10, 8), g.partyHaste(6, "Rushing Grace", 3),

	branch("A", 7, "gracelonger", "wing", "Longer Radiance", "The grace lasts 25% longer.", "A graca dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 8, "gracemana", "star", "Radiant Flow", "You and your party recover 3% of their maximum mana when you cast it.", "Voce e sua party recuperam 3% da mana maxima ao usar a magia.", function(t) add(t, "partyMana", 3) end),
	branch("A", 9, "blessing", "star", "Radiant Blessing", "The grace lasts 25% longer and you and your party recover 5% of their maximum mana.", "A graca dura 25% mais e voce e sua party recuperam 5% da mana maxima.",
		function(t) lengthen(t) add(t, "partyMana", 5) end, true),

	branch("B", 10, "flowmore", "star", "Deeper Flow", "The grace restores 3% more of the maximum mana.", "A graca restaura 3% a mais da mana maxima.", function(t) t.mana = t.mana + 3 end),
	branch("B", 11, "flowlong", "wing", "Lasting Flow", "The grace lasts 25% longer.", "A graca dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "overflowing", "star", "Overflowing Grace", "The grace restores 7% more of the maximum mana and lasts 25% longer.", "A graca restaura 7% a mais da mana maxima e dura 25% mais.",
		function(t) t.mana = t.mana + 7 lengthen(t) end, true)
}, {icon = "star"})

-- --- 17. Wall of Light ------------------------------------------------------------------------------------------------------------------------
-- glyph A Reinforced Wall (buff), glyph B Wall of Reflection (ward)
SpellTree.define("support/wall of light", {
	g.lengthen(1, "Lasting Wall"), g.thrift(2, "Thrifty Wall"), g.faithGain(3, "Fervent Wall"),
	g.partyMend(4, "Wall of Mercy", 5), g.partyHaste(5, "Rushing Wall", 3), g.partyMana(6, "Wall of Spirit", 2),

	branch("A", 7, "walllong", "wing", "Longer Wall", "The wall lasts 25% longer.", "A parede dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 8, "wallward", "shield", "Warding Wall", "You and your party take 8% less damage for 6 seconds.", "Voce e sua party recebem 8% menos dano por 6 segundos.", function(t) partyWard(t, 8, 6) end),
	branch("A", 9, "citadel", "star", "Citadel of Light", "The wall lasts 25% longer and you and your party take 10% less damage for 8 seconds.", "A parede dura 25% mais e voce e sua party recebem 10% menos dano por 8 segundos.",
		function(t) lengthen(t) partyWard(t, 10, 8) end, true),

	branch("B", 10, "reflectmore", "shield", "Thicker Reflection", "The reflection blocks 8% more damage.", "A reflexao bloqueia 8% a mais de dano.", function(t) t.ward = {percent = t.ward.percent + 8, duration = t.ward.duration} end),
	branch("B", 11, "reflectlong", "wing", "Lasting Reflection", "The reflection lasts 5 seconds longer.", "A reflexao dura 5 segundos a mais.", function(t) t.ward = {percent = t.ward.percent, duration = t.ward.duration + 5000} end),
	branch("B", 12, "mirror", "star", "Mirror of Light", "The reflection blocks 12% more damage and lasts 5 seconds longer.", "A reflexao bloqueia 12% a mais de dano e dura 5 segundos a mais.",
		function(t) t.ward = {percent = t.ward.percent + 12, duration = t.ward.duration + 5000} end, true)
}, {icon = "shield"})

-- --- 18. Divine Vitality ------------------------------------------------------------------------------------------------------------------------
-- glyph A Greater Vitality (buff), glyph B Instant Reprieve (heal)
SpellTree.define("support/divine vitality", {
	g.lengthen(1, "Lasting Vitality"), g.thrift(2, "Thrifty Vitality"), g.faithGain(3, "Fervent Vitality"),
	g.partyMend(4, "Vitality of Mercy", 5), g.partyWard(5, "Warding Vitality", 10, 8), g.partyHaste(6, "Rushing Vitality", 3),

	branch("A", 7, "vitlong", "wing", "Longer Vigor", "The vitality lasts 25% longer.", "A vitalidade dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 8, "vitmend", "drop", "Vigorous Mercy", "You and your party recover 5% of their health when you cast it.", "Voce e sua party recuperam 5% da vida ao usar a magia.", function(t) add(t, "partyMend", 5) end),
	branch("A", 9, "titan", "star", "Titan's Vigor", "The vitality lasts 25% longer and you and your party recover 8% of their health.", "A vitalidade dura 25% mais e voce e sua party recuperam 8% da vida.",
		function(t) lengthen(t) add(t, "partyMend", 8) end, true),

	branch("B", 10, "reprievemore", "drop", "Deeper Reprieve", "Everyone recovers 10% more of the maximum health at once.", "Todos recuperam 10% a mais da vida maxima na hora.", function(t) t.heal = t.heal + 10 end),
	branch("B", 11, "reprievelong", "wing", "Lasting Reprieve", "The vitality lasts 25% longer.", "A vitalidade dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "salvation", "star", "Instant Salvation", "Everyone recovers 20% more of the maximum health at once and 3% of the maximum mana.", "Todos recuperam 20% a mais da vida maxima na hora e 3% da mana maxima.",
		function(t) t.heal = t.heal + 20 add(t, "partyMana", 3) end, true)
}, {icon = "drop"})

-- --- 19. Radiant Strikes -----------------------------------------------------------------------------------------------------------------------
-- glyph A Piercing Radiance (buff), glyph B Lasting Radiance (buff, radius)
SpellTree.define("support/radiant strikes", {
	g.lengthen(1, "Lasting Strikes"), g.thrift(2, "Thrifty Strikes"), g.faithGain(3, "Fervent Strikes"),
	g.partyWard(4, "Warding Strikes", 10, 8), g.partyHaste(5, "Rushing Strikes", 3), g.partyMend(6, "Strikes of Mercy", 5),

	branch("A", 7, "pierceslong", "wing", "Longer Radiance", "The strikes last 25% longer.", "Os golpes duram 25% mais.", function(t) lengthen(t) end),
	branch("A", 8, "pierceshaste", "wing", "Swift Radiance", "You and your party gain haste for 3 seconds.", "Voce e sua party ganham haste por 3 segundos.", function(t) t.partyHaste = math.max(t.partyHaste or 0, 3000) end),
	branch("A", 9, "dawnblade", "star", "Blade of Dawn", "The strikes last 25% longer and you and your party take 10% less damage for 6 seconds.", "Os golpes duram 25% mais e voce e sua party recebem 10% menos dano por 6 segundos.",
		function(t) lengthen(t) partyWard(t, 10, 6) end, true),

	branch("B", 10, "radiusmore", "spread", "Wider Radiance", "The party gets it 3 sqm further.", "A party recebe a 3 sqm a mais.", function(t) t.radius = t.radius + 3 end),
	branch("B", 11, "radiancelong", "wing", "Lasting Radiance", "The strikes last 25% longer.", "Os golpes duram 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "eternal", "star", "Eternal Radiance", "The party gets it 5 sqm further and the strikes last 25% longer.", "A party recebe a 5 sqm a mais e os golpes duram 25% mais.",
		function(t) t.radius = t.radius + 5 lengthen(t) end, true)
}, {icon = "sword"})
