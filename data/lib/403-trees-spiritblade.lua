-- Skill trees of the 11 Spiritblade spells (keys "spiritblade/spirit slash" ... "spiritblade/shatter"; the Soulsworn shares them; Bind Blade, Soulbind and Spectral Legion have no glyphs, so no
-- trees). Same layout as the others:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Spiritblade different: the BLADES (how many, how fast they come back, how hard their strikes are, the ones that Sheathe and Shatter spend), SPIRIT SURGE, the
-- CONSECRATION (holy blades) and the sword. The nodes write the GENERIC fields described in data/lib/403-spiritblade.lua; the scripts call Spiritblade.cast / Spiritblade.afterHit.
-- Dynamic nodes (Glyphs.multiplier is extended below, for the kind "damage"):
--   bladestorm = {percent}   +percent% for each blade you have
--   surgeBurn = {percent}    +percent% while Spirit Surge lasts
--   holyFury = {percent}     +percent% while the blades are Consecrated
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "healing", "bladestorm", "surgeBurn", "holyFury", "breaker", "bladeBoost", "bladeGain", "bladeKeep", "quickRegen", "thrift", "selfMend", "purge",
	"aegis", "rush", "lengthen", "slowAll", "stunAll", "shred", "manaHit", "sede", "slain", "guardPlus", "guardLong", "holyPlus", "surgePlus",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"echo", "burst", "seeking", "return_", "long", "heavy", "wide", "shock", "lasting", "radiant", "deep", "quick", "finish", "frenzy", "grand", "mend"}) do
	SpellTree.knownFields[name] = true
end

local bladeKeys = {}
for _, key in ipairs({"spirit slash", "blade volley", "orbit guard", "spirit lance", "cleaving arc", "blade dance", "consecrate", "sheathe", "piercing flurry", "spirit surge", "shatter"}) do
	bladeKeys["spiritblade/" .. key] = true
end

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(bladeKeys[key] and kind == "damage") then
		local glyph = Glyphs.get(cid, key)
		if(glyph and glyph.bladestorm) then
			value = value * (1 + glyph.bladestorm.percent / 100 * Spiritblade.blades(cid))
		end

		if(glyph and glyph.surgeBurn and Spiritblade.surging(cid)) then
			value = value * (1 + glyph.surgeBurn.percent / 100)
		end

		if(glyph and glyph.holyFury and Spiritblade.holy(cid)) then
			value = value * (1 + glyph.holyFury.percent / 100)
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

local function aegis(t, percent, seconds)
	t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + percent, duration = seconds * 1000}
end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "sword", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.", function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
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
	return node(slot, "slow", "push", name, 1, 15, "The enemies hit are slowed by 20% for 2 seconds (not bosses).", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos (nao vale para bosses).",
		function(t) slowAll(t, 0.2, 2) end)
end

function g.shred(slot, name, tier)
	local percent, seconds = tier == 1 and 8 or 10, tier == 1 and 6 or 8
	return node(slot, "shred", "crack", name, tier, tier == 1 and 15 or 30,
		"The monsters hit lose " .. percent .. "% resistance to the damage type of your blades for " .. seconds .. " seconds.",
		"Os monstros atingidos perdem " .. percent .. "% de resistencia ao tipo de dano das suas laminas por " .. seconds .. " segundos.", function(t) shred(t, percent, seconds) end)
end

-- blades
function g.bladeBoost(slot, name)
	return node(slot, "bladeboost", "sword", name, 1, 15, "The strikes of your blades in the spell deal 15% more damage.", "Os golpes das suas laminas na magia causam 15% a mais de dano.",
		function(t) add(t, "bladeBoost", 15) end)
end

function g.bladeGain(slot, name)
	return node(slot, "bladegain", "burst", name, 2, 30, "A blade comes back at once when you cast it.", "Uma lamina volta na hora ao usar a magia.", function(t) add(t, "bladeGain", 1) end)
end

function g.bladeKeep(slot, name)
	return node(slot, "bladekeep", "star", name, 2, 30, "It leaves 1 blade with you.", "Deixa 1 lamina com voce.", function(t) t.bladeKeep = math.max(t.bladeKeep or 0, 1) end)
end

function g.quickRegen(slot, name)
	return node(slot, "quickregen", "wing", name, 2, 30, "The missing blades come back every 3 seconds instead of every 8.", "As laminas que faltam voltam a cada 3 segundos em vez de a cada 8.",
		function(t) t.quickRegen = true end)
end

-- damage
function g.bladestorm(slot, name)
	return node(slot, "bladestorm", "spread", name, 2, 30, "+3% damage for each blade you have.", "+3% de dano por lamina que voce tiver.", function(t) t.bladestorm = {percent = 3} end)
end

function g.surgeBurn(slot, name)
	return node(slot, "surgeburn", "flame", name, 2, 30, "+8% damage while Spirit Surge lasts.", "+8% de dano enquanto a Investida Espiritual durar.", function(t) t.surgeBurn = {percent = 8} end)
end

function g.holyFury(slot, name)
	return node(slot, "holyfury", "star", name, 2, 30, "+8% damage while your blades are Consecrated.", "+8% de dano enquanto suas laminas estiverem abencoadas.", function(t) t.holyFury = {percent = 8} end)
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

-- --- 1. Spirit Slash (spam spell) -------------------------------------------------------------------------------------------------------------
-- glyph A Echo Slash (echo), glyph B Blade Burst (burst)
SpellTree.define("spiritblade/spirit slash", {
	g.edge(1, "Keen Slash"), g.thrift(2, "Thrifty Slash"), g.bladeBoost(3, "Honed Blades"),
	g.bladestorm(4, "Blade Storm"), g.breaker(5, "Finishing Slash"), g.surgeBurn(6, "Surging Slash"),

	branch("A", 7, "echomore", "burst", "More Echoes", "The chance of the second slash is 15% bigger.", "A chance do segundo golpe e 15% maior.", function(t) t.echo = {chance = t.echo.chance + 15, mult = t.echo.mult} end),
	branch("A", 8, "echohard", "sword", "Harder Echo", "The second slash deals 20% more of the damage.", "O segundo golpe causa 20% a mais do dano.", function(t) t.echo = {chance = t.echo.chance, mult = t.echo.mult + 0.2} end),
	branch("A", 9, "resound", "star", "Resounding Slash", "The chance is 20% bigger and the second slash deals 20% more of the damage.", "A chance e 20% maior e o segundo golpe causa 20% a mais do dano.",
		function(t) t.echo = {chance = t.echo.chance + 20, mult = t.echo.mult + 0.2} end, true),

	branch("B", 10, "burstmore", "sword", "Harder Burst", "Each blade deals 10% more of its damage.", "Cada lamina causa 10% a mais do seu dano.", function(t) t.burst = {mult = t.burst.mult + 0.1} end),
	branch("B", 11, "burstshred", "crack", "Piercing Blades", "The monsters hit lose 8% resistance to the damage type of your blades for 6 seconds.", "Os monstros atingidos perdem 8% de resistencia ao tipo de dano das suas laminas por 6 segundos.",
		function(t) shred(t, 8, 6) end),
	branch("B", 12, "bladeflood", "star", "Flood of Blades", "Each blade deals 15% more of its damage and the slash deals 10% more.", "Cada lamina causa 15% a mais do seu dano e o golpe causa 10% a mais.",
		function(t) t.burst = {mult = t.burst.mult + 0.15} mult(t, 1.1) end, true)
}, {icon = "sword"})

-- --- 2. Blade Volley --------------------------------------------------------------------------------------------------------------------------
-- glyph A Seeking Volley (seeking), glyph B Returning Volley (return_)
SpellTree.define("spiritblade/blade volley", {
	g.edge(1, "Keen Volley"), g.thrift(2, "Thrifty Volley"), g.shred(3, "Piercing Volley", 1),
	g.bladestorm(4, "Blade Storm"), g.breaker(5, "Finishing Volley"), g.bladeGain(6, "Boomerang"),

	branch("A", 7, "seekdmg", "sword", "Heavier Volley", "The volley deals 10% more damage.", "A saraivada causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "seekslow", "push", "Binding Volley", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "hunters", "star", "Hunting Volley", "The volley deals 15% more damage and the target has a 20% chance to be stopped for 1 second.", "A saraivada causa 15% a mais de dano e o alvo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) mult(t, 1.15) stun(t, 20, 1000) end, true),

	branch("B", 10, "retmore", "sword", "Harder Return", "The blades deal 15% more of the damage on the way back.", "As laminas causam 15% a mais do dano na volta.", function(t) t.return_ = {mult = t.return_.mult + 0.15} end),
	branch("B", 11, "retdmg", "burst", "Heavier Volley", "The volley deals 10% more damage.", "A saraivada causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "boomerang", "star", "Boomerang Storm", "The blades deal 20% more of the damage on the way back and the monsters hit lose 10% resistance for 6 seconds.", "As laminas causam 20% a mais do dano na volta e os monstros atingidos perdem 10% de resistencia por 6 segundos.",
		function(t) t.return_ = {mult = t.return_.mult + 0.2} shred(t, 10, 6) end, true)
}, {icon = "burst"})

-- --- 3. Orbit Guard ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Guard (long), glyph B Heavy Guard (heavy)
SpellTree.define("spiritblade/orbit guard", {
	g.thrift(1, "Thrifty Guard"), g.lengthen(2, "Lasting Guard"), g.selfMend(3, "Mending Guard", 4),
	g.bladeGain(4, "Reinforced Orbit"), g.rush(5, "Quickened Orbit"), g.quickRegen(6, "Swift Orbit"),

	branch("A", 7, "longmore", "wing", "Longer Orbit", "The guard lasts 2 seconds longer.", "A guarda dura 2 segundos a mais.", function(t) t.long = {duration = t.long.duration + 2000} end),
	branch("A", 8, "longguard", "shield", "Thicker Orbit", "Each blade gives 1% more protection.", "Cada lamina da 1% a mais de protecao.", function(t) add(t, "guardPlus", 1) end),
	branch("A", 9, "carousel", "star", "Carousel of Swords", "The guard lasts 3 seconds longer and each blade gives 1% more protection.", "A guarda dura 3 segundos a mais e cada lamina da 1% a mais de protecao.",
		function(t) t.long = {duration = t.long.duration + 3000} add(t, "guardPlus", 1) end, true),

	branch("B", 10, "heavymore", "shield", "Heavier Guard", "Each blade gives 1% more protection.", "Cada lamina da 1% a mais de protecao.", function(t) t.heavy = {percent = t.heavy.percent + 1} end),
	branch("B", 11, "heavylong", "wing", "Longer Guard", "The guard lasts 2 seconds longer.", "A guarda dura 2 segundos a mais.", function(t) add(t, "guardLong", 2000) end),
	branch("B", 12, "bastion", "star", "Bastion of Blades", "Each blade gives 2% more protection and you heal 5% of your maximum health when you cast it.", "Cada lamina da 2% a mais de protecao e voce cura 5% da sua vida maxima ao usar a magia.",
		function(t) t.heavy = {percent = t.heavy.percent + 2} add(t, "selfMend", 5) end, true)
}, {icon = "shield"})

-- --- 4. Spirit Lance --------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Lance (long), glyph B Heavy Lance (heavy)
SpellTree.define("spiritblade/spirit lance", {
	g.edge(1, "Keen Lance"), g.thrift(2, "Thrifty Lance"), g.shred(3, "Piercing Lance", 1),
	g.bladestorm(4, "Blade Storm"), g.breaker(5, "Finishing Lance"), g.stun(6, "Stunning Lance"),

	branch("A", 7, "lancelong", "spread", "Longer Lance", "The line is 1 sqm longer.", "A linha tem 1 sqm a mais.", function(t) t.long = {length = t.long.length + 1} end),
	branch("A", 8, "lancedmg", "sword", "Harder Lance", "The lance deals 10% more damage.", "A lanca causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "javelin", "star", "Spirit Javelin", "The line is 1 sqm longer and the lance deals 15% more damage.", "A linha tem 1 sqm a mais e a lanca causa 15% a mais de dano.",
		function(t) t.long = {length = t.long.length + 1} mult(t, 1.15) end, true),

	branch("B", 10, "heavymore", "sword", "Heavier Lance", "The lance deals 10% more damage.", "A lanca causa 10% a mais de dano.", function(t) t.heavy = {mult = t.heavy.mult + 0.1} end),
	branch("B", 11, "heavyslow", "push", "Binding Lance", "The enemies hit are slowed by 25% for 3 seconds.", "Os inimigos atingidos ficam 25% mais lentos por 3 segundos.", function(t) slowAll(t, 0.25, 3) end),
	branch("B", 12, "impale", "star", "Impaling Lance", "The lance deals 15% more damage and each enemy has a 25% chance to be stopped for 1 second.", "A lanca causa 15% a mais de dano e cada inimigo tem 25% de chance de ficar parado por 1 segundo.",
		function(t) t.heavy = {mult = t.heavy.mult + 0.15} stun(t, 25, 1000) end, true)
}, {icon = "sword"})

-- --- 5. Cleaving Arc --------------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Arc (wide), glyph B Shock Arc (shock)
SpellTree.define("spiritblade/cleaving arc", {
	g.edge(1, "Keen Arc"), g.thrift(2, "Thrifty Arc"), g.sede(3, "Arc Siphon"),
	g.bladestorm(4, "Blade Storm"), g.surgeBurn(5, "Surging Arc"), g.stun(6, "Stunning Arc"),

	branch("A", 7, "widedmg", "sword", "Heavier Arc", "The arc deals 10% more damage.", "O arco causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 8, "wideslow", "push", "Binding Arc", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "sweep", "star", "Grand Sweep", "The arc deals 15% more damage and each enemy has a 20% chance to be stopped for 1 second.", "O arco causa 15% a mais de dano e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) mult(t, 1.15) stun(t, 20, 1000) end, true),

	branch("B", 10, "shockdmg", "sword", "Harder Shock", "The arc deals 10% more damage.", "O arco causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 11, "shockshred", "crack", "Piercing Shock", "The monsters hit lose 8% physical resistance for 6 seconds.", "Os monstros atingidos perdem 8% de resistencia fisica por 6 segundos.", function(t) shred(t, 8, 6) end),
	branch("B", 12, "thunderarc", "star", "Thunder Arc", "The arc deals 15% more damage and each enemy has a 25% chance to be stopped for 1 second.", "O arco causa 15% a mais de dano e cada inimigo tem 25% de chance de ficar parado por 1 segundo.",
		function(t) mult(t, 1.15) stun(t, 25, 1000) end, true)
}, {icon = "push"})

-- --- 6. Blade Dance ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Dance (long), glyph B Wide Dance (wide)
SpellTree.define("spiritblade/blade dance", {
	g.edge(1, "Keen Dance"), g.thrift(2, "Thrifty Dance"), g.sede(3, "Dance Siphon"),
	g.bladestorm(4, "Blade Storm"), g.surgeBurn(5, "Surging Dance"), g.shred(6, "Piercing Dance", 2),

	branch("A", 7, "dancelong", "wing", "Longer Dance", "The dance lasts 1 second longer.", "A danca dura 1 segundo a mais.", function(t) t.long = {seconds = t.long.seconds + 1} end),
	branch("A", 8, "dancedmg", "sword", "Harder Dance", "The dance deals 10% more damage.", "A danca causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "waltz", "star", "Endless Waltz", "The dance lasts 2 seconds longer and deals 10% more damage.", "A danca dura 2 segundos a mais e causa 10% a mais de dano.",
		function(t) t.long = {seconds = t.long.seconds + 2} mult(t, 1.1) end, true),

	branch("B", 10, "widedmg", "sword", "Heavier Whirl", "The dance deals 10% more damage.", "A danca causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 11, "wideslow", "push", "Binding Whirl", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("B", 12, "tempest", "star", "Tempest of Blades", "The dance deals 15% more damage and each enemy has a 20% chance to be stopped for 1 second.", "A danca causa 15% a mais de dano e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) mult(t, 1.15) stun(t, 20, 1000) end, true)
}, {icon = "meteor"})

-- --- 7. Consecrate ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Lasting Blessing (lasting), glyph B Radiant Blades (radiant)
SpellTree.define("spiritblade/consecrate", {
	g.thrift(1, "Thrifty Blessing"), g.lengthen(2, "Lasting Light"), g.selfMend(3, "Mending Light", 4),
	g.aegis(4, "Blessed Aegis", 10, 6), g.rush(5, "Blessed Haste"), g.bladeGain(6, "Called Blade"),

	branch("A", 7, "lastmore", "wing", "Longer Blessing", "The blessing lasts 4 seconds longer.", "A bencao dura 4 segundos a mais.", function(t) t.lasting = {duration = t.lasting.duration + 4} end),
	branch("A", 8, "lastholy", "flame", "Brighter Blessing", "The blessed blades deal 5% more damage.", "As laminas abencoadas causam 5% a mais de dano.", function(t) add(t, "holyPlus", 0.05) end),
	branch("A", 9, "halo", "star", "Halo of Blades", "The blessing lasts 6 seconds longer and the blessed blades deal 5% more damage.", "A bencao dura 6 segundos a mais e as laminas abencoadas causam 5% a mais de dano.",
		function(t) t.lasting = {duration = t.lasting.duration + 6} add(t, "holyPlus", 0.05) end, true),

	branch("B", 10, "radmore", "flame", "Brighter Blades", "The blessed blades deal 10% more damage.", "As laminas abencoadas causam 10% a mais de dano.", function(t) t.radiant = {mult = t.radiant.mult + 0.1} end),
	branch("B", 11, "radmend", "drop", "Healing Light", "You heal 5% of your maximum health when you cast it.", "Voce cura 5% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 5) end),
	branch("B", 12, "sunblades", "star", "Blades of the Sun", "The blessed blades deal 15% more damage and you take 10% less damage for 6 seconds.", "As laminas abencoadas causam 15% a mais de dano e voce recebe 10% menos dano por 6 segundos.",
		function(t) t.radiant = {mult = t.radiant.mult + 0.15} aegis(t, 10, 6) end, true)
}, {icon = "star"})

-- --- 8. Sheathe -------------------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Sheathe (deep), glyph B Quick Return (quick)
SpellTree.define("spiritblade/sheathe", {
	g.heal(1, "Deeper Sheathe"), g.thrift(2, "Thrifty Sheathe"), g.purge(3, "Cleansing Sheathe"),
	g.aegis(4, "Sheathe Aegis", 10, 6), g.rush(5, "Quickened Sheathe"), g.bladeKeep(6, "Half Sheathe"),

	branch("A", 7, "deepmore", "drop", "Deeper Rest", "You heal 2% more of your maximum health for each blade.", "Voce cura 2% a mais da sua vida maxima por lamina.", function(t) t.deep = {percent = t.deep.percent + 2} end),
	branch("A", 8, "deepheal", "drop", "Warm Rest", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("A", 9, "resting", "star", "Blade's Rest", "You heal 3% more of your maximum health for each blade and the heal is 10% bigger.", "Voce cura 3% a mais da sua vida maxima por lamina e a cura e 10% maior.",
		function(t) t.deep = {percent = t.deep.percent + 3} heals(t, 1.1) end, true),

	branch("B", 10, "quickheal", "drop", "Warm Return", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 11, "quickpurge", "star", "Cleansing Return", "The spell cleans your harmful conditions when you cast it.", "A magia limpa suas condicoes nocivas ao ser usada.", function(t) t.purge = true end),
	branch("B", 12, "swiftreturn", "star", "Swift Return", "The heal is 15% bigger and you take 10% less damage for 6 seconds.", "A cura e 15% maior e voce recebe 10% menos dano por 6 segundos.",
		function(t) heals(t, 1.15) aegis(t, 10, 6) end, true)
}, {icon = "drop"})

-- --- 9. Piercing Flurry -----------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Flurry (wide), glyph B Finishing Flurry (finish)
SpellTree.define("spiritblade/piercing flurry", {
	g.edge(1, "Keen Flurry"), g.thrift(2, "Thrifty Flurry"), g.bladeBoost(3, "Honed Blades"),
	g.bladestorm(4, "Blade Storm"), g.surgeBurn(5, "Surging Flurry"), g.slain(6, "Flurry of Spoils"),

	branch("A", 7, "flurrymore", "spread", "Wider Flurry", "The second enemy takes 20% more of the damage.", "O segundo inimigo leva 20% a mais do dano.", function(t) t.wide = {mult = t.wide.mult + 0.2} end),
	branch("A", 8, "flurryslow", "push", "Binding Flurry", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "thousandcuts", "star", "Thousand Cuts", "The second enemy takes 30% more of the damage and the flurry deals 10% more.", "O segundo inimigo leva 30% a mais do dano e a investida causa 10% a mais.",
		function(t) t.wide = {mult = t.wide.mult + 0.3} mult(t, 1.1) end, true),

	branch("B", 10, "finishmore", "skull", "Wider Finish", "The bonus counts below 50% of the health.", "O bonus vale abaixo de 50% da vida.", function(t) t.finish = {below = t.finish.below + 10, mult = t.finish.mult} end),
	branch("B", 11, "finishhard", "sword", "Harder Finish", "The bonus damage is 20% bigger.", "O bonus de dano e 20% maior.", function(t) t.finish = {below = t.finish.below, mult = t.finish.mult + 0.2} end),
	branch("B", 12, "executioner", "star", "Executioner's Flurry", "The bonus counts below 60% of the health and is 30% bigger.", "O bonus vale abaixo de 60% da vida e e 30% maior.",
		function(t) t.finish = {below = t.finish.below + 20, mult = t.finish.mult + 0.3} end, true)
}, {icon = "skull"})

-- --- 10. Spirit Surge -------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Surge (long), glyph B Frenzied Blades (frenzy)
SpellTree.define("spiritblade/spirit surge", {
	g.thrift(1, "Thrifty Surge"), g.lengthen(2, "Lasting Surge"), g.selfMend(3, "Mending Surge", 4),
	node(4, "surgeplus", "flame", "Stronger Surge", 2, 30, "The surge gives 10% more damage (30% instead of 20%).", "A investida da 10% a mais de dano (30% em vez de 20%).", function(t) add(t, "surgePlus", 10) end),
	g.aegis(5, "Surge Aegis", 10, 8), g.bladeGain(6, "Called Blade"),

	branch("A", 7, "surgelong", "wing", "Longer Surge", "The surge lasts 2 seconds longer.", "A investida dura 2 segundos a mais.", function(t) t.long = {duration = t.long.duration + 2} end),
	branch("A", 8, "surgedmg", "flame", "Fiercer Surge", "The surge gives 5% more damage.", "A investida da 5% a mais de dano.", function(t) add(t, "surgePlus", 5) end),
	branch("A", 9, "tide", "star", "Tide of Spirit", "The surge lasts 3 seconds longer and gives 5% more damage.", "A investida dura 3 segundos a mais e da 5% a mais de dano.",
		function(t) t.long = {duration = t.long.duration + 3} add(t, "surgePlus", 5) end, true),

	branch("B", 10, "frenzymore", "burst", "Wilder Blades", "The blades strike 0.5 times faster.", "As laminas golpeiam 0,5 vez mais rapido.", function(t) t.frenzy = {rate = t.frenzy.rate + 0.5} end),
	branch("B", 11, "frenzyrush", "wing", "Rushing Blades", "You gain haste for 4 seconds when you cast it.", "Voce ganha haste por 4 segundos ao usar a magia.", function(t) t.rush = math.max(t.rush or 0, 4000) end),
	branch("B", 12, "whirlwind", "star", "Whirlwind of Swords", "The blades strike 0.5 times faster and the surge gives 5% more damage.", "As laminas golpeiam 0,5 vez mais rapido e a investida da 5% a mais de dano.",
		function(t) t.frenzy = {rate = t.frenzy.rate + 0.5} add(t, "surgePlus", 5) end, true)
}, {icon = "burst"})

-- --- 11. Shatter (ultimate) -------------------------------------------------------------------------------------------------------------------
-- glyph A Grand Shatter (grand), glyph B Mending Shatter (mend)
SpellTree.define("spiritblade/shatter", {
	g.edge(1, "Keen Shatter"), g.thrift(2, "Thrifty Shatter"), g.shred(3, "Piercing Shards", 1),
	g.bladestorm(4, "Blade Storm"), g.breaker(5, "Finishing Shatter"), g.bladeKeep(6, "Kept Blade"),

	branch("A", 7, "grandmore", "burst", "More Shards", "+10% damage more for each blade spent.", "+10% de dano a mais por lamina gasta.", function(t) t.grand = {perBlade = t.grand.perBlade + 0.1} end),
	branch("A", 8, "granddmg", "sword", "Harder Shatter", "The explosion deals 10% more damage.", "A explosao causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "supernova", "star", "Spirit Supernova", "+15% damage more for each blade spent and the explosion deals 10% more.", "+15% de dano a mais por lamina gasta e a explosao causa 10% a mais.",
		function(t) t.grand = {perBlade = t.grand.perBlade + 0.15} mult(t, 1.1) end, true),

	branch("B", 10, "mendmore", "drop", "Deeper Mending", "You heal 1% more of your maximum health for each blade spent.", "Voce cura 1% a mais da sua vida maxima por lamina gasta.", function(t) t.mend = {percent = t.mend.percent + 1} end),
	branch("B", 11, "mendheal", "drop", "Warm Shards", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 12, "rebirth", "star", "Shards of Rebirth", "You heal 2% more of your maximum health for each blade spent and take 10% less damage for 6 seconds.", "Voce cura 2% a mais da sua vida maxima por lamina gasta e recebe 10% menos dano por 6 segundos.",
		function(t) t.mend = {percent = t.mend.percent + 2} aegis(t, 10, 6) end, true)
}, {icon = "skull"})
