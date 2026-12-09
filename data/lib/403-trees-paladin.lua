-- Skill trees of the 12 Paladin spells with a glyph (keys "attack/ethereal spear", "attack/divine missile", "attack/divine caldera", "attack/divine grenade",
-- "attack/strong ethereal spear", "paladin/radiant strike", "paladin/sacred weapon", "paladin/shield of dawn", "paladin/aura of devotion",
-- "paladin/wrath of heaven", "paladin/avenging wrath", "paladin/divine bulwark"). Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Paladin different: FERVOR (the builders fill it faster, the finishers hit harder per stack and keep part of it), the STANCES and
-- the ASPECTS (more damage in the stance / aspect you chose), holy light that lingers (the afterglow, the resistance loss of the holy and the spears), and a
-- light touch of party support (the Cleric is the group specialist). The nodes write the GENERIC fields described in data/lib/403-paladin.lua; the scripts
-- call Paladin.cast / Paladin.strike / Paladin.finisher.
-- Dynamic nodes (Glyphs.multiplier is extended below, damage): zeal = percent per Fervor stack (builders), stanceEdge = {guardian, crusader, sentinel} x in that
-- stance, aspectEdge = {wrath, mercy, vigil} x with that aspect, crusade = {percent, max} per ally within 5 sqm.
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "zeal", "stanceEdge", "aspectEdge", "crusade", "fervorGain", "fervorPower", "fervorKeep", "fervorKill", "thrift", "mend",
	"regrow", "cleanseSelf", "aegis", "rush", "partyMend", "partyWard", "partyHaste", "lengthen", "shred", "slowAll", "stunAll", "afterglow", "manaHit", "sede",
	"mercyHeal", "slain",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"multi", "resist", "pierce", "execute", "zone", "push", "twin", "paralyze", "bonus", "share", "lasting", "fervor", "radius", "critical", "echo", "heal",
	"retaliate"}) do
	SpellTree.knownFields[name] = true
end

-- dynamic nodes of the Paladin spells
local paladinKeys = {
	["attack/ethereal spear"] = true, ["attack/divine missile"] = true, ["attack/divine caldera"] = true, ["attack/divine grenade"] = true,
	["attack/strong ethereal spear"] = true, ["paladin/radiant strike"] = true, ["paladin/wrath of heaven"] = true, ["paladin/divine bulwark"] = true
}

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(paladinKeys[key] and kind == "damage") then
		local glyph = Glyphs.get(cid, key)
		if(glyph and (glyph.zeal or glyph.stanceEdge or glyph.aspectEdge or glyph.crusade)) then
			if(glyph.zeal) then
				value = value * (1 + glyph.zeal / 100 * Paladin.fervor(cid))
			end

			if(glyph.stanceEdge) then
				value = value * (glyph.stanceEdge[Paladin.stance(cid)] or 1)
			end

			if(glyph.aspectEdge) then
				value = value * (glyph.aspectEdge[Paladin.aspect(cid)] or 1)
			end

			if(glyph.crusade) then
				local others = #Glyphs.allies(cid, 5) - 1
				value = value * (1 + glyph.crusade.percent / 100 * math.min(others, glyph.crusade.max))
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
local function add(t, field, value) t[field] = (t[field] or 0) + value end

local function copy(source)
	local result = {}
	for key, value in pairs(source) do
		result[key] = value
	end

	return result
end

-- t[field] = copy of t[field] with the changes (numbers are added, `set` replaces)
local function change(t, field, delta, set)
	local result = copy(t[field])
	for key, value in pairs(delta or {}) do
		result[key] = result[key] + value
	end

	for key, value in pairs(set or {}) do
		result[key] = value
	end

	t[field] = result
end

local function pair(t, field, percent, seconds)
	local old = t[field]
	t[field] = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, seconds * 1000)}
end

local function slowAll(t, percent, seconds)
	t.slowAll = {percent = math.max(t.slowAll and t.slowAll.percent or 0, percent), duration = math.max(t.slowAll and t.slowAll.duration or 0, seconds * 1000)}
end

local function stun(t, chance, ms)
	t.stunAll = {chance = math.max(t.stunAll and t.stunAll.chance or 0, chance), ms = math.max(t.stunAll and t.stunAll.ms or 0, ms)}
end

local function regrow(t, percent, ticks)
	local old = t.regrow
	t.regrow = {percent = (old and old.percent or 0) + percent, ticks = math.max(old and old.ticks or 0, ticks)}
end

-- one more hit of a repeating strike, every hit with less of the damage (adds up: more hits is more total damage)
local function moreHits(t, factor)
	change(t, "multi", {hits = 1})
	mult(t, factor)
end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "flame", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.", function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.thrift(slot, name)
	return node(slot, "thrift", "shield", name, 1, 15, "25% of the mana cost of the spell comes back.", "25% da mana gasta na magia volta.", function(t) add(t, "thrift", 25) end)
end

function g.shred(slot, name, physical)
	local kind, kindPt = physical and "physical" or "holy", physical and "fisica" or "sagrado"
	return node(slot, "shred", "crack", name, 1, 15, "The enemies hit lose 8% " .. kind .. " resistance for 6 seconds.",
		"Os inimigos atingidos perdem 8% de resistencia a " .. kindPt .. " por 6 segundos.", function(t) pair(t, "shred", 8, 6) end)
end

function g.slow(slot, name, percent, seconds)
	return node(slot, "slow", "crack", name, 1, 15, "The enemies hit are slowed by " .. math.floor(percent * 100) .. "% for " .. seconds .. " seconds.",
		"Os inimigos atingidos ficam " .. math.floor(percent * 100) .. "% mais lentos por " .. seconds .. " segundos.", function(t) slowAll(t, percent, seconds) end)
end

function g.stun(slot, name)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a 20% chance to be stopped for 1 second.", "Cada inimigo atingido tem 20% de chance de ficar parado por 1 segundo.",
		function(t) stun(t, 20, 1000) end)
end

function g.zeal(slot, name)
	return node(slot, "zeal", "flame", name, 1, 15, "+4% damage for each Fervor stack you have when you cast it.", "+4% de dano por stack de Fervor que voce tem ao lancar.",
		function(t) t.zeal = (t.zeal or 0) + 4 end)
end

function g.fervorGain(slot, name, tier)
	return node(slot, "fervorgain", "star", name, tier or 1, tier == 2 and 30 or 15, "The spell gives 1 more Fervor.", "A magia da 1 de Fervor a mais.", function(t) add(t, "fervorGain", 1) end)
end

function g.fervorPower(slot, name)
	return node(slot, "fervorpower", "burst", name, 2, 30, "Each Fervor stack spent adds 5% more damage.", "Cada stack de Fervor gasto soma 5% a mais de dano.",
		function(t) add(t, "fervorPower", 0.05) end)
end

function g.fervorKeep(slot, name)
	return node(slot, "fervorkeep", "star", name, 2, 30, "40% of the Fervor spent stays with you.", "40% do Fervor gasto continua com voce.", function(t) add(t, "fervorKeep", 40) end)
end

function g.afterglow(slot, name)
	return node(slot, "afterglow", "flame", name, 2, 30, "Every enemy hit that survives takes a second holy hit 1 second later, for 35% of the damage.",
		"Todo inimigo atingido que sobrevive leva um segundo golpe sagrado 1 segundo depois, com 35% do dano.", function(t) t.afterglow = {percent = 35, delay = 1000} end)
end

function g.stance(slot, name, stance)
	local label = {guardian = "Guardian (melee weapon and shield)", crusader = "Crusader (melee weapon, no shield)", sentinel = "Sentinel (bow, crossbow or spear)"}
	local labelPt = {guardian = "Guardian (arma corpo a corpo e escudo)", crusader = "Crusader (arma corpo a corpo, sem escudo)", sentinel = "Sentinel (arco, besta ou lanca)"}
	return node(slot, "stance" .. stance, "sword", name, 2, 30, "+12% damage in the " .. label[stance] .. " stance.", "+12% de dano no estilo " .. labelPt[stance] .. ".",
		function(t) local e = copy(t.stanceEdge or {}) e[stance] = (e[stance] or 1) * 1.12 t.stanceEdge = e end)
end

function g.aspect(slot, name, aspect)
	local label = {wrath = "Wrath", mercy = "Mercy", vigil = "Vigil"}
	return node(slot, "aspect" .. aspect, "star", name, 2, 30, "+12% damage while the Aspect of " .. label[aspect] .. " is active.", "+12% de dano enquanto o Aspecto " .. label[aspect] .. " estiver ativo.",
		function(t) local e = copy(t.aspectEdge or {}) e[aspect] = (e[aspect] or 1) * 1.12 t.aspectEdge = e end)
end

function g.crusade(slot, name)
	return node(slot, "crusade", "spread", name, 2, 30, "+4% damage for each ally within 5 sqm (up to 5).", "+4% de dano por aliado a ate 5 sqm (ate 5).",
		function(t) t.crusade = {percent = 4, max = 5} end)
end

function g.slain(slot, name)
	return node(slot, "slain", "skull", name, 2, 30, "Each kill with the spell gives back 3% of your maximum mana and heals you 4% of your maximum health.",
		"Cada morte com a magia devolve 3% da sua mana maxima e cura 4% da sua vida maxima.", function(t) t.slain = {mana = 3, heal = 4} end)
end

function g.mend(slot, name, percent, tier)
	return node(slot, "mend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "mend", percent) end)
end

function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.", function(t) pair(t, "aegis", percent, seconds) end)
end

function g.partyMend(slot, name, percent)
	return node(slot, "partymend", "drop", name, 2, 30, "You and your party within 4 sqm recover " .. percent .. "% of their health when you cast it.",
		"Voce e sua party a ate 4 sqm recuperam " .. percent .. "% da vida ao usar a magia.", function(t) add(t, "partyMend", percent) end)
end

function g.partyWard(slot, name, percent, seconds)
	return node(slot, "partyward", "shield", name, 2, 30, "You and your party within 4 sqm take " .. percent .. "% less damage from every element for " .. seconds .. " seconds.",
		"Voce e sua party a ate 4 sqm recebem " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos.", function(t) pair(t, "partyWard", percent, seconds) end)
end

function g.partyHaste(slot, name, seconds)
	return node(slot, "partyhaste", "wing", name, 2, 30, "You and your party within 4 sqm gain haste for " .. seconds .. " seconds.", "Voce e sua party a ate 4 sqm ganham haste por " .. seconds .. " segundos.",
		function(t) t.partyHaste = math.max(t.partyHaste or 0, seconds * 1000) end)
end

function g.rush(slot, name, seconds)
	return node(slot, "rush", "wing", name, 2, 30, "You gain haste for " .. seconds .. " seconds after the cast.", "Voce ganha haste por " .. seconds .. " segundos depois de usar.",
		function(t) t.rush = math.max(t.rush or 0, seconds * 1000) end)
end

function g.cleanse(slot, name)
	return node(slot, "cleanse", "cross", name, 2, 30, "You lose every harmful condition when you cast it.", "Voce perde toda condicao nociva ao usar a magia.", function(t) t.cleanseSelf = true end)
end

-- --- 1. Ethereal Spear ---------------------------------------------------------------------------------------------------------------------
-- builder (physical). glyph A Piercing Lance (pierce), glyph B Executioner (execute)
SpellTree.define("attack/ethereal spear", {
	g.edge(1, "Heavy Spear"), g.shred(2, "Armor Piercer", true), g.zeal(3, "Building Zeal"),
	g.fervorGain(4, "Fervent Throw", 2), g.afterglow(5, "Lingering Light"), g.slain(6, "Spoils of the Faithful"),

	branch("A", 7, "lancelong", "wing", "Longer Lance", "The spear reaches 2 sqm further.", "A lanca alcanca 2 sqm a mais.",
		function(t) change(t, "pierce", {length = 2}) end),
	branch("A", 8, "lanceheavy", "sword", "Heavier Lance", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("A", 9, "dawnlance", "star", "Lance of Dawn", "The spear reaches 3 sqm further and deals 20% more damage.", "A lanca alcanca 3 sqm a mais e causa 20% a mais de dano.",
		function(t) change(t, "pierce", {length = 3}) mult(t, 1.2) end, true),

	branch("B", 10, "execwide", "mark", "Wider Execution", "The extra damage applies to targets with 10% more health.", "O dano extra vale para alvos com 10% a mais de vida.",
		function(t) change(t, "execute", {below = 10}) end),
	branch("B", 11, "execcrush", "sword", "Crushing Spear", "The extra damage is 20% bigger.", "O dano extra e 20% maior.", function(t) change(t, "execute", {damage = 0.2}) end),
	branch("B", 12, "merciless", "star", "Merciless Spear", "The extra damage applies to targets with 15% more health, is 30% bigger and a kill gives 1 Fervor.",
		"O dano extra vale para alvos com 15% a mais de vida, e 30% maior e uma morte da 1 de Fervor.",
		function(t) change(t, "execute", {below = 15, damage = 0.3}) add(t, "fervorKill", 1) end, true)
}, {icon = "sword"})

-- --- 2. Radiant Strike ---------------------------------------------------------------------------------------------------------------------
-- builder (holy). glyph A Twin Radiance (multi), glyph B Branding Light (resist)
SpellTree.define("paladin/radiant strike", {
	g.edge(1, "Heavy Radiance"), g.shred(2, "Searing Light"), g.zeal(3, "Rising Zeal"),
	g.fervorGain(4, "Fervent Strike", 2), g.aspect(5, "Wrathful Strike", "wrath"), g.crusade(6, "Crusader's Light"),

	branch("A", 7, "twinfast", "wing", "Faster Radiance", "The strikes come 0.1 second closer together.", "Os golpes vem 0,1 segundo mais proximos.",
		function(t) change(t, "multi", {}, {interval = math.max(120, t.multi.interval - 100)}) end),
	branch("A", 8, "twinthird", "sword", "Third Radiance", "One more strike, each strike with 20% less of the damage.", "Mais um golpe, cada golpe com 20% a menos do dano.",
		function(t) moreHits(t, 0.8) end),
	branch("A", 9, "barrage", "star", "Radiant Barrage", "One more strike, each strike with 15% less of the damage.", "Mais um golpe, cada golpe com 15% a menos do dano.",
		function(t) moreHits(t, 0.85) end, true),

	branch("B", 10, "brandmore", "crack", "Deeper Brand", "The monster loses 8% more holy resistance.", "O monstro perde 8% a mais de resistencia a sagrado.",
		function(t) change(t, "resist", {percent = 8}) end),
	branch("B", 11, "brandlong", "wing", "Lasting Brand", "The brand lasts 4 seconds longer.", "A marca dura 4 segundos a mais.", function(t) change(t, "resist", {duration = 4000}) end),
	branch("B", 12, "searing", "star", "Searing Brand", "The monster loses 10% more holy resistance for 4 seconds longer and a kill gives 1 Fervor.",
		"O monstro perde 10% a mais de resistencia a sagrado por 4 segundos a mais e uma morte da 1 de Fervor.",
		function(t) change(t, "resist", {percent = 10, duration = 4000}) add(t, "fervorKill", 1) end, true)
}, {icon = "flame"})

-- --- 3. Divine Missile ---------------------------------------------------------------------------------------------------------------------
-- finisher (holy, single). glyph A Twin Missile (multi), glyph B Sanctified Mark (resist)
SpellTree.define("attack/divine missile", {
	g.edge(1, "Heavy Missile"), g.shred(2, "Sanctified Edge"), g.thrift(3, "Thrifty Missile"),
	g.fervorPower(4, "Zealous Missile"), g.fervorKeep(5, "Unspent Zeal"), g.stance(6, "Sentinel's Aim", "sentinel"),

	branch("A", 7, "missfast", "wing", "Faster Twin", "The missiles come 0.1 second closer together.", "Os misseis vem 0,1 segundo mais proximos.",
		function(t) change(t, "multi", {}, {interval = math.max(120, t.multi.interval - 100)}) end),
	branch("A", 8, "missthird", "bolt", "Third Missile", "One more missile, each missile with 20% less of the damage.", "Mais um missil, cada missil com 20% a menos do dano.",
		function(t) moreHits(t, 0.8) end),
	branch("A", 9, "missstorm", "star", "Missile Storm", "One more missile, each missile with 15% less of the damage.", "Mais um missil, cada missil com 15% a menos do dano.",
		function(t) moreHits(t, 0.85) end, true),

	branch("B", 10, "markmore", "crack", "Deeper Mark", "The monster loses 8% more holy resistance.", "O monstro perde 8% a mais de resistencia a sagrado.",
		function(t) change(t, "resist", {percent = 8}) end),
	branch("B", 11, "marklong", "wing", "Lasting Mark", "The mark lasts 5 seconds longer.", "A marca dura 5 segundos a mais.", function(t) change(t, "resist", {duration = 5000}) end),
	branch("B", 12, "verdict", "star", "Sanctified Verdict", "The monster loses 10% more holy resistance for 5 seconds longer and is slowed by 30% for 3 seconds.",
		"O monstro perde 10% a mais de resistencia a sagrado por 5 segundos a mais e fica 30% mais lento por 3 segundos.",
		function(t) change(t, "resist", {percent = 10, duration = 5000}) slowAll(t, 0.3, 3) end, true)
}, {icon = "bolt"})

-- --- 4. Divine Caldera ---------------------------------------------------------------------------------------------------------------------
-- finisher (holy, area). glyph A Hallowed Ground (zone), glyph B Repelling Light (push)
SpellTree.define("attack/divine caldera", {
	g.edge(1, "Heavy Caldera"), g.shred(2, "Scalding Light"), g.slow(3, "Heavy Ground", 0.3, 2),
	g.fervorPower(4, "Zealous Caldera"), g.fervorKeep(5, "Embers of Zeal"), g.stance(6, "Crusader's Fury", "crusader"),

	branch("A", 7, "groundhot", "flame", "Hotter Ground", "The holy ground deals 40% more of the damage in total.", "O chao sagrado causa 40% a mais do dano no total.",
		function(t) change(t, "zone", {percent = 40}) end),
	branch("A", 8, "groundlong", "wing", "Longer Ground", "The holy ground lasts 2 seconds longer (same total damage).", "O chao sagrado dura 2 segundos a mais (mesmo dano total).",
		function(t) change(t, "zone", {ticks = 2}) end),
	branch("A", 9, "inferno", "star", "Holy Inferno", "The holy ground deals 80% more of the damage in total and lasts 2 seconds longer.", "O chao sagrado causa 80% a mais do dano no total e dura 2 segundos a mais.",
		function(t) change(t, "zone", {percent = 80, ticks = 2}) end, true),

	branch("B", 10, "shockmore", "sword", "Fiercer Shockwave", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("B", 11, "shockstun", "push", "Stunning Shockwave", "Each enemy hit has a 25% chance to be stopped for 1 second.", "Cada inimigo atingido tem 25% de chance de ficar parado por 1 segundo.",
		function(t) stun(t, 25, 1000) end),
	branch("B", 12, "tremor", "star", "Divine Tremor", "+20% damage and the enemies hit are slowed by 40% for 3 seconds.", "+20% de dano e os inimigos atingidos ficam 40% mais lentos por 3 segundos.",
		function(t) mult(t, 1.2) slowAll(t, 0.4, 3) end, true)
}, {icon = "burst"})

-- --- 5. Divine Grenade ---------------------------------------------------------------------------------------------------------------------
-- finisher (holy, delayed blast). glyph A Twin Grenade (twin), glyph B Blinding Flash (paralyze)
SpellTree.define("attack/divine grenade", {
	g.edge(1, "Heavy Grenade"), g.shred(2, "Blistering Light"), g.thrift(3, "Thrifty Grenade"),
	g.fervorPower(4, "Zealous Grenade"), g.fervorKeep(5, "Smouldering Zeal"), g.crusade(6, "Host of Light"),

	branch("A", 7, "twinheavy", "flame", "Heavier Twin", "The second blast deals 20% more of the damage.", "A segunda explosao causa 20% a mais do dano.",
		function(t) change(t, "twin", {percent = 20}) end),
	branch("A", 8, "twinfast", "wing", "Faster Twin", "The second blast comes 0.5 second earlier.", "A segunda explosao vem 0,5 segundo antes.",
		function(t) change(t, "twin", {}, {delay = math.max(300, t.twin.delay - 500)}) end),
	branch("A", 9, "twinfury", "star", "Twin Fury", "The second blast deals 40% more of the damage and comes 0.5 second earlier.", "A segunda explosao causa 40% a mais do dano e vem 0,5 segundo antes.",
		function(t) change(t, "twin", {percent = 40}, {delay = math.max(300, t.twin.delay - 500)}) end, true),

	branch("B", 10, "flashlong", "wing", "Lasting Flash", "The paralysis lasts 1 second longer.", "A paralisia dura 1 segundo a mais.", function(t) change(t, "paralyze", {duration = 1000}) end),
	branch("B", 11, "flashheavy", "sword", "Searing Flash", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("B", 12, "blindingdawn", "star", "Blinding Dawn", "+20% damage, the paralysis lasts 1.5 seconds longer and the enemies lose 10% holy resistance for 6 seconds.",
		"+20% de dano, a paralisia dura 1,5 segundo a mais e os inimigos perdem 10% de resistencia a sagrado por 6 segundos.",
		function(t) mult(t, 1.2) change(t, "paralyze", {duration = 1500}) pair(t, "shred", 10, 6) end, true)
}, {icon = "meteor"})

-- --- 6. Strong Ethereal Spear --------------------------------------------------------------------------------------------------------------
-- finisher (physical). glyph A Impaling Lance (pierce), glyph B Hunter's Mark (resist)
SpellTree.define("attack/strong ethereal spear", {
	g.edge(1, "Heavy Impaler"), g.shred(2, "Armor Splitter", true), g.thrift(3, "Thrifty Impaler"),
	g.fervorPower(4, "Zealous Impaler"), g.fervorKeep(5, "Held Zeal"), g.afterglow(6, "Spear of Light"),

	branch("A", 7, "impalelong", "wing", "Longer Impale", "The spear reaches 2 sqm further.", "A lanca alcanca 2 sqm a mais.", function(t) change(t, "pierce", {length = 2}) end),
	branch("A", 8, "impaleheavy", "sword", "Heavier Impale", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("A", 9, "skewer", "star", "Skewering Lance", "The spear reaches 3 sqm further and deals 20% more damage.", "A lanca alcanca 3 sqm a mais e causa 20% a mais de dano.",
		function(t) change(t, "pierce", {length = 3}) mult(t, 1.2) end, true),

	branch("B", 10, "huntmore", "crack", "Deeper Hunter's Mark", "The monster loses 8% more physical resistance.", "O monstro perde 8% a mais de resistencia fisica.",
		function(t) change(t, "resist", {percent = 8}) end),
	branch("B", 11, "huntlong", "wing", "Lasting Mark", "The mark lasts 5 seconds longer.", "A marca dura 5 segundos a mais.", function(t) change(t, "resist", {duration = 5000}) end),
	branch("B", 12, "huntverdict", "star", "Hunter's Verdict", "The monster loses 10% more physical resistance for 5 seconds longer and a kill gives 1 Fervor.",
		"O monstro perde 10% a mais de resistencia fisica por 5 segundos a mais e uma morte da 1 de Fervor.",
		function(t) change(t, "resist", {percent = 10, duration = 5000}) add(t, "fervorKill", 1) end, true)
}, {icon = "sword"})

-- --- 7. Sacred Weapon ------------------------------------------------------------------------------------------------------------------------
-- glyph A Blazing Blessing (bonus), glyph B Shared Blessing (share)
SpellTree.define("paladin/sacred weapon", {
	g.thrift(1, "Thrifty Blessing"), g.mend(2, "Warm Blessing", 4), g.fervorGain(3, "Fervent Blessing"),
	g.aegis(4, "Blessed Guard", 10, 6), g.partyMend(5, "Blessing of Mercy", 4), g.rush(6, "Swift Blessing", 3),

	branch("A", 7, "blazemore", "flame", "Brighter Blessing", "+5% more holy damage on hit.", "+5% a mais de dano sagrado no golpe.", function(t) t.bonus = t.bonus + 5 end),
	branch("A", 8, "blazefervor", "star", "Holy Fervor", "The spell gives 1 more Fervor.", "A magia da 1 de Fervor a mais.", function(t) add(t, "fervorGain", 1) end),
	branch("A", 9, "blazing", "star", "Blazing Weapon", "+8% more holy damage on hit and 2 more Fervor.", "+8% a mais de dano sagrado no golpe e 2 de Fervor a mais.",
		function(t) t.bonus = t.bonus + 8 add(t, "fervorGain", 2) end, true),

	branch("B", 10, "sharewide", "spread", "Wider Blessing", "The party blessing reaches 2 sqm further.", "A bencao da party alcanca 2 sqm a mais.", function(t) change(t, "share", {radius = 2}) end),
	branch("B", 11, "sharestrong", "flame", "Stronger Blessing", "The party blessing gives +4% more holy damage on hit.", "A bencao da party da +4% a mais de dano sagrado no golpe.",
		function(t) change(t, "share", {percent = 4}) end),
	branch("B", 12, "host", "star", "Blessing of the Host", "The party blessing reaches 2 sqm further, gives +6% more holy damage on hit and your party takes 8% less damage for 6 seconds.",
		"A bencao da party alcanca 2 sqm a mais, da +6% a mais de dano sagrado no golpe e sua party recebe 8% menos dano por 6 segundos.",
		function(t) change(t, "share", {radius = 2, percent = 6}) pair(t, "partyWard", 8, 6) end, true)
}, {icon = "flame"})

-- --- 8. Shield of Dawn -----------------------------------------------------------------------------------------------------------------------
-- glyph A Lasting Dawn (lasting), glyph B Dawn's Zeal (fervor)
SpellTree.define("paladin/shield of dawn", {
	g.thrift(1, "Thrifty Dawn"), g.mend(2, "Warm Dawn", 4), g.fervorGain(3, "Fervent Dawn"),
	g.partyWard(4, "Shared Dawn", 8, 6), g.partyMend(5, "Dawn's Mercy", 4), g.rush(6, "Swift Dawn", 3),

	branch("A", 7, "dawnlong", "wing", "Lasting Dawn", "The shield lasts 1.5 seconds longer.", "O escudo dura 1,5 segundo a mais.", function(t) change(t, "lasting", {duration = 1500}) end),
	branch("A", 8, "dawnheal", "drop", "Healing Dawn", "You heal 4% more of your maximum health when you cast it.", "Voce cura 4% a mais da sua vida maxima ao usar a magia.", function(t) add(t, "mend", 4) end),
	branch("A", 9, "eternaldawn", "star", "Eternal Dawn", "The shield lasts 3 seconds longer and you recover 1% of your maximum health every second for 5 seconds.",
		"O escudo dura 3 segundos a mais e voce recupera 1% da sua vida maxima por segundo por 5 segundos.",
		function(t) change(t, "lasting", {duration = 3000}) regrow(t, 1, 5) end, true),

	branch("B", 10, "zealmore", "star", "Zealous Dawn", "Gives 1 more Fervor.", "Da mais 1 de Fervor.", function(t) t.fervor = t.fervor + 1 end),
	branch("B", 11, "zealmend", "drop", "Dawn's Mend", "You heal 4% of your maximum health when you cast it.", "Voce cura 4% da sua vida maxima ao usar a magia.", function(t) add(t, "mend", 4) end),
	branch("B", 12, "dawnfury", "star", "Dawn's Fury", "Gives 2 more Fervor and you take 10% less damage from every element for 6 seconds.", "Da mais 2 de Fervor e voce recebe 10% menos dano de todo elemento por 6 segundos.",
		function(t) t.fervor = t.fervor + 2 pair(t, "aegis", 10, 6) end, true)
}, {icon = "shield"})

-- --- 9. Aura of Devotion ---------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Devotion (radius), glyph B Vengeful Aura (critical)
SpellTree.define("paladin/aura of devotion", {
	g.thrift(1, "Thrifty Aura"), g.mend(2, "Warm Aura", 4), g.fervorGain(3, "Fervent Aura"),
	g.partyWard(4, "Aura of Aegis", 8, 6), g.partyMend(5, "Aura of Mercy", 4), g.partyHaste(6, "Aura of Haste", 3),

	branch("A", 7, "auramore", "spread", "Wider Aura", "The aura reaches 2 sqm further.", "A aura alcanca 2 sqm a mais.", function(t) t.radius = t.radius + 2 end),
	branch("A", 8, "aurahealing", "drop", "Healing Aura", "You and your party within 4 sqm recover 4% of their health when you cast it.", "Voce e sua party a ate 4 sqm recuperam 4% da vida ao usar a magia.",
		function(t) add(t, "partyMend", 4) end),
	branch("A", 9, "boundless", "star", "Boundless Devotion", "The aura reaches 3 sqm further and your party takes 8% less damage for 6 seconds.", "A aura alcanca 3 sqm a mais e sua party recebe 8% menos dano por 6 segundos.",
		function(t) t.radius = t.radius + 3 pair(t, "partyWard", 8, 6) end, true),

	branch("B", 10, "vengeful", "flame", "Keener Vengeance", "+5% more critical chance.", "+5% a mais de chance de critico.", function(t) t.critical = t.critical + 5 end),
	branch("B", 11, "auralong", "wing", "Lasting Aura", "The aura lasts 25% longer.", "A aura dura 25% a mais.", function(t) t.lengthen = math.max(t.lengthen or 1, 1.25) end),
	branch("B", 12, "crusadecall", "star", "Crusade's Call", "+10% more critical chance, the aura lasts 50% longer and your party gains haste for 4 seconds.", "+10% a mais de chance de critico, a aura dura 50% a mais e sua party ganha haste por 4 segundos.",
		function(t) t.critical = t.critical + 10 t.lengthen = math.max(t.lengthen or 1, 1.5) t.partyHaste = math.max(t.partyHaste or 0, 4000) end, true)
}, {icon = "spread"})

-- --- 10. Wrath of Heaven ---------------------------------------------------------------------------------------------------------------------
-- finisher (holy, area). glyph A Judgment Rain (echo), glyph B Smiting Light (resist)
SpellTree.define("paladin/wrath of heaven", {
	g.edge(1, "Heavy Wrath"), g.shred(2, "Blazing Judgment"), g.thrift(3, "Thrifty Wrath"),
	g.fervorPower(4, "Zealous Wrath"), g.fervorKeep(5, "Reserved Zeal"), g.crusade(6, "Host of Heaven"),

	branch("A", 7, "echoheavy", "flame", "Heavier Echo", "The second fall of light deals 20% more of the damage.", "A segunda queda de luz causa 20% a mais do dano.", function(t) change(t, "echo", {percent = 20}) end),
	branch("A", 8, "echofast", "wing", "Faster Echo", "The second fall of light comes 0.3 second earlier.", "A segunda queda de luz vem 0,3 segundo antes.", function(t) change(t, "echo", {delay = -300}) end),
	branch("A", 9, "judgmentstorm", "star", "Judgment Storm", "The second fall of light deals 30% more of the damage and comes 0.3 second earlier.", "A segunda queda de luz causa 30% a mais do dano e vem 0,3 segundo antes.",
		function(t) change(t, "echo", {percent = 30, delay = -300}) end, true),

	branch("B", 10, "smitemore", "crack", "Deeper Smite", "The monsters lose 8% more holy resistance.", "Os monstros perdem 8% a mais de resistencia a sagrado.", function(t) change(t, "resist", {percent = 8}) end),
	branch("B", 11, "smitelong", "wing", "Lasting Smite", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.", function(t) change(t, "resist", {duration = 4000}) end),
	branch("B", 12, "heavensverdict", "star", "Heaven's Verdict", "The monsters lose 10% more holy resistance for 4 seconds longer and each one has a 30% chance to be stopped for 1.5 seconds.",
		"Os monstros perdem 10% a mais de resistencia a sagrado por 4 segundos a mais e cada um tem 30% de chance de ficar parado por 1,5 segundo.",
		function(t) change(t, "resist", {percent = 10, duration = 4000}) stun(t, 30, 1500) end, true)
}, {icon = "meteor"})

-- --- 11. Avenging Wrath ----------------------------------------------------------------------------------------------------------------------
-- glyph A Prolonged Wrath (lasting), glyph B Healing Wrath (heal)
SpellTree.define("paladin/avenging wrath", {
	g.thrift(1, "Thrifty Vengeance"), g.mend(2, "Warm Vengeance", 4), g.fervorGain(3, "Fervent Vengeance"),
	g.aegis(4, "Vengeful Guard", 10, 6), g.partyWard(5, "Vengeance Shared", 8, 6), g.rush(6, "Swift Vengeance", 3),

	branch("A", 7, "wrathlong", "wing", "Longer Wrath", "The wrath lasts 3 seconds longer.", "A furia dura 3 segundos a mais.", function(t) change(t, "lasting", {duration = 3000}) end),
	branch("A", 8, "wrathheal", "drop", "Healing Wrath", "You heal 5% more of your maximum health when you cast it.", "Voce cura 5% a mais da sua vida maxima ao usar a magia.", function(t) add(t, "mend", 5) end),
	branch("A", 9, "endlesswrath", "star", "Endless Wrath", "The wrath lasts 6 seconds longer and you recover 1% of your maximum health every second for 6 seconds.",
		"A furia dura 6 segundos a mais e voce recupera 1% da sua vida maxima por segundo por 6 segundos.",
		function(t) change(t, "lasting", {duration = 6000}) regrow(t, 1, 6) end, true),

	branch("B", 10, "healmore", "drop", "Deeper Healing Wrath", "The heal is 8% of your maximum health bigger.", "A cura e 8% da sua vida maxima maior.", function(t) change(t, "heal", {percent = 8}) end),
	branch("B", 11, "cleansing", "cross", "Cleansing Wrath", "You lose every harmful condition when you cast it.", "Voce perde toda condicao nociva ao usar a magia.", function(t) t.cleanseSelf = true end),
	branch("B", 12, "merciful", "star", "Merciful Wrath", "The heal is 10% of your maximum health bigger and your party within 4 sqm recovers 6% of their health.",
		"A cura e 10% da sua vida maxima maior e sua party a ate 4 sqm recupera 6% da vida.", function(t) change(t, "heal", {percent = 10}) add(t, "partyMend", 6) end, true)
}, {icon = "flame"})

-- --- 12. Divine Bulwark ----------------------------------------------------------------------------------------------------------------------
-- glyph A Lasting Bulwark (lasting), glyph B Retaliating Bulwark (retaliate)
SpellTree.define("paladin/divine bulwark", {
	g.thrift(1, "Thrifty Bulwark"), g.mend(2, "Warm Bulwark", 4), g.fervorGain(3, "Fervent Bulwark"),
	g.partyWard(4, "Bulwark of Many", 8, 5), g.partyMend(5, "Bulwark's Mercy", 4), g.cleanse(6, "Purifying Bulwark"),

	branch("A", 7, "bulwarklong", "wing", "Lasting Bulwark", "The bulwark lasts 1.5 seconds longer.", "O baluarte dura 1,5 segundo a mais.", function(t) change(t, "lasting", {duration = 1500}) end),
	branch("A", 8, "bulwarkheal", "drop", "Healing Bulwark", "You recover 1% of your maximum health every second for 5 seconds after the cast.", "Voce recupera 1% da sua vida maxima por segundo, por 5 segundos depois de usar.",
		function(t) regrow(t, 1, 5) end),
	branch("A", 9, "eternalbulwark", "star", "Eternal Bulwark", "The bulwark lasts 3 seconds longer and your party takes 10% less damage for 6 seconds.", "O baluarte dura 3 segundos a mais e sua party recebe 10% menos dano por 6 segundos.",
		function(t) change(t, "lasting", {duration = 3000}) pair(t, "partyWard", 10, 6) end, true),

	branch("B", 10, "retwide", "burst", "Wider Retaliation", "The burst reaches 1 sqm further.", "A explosao alcanca 1 sqm a mais.", function(t) change(t, "retaliate", {radius = 1}) end),
	branch("B", 11, "retheavy", "sword", "Heavier Retaliation", "The burst deals more damage.", "A explosao causa mais dano.", function(t) change(t, "retaliate", {min = 0.5, max = 0.7}) end),
	branch("B", 12, "retribution", "star", "Sacred Retribution", "The burst reaches 1 sqm further, deals much more damage and each enemy has a 40% chance to be stopped for 1.5 seconds.",
		"A explosao alcanca 1 sqm a mais, causa muito mais dano e cada inimigo tem 40% de chance de ficar parado por 1,5 segundo.",
		function(t) change(t, "retaliate", {radius = 1, min = 0.8, max = 1.1}) stun(t, 40, 1500) end, true)
}, {icon = "shield"})
