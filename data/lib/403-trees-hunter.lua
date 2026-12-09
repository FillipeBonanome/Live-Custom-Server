-- Skill trees of the 21 Hunter spells (keys "hunter/swift shot" ... "hunter/blast trap"; the Wildmaster shares them; Call Pet, Pet: Attack, Pet: Heel, Field Dressing and Healing Salve have no
-- glyphs, so no trees). Same layout as the others:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Hunter different: the TRAPS (how many, how long they last, how they spring), the MARKS and the FOCUS (the prey that takes more damage, the points that the big shots
-- spend), the PET and the shots. The nodes write the GENERIC fields described in data/lib/403-hunter.lua; the scripts call Hunter.cast / Hunter.strike. A trap springs with the nodes it was put with.
-- Dynamic nodes (Glyphs.multiplier is extended below, for the kind "damage"):
--   focusFire = {percent}      +percent% for each point of Focus you have
--   packFury = {percent}       +percent% while your pet is in the field
--   ambush = {percent, max}    +percent% for each trap you have in the ground (up to max)
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "healing", "focusFire", "packFury", "ambush", "markHunter", "hunger", "focusPlus", "focusCap", "focusPower", "focusStart", "markPlus", "markLong", "markMax",
	"markHit", "trapMore", "trapMax", "trapLong", "trapQuick", "salvage", "slowAll", "stunAll", "thrift", "selfMend", "aegis", "rush", "lengthen", "petMend", "petAegis", "petHaste", "manaHit",
	"sede", "slain", "eagleAmp", "bondBonus", "tameBonus",
	-- fields the glyphs already had (read by the spell scripts and by the traps) and the nodes change
	"twin", "mark", "long", "deep", "wide", "barbs", "patient", "far", "keen", "venom", "power", "leech", "great", "share", "brittle", "barrage", "echo", "thick", "corrosive", "web", "forked",
	"execute", "bounty", "armor", "savage", "big", "chain"}) do
	SpellTree.knownFields[name] = true
end

local hunterKeys = {}
for _, key in ipairs({"swift shot", "mark prey", "snare trap", "tame", "eagle eye", "spike trap", "pet skill 1", "pet heal", "impaling shot", "frost trap", "hail of bolts", "pet skill 2",
	"fire trap", "poison trap", "pack tactics", "shock trap", "kill shot", "lure trap", "pet skill 3", "wild bond", "blast trap"}) do
	hunterKeys["hunter/" .. key] = true
end

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(hunterKeys[key] and kind == "damage") then
		local glyph = Glyphs.get(cid, key)
		if(glyph and glyph.focusFire) then
			value = value * (1 + glyph.focusFire.percent / 100 * Hunter.focus(cid))
		end

		if(glyph and glyph.packFury and HunterPets and HunterPets.petCid and HunterPets.petCid(cid)) then
			value = value * (1 + glyph.packFury.percent / 100)
		end

		if(glyph and glyph.ambush) then
			value = value * (1 + glyph.ambush.percent / 100 * math.min(glyph.ambush.max, #Hunter.trapsOf(cid)))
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

local function aegis(t, percent, seconds)
	t.aegis = {percent = (t.aegis and t.aegis.percent or 0) + percent, duration = seconds * 1000}
end

local function petAegis(t, percent, seconds)
	t.petAegis = {percent = (t.petAegis and t.petAegis.percent or 0) + percent, duration = seconds * 1000}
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

function g.manaHit(slot, name)
	return node(slot, "manahit", "star", name, 1, 15, "You recover 1% of your maximum mana for each enemy hit (up to 3).", "Voce recupera 1% da sua mana maxima por inimigo atingido (ate 3).",
		function(t) t.manaHit = {percent = 1, targets = 3} end)
end

function g.selfMend(slot, name, percent)
	return node(slot, "selfmend", "drop", name, 1, 15, "You heal " .. percent .. "% of your maximum health when you cast it.", "Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.",
		function(t) add(t, "selfMend", percent) end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The effects of the spell last 25% longer.", "Os efeitos da magia duram 25% mais.", function(t) lengthen(t) end)
end

-- marks and Focus
function g.markHit(slot, name)
	return node(slot, "markhit", "mark", name, 1, 15, "A prey you hit that is not marked gets marked for 6 seconds.", "Uma presa que voce atinge e nao esta marcada fica marcada por 6 segundos.",
		function(t) t.markHit = {seconds = 6} end)
end

function g.focusStart(slot, name)
	return node(slot, "focusstart", "burst", name, 1, 15, "You gain 1 point of Focus when you cast it.", "Voce ganha 1 ponto de Focus ao usar a magia.", function(t) add(t, "focusStart", 1) end)
end

function g.focusPlus(slot, name)
	return node(slot, "focusplus", "burst", name, 2, 30, "Hitting a marked prey gives 1 more point of Focus (and you can hold 1 more).", "Atingir uma presa marcada da 1 ponto a mais de Focus (e voce pode ter 1 a mais).",
		function(t) add(t, "focusPlus", 1) add(t, "focusCap", 1) end)
end

function g.focusPower(slot, name)
	return node(slot, "focuspower", "flame", name, 2, 30, "Each point of Focus adds 5% more damage to the shot (15% in total per point).", "Cada ponto de Focus soma 5% a mais de dano ao tiro (15% no total por ponto).",
		function(t) add(t, "focusPower", 5) end)
end

function g.markMax(slot, name)
	return node(slot, "markmax", "mark", name, 2, 30, "You can have 1 more mark at the same time.", "Voce pode ter 1 marca a mais ao mesmo tempo.", function(t) add(t, "markMax", 1) end)
end

-- damage
function g.markHunter(slot, name)
	return node(slot, "markhunter", "mark", name, 2, 30, "+8% damage against a marked prey.", "+8% de dano contra uma presa marcada.", function(t) t.markHunter = {percent = 8} end)
end

function g.hunger(slot, name)
	return node(slot, "hunger", "skull", name, 2, 30, "+30% damage against a target with 30% health or less.", "+30% de dano em alvo com 30% de vida ou menos.", function(t) t.hunger = {below = 30, damage = 1.3} end)
end

function g.ambush(slot, name)
	return node(slot, "ambush", "spread", name, 2, 30, "+3% damage for each trap you have in the ground (up to 4).", "+3% de dano por armadilha que voce tiver no chao (ate 4).", function(t) t.ambush = {percent = 3, max = 4} end)
end

function g.packFury(slot, name)
	return node(slot, "packfury", "star", name, 2, 30, "+8% damage while your pet is in the field.", "+8% de dano enquanto seu pet estiver em campo.", function(t) t.packFury = {percent = 8} end)
end

function g.focusFire(slot, name)
	return node(slot, "focusfire", "flame", name, 2, 30, "+2% damage for each point of Focus you have.", "+2% de dano por ponto de Focus que voce tiver.", function(t) t.focusFire = {percent = 2} end)
end

function g.slain(slot, name)
	return node(slot, "slain", "skull", name, 2, 30, "Each kill with the spell (up to 3) gives back 3% of your maximum mana and heals you 3% of your maximum health.",
		"Cada morte com a magia (ate 3) devolve 3% da sua mana maxima e cura 3% da sua vida maxima.", function(t) t.slain = {mana = 3, heal = 3} end)
end

function g.slow(slot, name)
	return node(slot, "slow", "push", name, 1, 15, "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end)
end

function g.stun(slot, name)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a 20% chance to be stopped for 1 second.", "Cada inimigo atingido tem 20% de chance de ficar parado por 1 segundo.", function(t) stun(t, 20, 1000) end)
end

-- traps
function g.trapLong(slot, name)
	return node(slot, "traplong", "wing", name, 1, 15, "The traps last 5 seconds longer.", "As armadilhas duram 5 segundos a mais.", function(t) add(t, "trapLong", 5) end)
end

function g.trapQuick(slot, name)
	return node(slot, "trapquick", "burst", name, 1, 15, "The traps are armed at once.", "As armadilhas ficam armadas na hora.", function(t) t.trapQuick = true end)
end

function g.salvage(slot, name)
	return node(slot, "salvage", "star", name, 1, 15, "You recover 1.5% of your maximum mana for each trap that springs.", "Voce recupera 1,5% da sua mana maxima por armadilha que dispara.", function(t) t.salvage = {percent = 1.5} end)
end

function g.trapMore(slot, name)
	return node(slot, "trapmore", "spread", name, 2, 30, "The spell throws 1 more trap.", "A magia joga 1 armadilha a mais.", function(t) add(t, "trapMore", 1) end)
end

function g.trapMax(slot, name)
	return node(slot, "trapmax", "star", name, 2, 30, "You can have 2 more traps in the ground.", "Voce pode ter 2 armadilhas a mais no chao.", function(t) add(t, "trapMax", 2) end)
end

function g.trapSlow(slot, name)
	return node(slot, "trapslow", "push", name, 2, 30, "The monsters next to a trap that springs are slowed by 25% for 3 seconds.", "Os monstros ao lado de uma armadilha que dispara ficam 25% mais lentos por 3 segundos.", function(t) slowAll(t, 0.25, 3) end)
end

function g.trapStun(slot, name)
	return node(slot, "trapstun", "push", name, 2, 30, "The monsters next to a trap that springs have a 20% chance to be stopped for 1 second.", "Os monstros ao lado de uma armadilha que dispara tem 20% de chance de ficar parados por 1 segundo.", function(t) stun(t, 20, 1000) end)
end

-- you and the pet
function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.", function(t) aegis(t, percent, seconds) end)
end

function g.rush(slot, name)
	return node(slot, "rush", "wing", name, 2, 30, "You gain haste for 4 seconds when you cast it.", "Voce ganha haste por 4 segundos ao usar a magia.", function(t) t.rush = math.max(t.rush or 0, 4000) end)
end

function g.petMend(slot, name, percent, tier)
	return node(slot, "petmend", "drop", name, tier or 1, tier == 2 and 30 or 15, "Your pet recovers " .. percent .. "% of its maximum health when you cast it.", "Seu pet recupera " .. percent .. "% da vida maxima dele ao usar a magia.",
		function(t) add(t, "petMend", percent) end)
end

function g.petAegis(slot, name, percent, seconds)
	return node(slot, "petaegis", "shield", name, 2, 30, "Your pet takes " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Seu pet recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.", function(t) petAegis(t, percent, seconds) end)
end

function g.petHaste(slot, name)
	return node(slot, "pethaste", "wing", name, 2, 30, "Your pet gains haste for 4 seconds when you cast it.", "Seu pet ganha haste por 4 segundos ao usar a magia.", function(t) t.petHaste = math.max(t.petHaste or 0, 4000) end)
end

-- =============================================================== SHOTS =========================================================================

-- --- 1. Swift Shot (spam shot) ----------------------------------------------------------------------------------------------------------------
-- glyph A Twin Shot (twin), glyph B Marking Shot (mark)
SpellTree.define("hunter/swift shot", {
	g.edge(1, "Keen Shot"), g.thrift(2, "Thrifty Shot"), g.markHit(3, "Eager Eye"),
	g.markHunter(4, "Hunter's Quarry"), g.focusFire(5, "Focused Fire"), g.ambush(6, "Prepared Ground"),

	branch("A", 7, "twinmore", "sword", "Harder Twin", "The second shot deals 15% more of the damage.", "O segundo tiro causa 15% a mais do dano.", function(t) t.twin = {mult = t.twin.mult + 0.15} end),
	branch("A", 8, "twindmg", "flame", "Heavier Shots", "The shots deal 10% more damage.", "Os tiros causam 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "volley", "star", "Double Volley", "The second shot deals 25% more of the damage and the shots deal 10% more.", "O segundo tiro causa 25% a mais do dano e os tiros causam 10% a mais.",
		function(t) t.twin = {mult = t.twin.mult + 0.25} mult(t, 1.1) end, true),

	branch("B", 10, "markmore", "mark", "Longer Marking", "The mark of the shot lasts 4 seconds longer.", "A marca do tiro dura 4 segundos a mais.", function(t) t.mark = {seconds = t.mark.seconds + 4} end),
	branch("B", 11, "markfocus", "burst", "Focusing Mark", "Hitting a marked prey gives 1 more point of Focus.", "Atingir uma presa marcada da 1 ponto a mais de Focus.", function(t) add(t, "focusPlus", 1) end),
	branch("B", 12, "sights", "star", "Sights On", "The mark of the shot lasts 6 seconds longer and gives 1 more point of Focus.", "A marca do tiro dura 6 segundos a mais e da 1 ponto a mais de Focus.",
		function(t) t.mark = {seconds = t.mark.seconds + 6} add(t, "focusPlus", 1) end, true)
}, {icon = "sword"})

-- --- 2. Mark Prey -----------------------------------------------------------------------------------------------------------------------------
-- glyph A Lingering Mark (long), glyph B Deep Mark (deep)
SpellTree.define("hunter/mark prey", {
	g.lengthen(1, "Lasting Mark"), g.thrift(2, "Thrifty Mark"), g.focusStart(3, "Eager Mark"),
	g.markMax(4, "Second Mark"), g.focusPlus(5, "Hungry Mark"), g.aegis(6, "Mark Aegis", 10, 6),

	branch("A", 7, "longmore", "wing", "Longer Mark", "The mark lasts 5 seconds longer.", "A marca dura 5 segundos a mais.", function(t) t.long = {seconds = t.long.seconds + 5} end),
	branch("A", 8, "longpct", "mark", "Sharper Mark", "The prey takes 3% more damage.", "A presa recebe 3% a mais de dano.", function(t) add(t, "markPlus", 3) end),
	branch("A", 9, "eternal", "star", "Eternal Mark", "The mark lasts 8 seconds longer and the prey takes 3% more damage.", "A marca dura 8 segundos a mais e a presa recebe 3% a mais de dano.",
		function(t) t.long = {seconds = t.long.seconds + 8} add(t, "markPlus", 3) end, true),

	branch("B", 10, "deepmore", "mark", "Deeper Mark", "The prey takes 3% more damage.", "A presa recebe 3% a mais de dano.", function(t) t.deep = {percent = t.deep.percent + 3} end),
	branch("B", 11, "deeplong", "wing", "Lasting Brand", "The mark lasts 5 seconds longer.", "A marca dura 5 segundos a mais.", function(t) add(t, "markLong", 5) end),
	branch("B", 12, "brand", "star", "Death Brand", "The prey takes 5% more damage and you can have 1 more mark at the same time.", "A presa recebe 5% a mais de dano e voce pode ter 1 marca a mais ao mesmo tempo.",
		function(t) t.deep = {percent = t.deep.percent + 5} add(t, "markMax", 1) end, true)
}, {icon = "mark"})

-- --- 3. Tame ----------------------------------------------------------------------------------------------------------------------------------
-- glyph A Patient Hand (patient), glyph B Calming Voice (patient)
SpellTree.define("hunter/tame", {
	g.thrift(1, "Thrifty Tame"), node(2, "tamechance", "burst", "Soft Hands", 1, 15, "+10 points of chance to tame.", "+10 pontos de chance de domar.", function(t) add(t, "tameBonus", 10) end), g.petMend(3, "Gentle Care", 10),
	node(4, "tamechance2", "burst", "Beast Whisperer", 2, 30, "+15 points of chance to tame.", "+15 pontos de chance de domar.", function(t) add(t, "tameBonus", 15) end), g.aegis(5, "Tame Aegis", 10, 6), g.rush(6, "Quick Hands"),

	branch("A", 7, "patmore", "burst", "More Patience", "+10 points of chance to tame.", "+10 pontos de chance de domar.", function(t) t.patient = {chance = t.patient.chance + 10} end),
	branch("A", 8, "patcare", "drop", "Caring Hand", "Your pet recovers 15% of its maximum health when you cast it.", "Seu pet recupera 15% da vida maxima dele ao usar a magia.", function(t) add(t, "petMend", 15) end),
	branch("A", 9, "friend", "star", "Friend of the Wild", "+15 points of chance to tame and you gain haste for 4 seconds.", "+15 pontos de chance de domar e voce ganha haste por 4 segundos.",
		function(t) t.patient = {chance = t.patient.chance + 15} t.rush = math.max(t.rush or 0, 4000) end, true),

	branch("B", 10, "calmmore", "burst", "Softer Voice", "+10 points of chance to tame.", "+10 pontos de chance de domar.", function(t) t.patient = {chance = t.patient.chance + 10} end),
	branch("B", 11, "calmmend", "drop", "Soothing Voice", "You heal 5% of your maximum health when you cast it.", "Voce cura 5% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 5) end),
	branch("B", 12, "lullaby", "star", "Wild Lullaby", "+15 points of chance to tame and you take 10% less damage for 6 seconds.", "+15 pontos de chance de domar e voce recebe 10% menos dano por 6 segundos.",
		function(t) t.patient = {chance = t.patient.chance + 15} aegis(t, 10, 6) end, true)
}, {icon = "star"})

-- --- 4. Eagle Eye -----------------------------------------------------------------------------------------------------------------------------
-- glyph A Far Sight (far), glyph B Keen Eye (keen)
SpellTree.define("hunter/eagle eye", {
	g.lengthen(1, "Lasting Eye"), g.thrift(2, "Thrifty Eye"), g.focusStart(3, "Sharp Eye"),
	node(4, "eagleamp", "flame", "Fiercer Eye", 2, 30, "You get +5% more damage while it lasts.", "Voce ganha +5% a mais de dano enquanto durar.", function(t) add(t, "eagleAmp", 5) end),
	g.aegis(5, "Eye Aegis", 10, 8), g.rush(6, "Swift Eye"),

	branch("A", 7, "farmore", "spread", "Farther Sight", "+1 sqm more of reach.", "+1 sqm a mais de alcance.", function(t) t.far = {range = t.far.range + 1} end),
	branch("A", 8, "faramp", "flame", "Sharper Sight", "You get +3% more damage while it lasts.", "Voce ganha +3% a mais de dano enquanto durar.", function(t) add(t, "eagleAmp", 3) end),
	branch("A", 9, "horizon", "star", "Beyond the Horizon", "+1 sqm more of reach and +3% more damage while it lasts.", "+1 sqm a mais de alcance e +3% a mais de dano enquanto durar.",
		function(t) t.far = {range = t.far.range + 1} add(t, "eagleAmp", 3) end, true),

	branch("B", 10, "keenmore", "burst", "Keener Eye", "+4% more critical chance.", "+4% a mais de chance de critico.", function(t) t.keen = {critical = t.keen.critical + 4} end),
	branch("B", 11, "keenlong", "wing", "Steady Eye", "The eye lasts 25% longer.", "O olho dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "falcon", "star", "Falcon's Eye", "+6% more critical chance and +3% more damage while it lasts.", "+6% a mais de chance de critico e +3% a mais de dano enquanto durar.",
		function(t) t.keen = {critical = t.keen.critical + 6} add(t, "eagleAmp", 3) end, true)
}, {icon = "bolt"})

-- --- 5. Impaling Shot -------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Impale (long), glyph B Deep Impale (deep)
SpellTree.define("hunter/impaling shot", {
	g.edge(1, "Keen Bolt"), g.thrift(2, "Thrifty Bolt"), g.focusStart(3, "Steady Aim"),
	g.focusPower(4, "Focused Bolt"), g.markHunter(5, "Hunter's Quarry"), g.ambush(6, "Prepared Ground"),

	branch("A", 7, "impalelong", "spread", "Longer Line", "The line is 1 sqm longer.", "A linha tem 1 sqm a mais.", function(t) t.long = {length = t.long.length + 1} end),
	branch("A", 8, "impaledmg", "flame", "Heavier Bolt", "The shot deals 10% more damage.", "O tiro causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "skewer", "star", "Skewering Line", "The line is 1 sqm longer and the shot deals 15% more damage.", "A linha tem 1 sqm a mais e o tiro causa 15% a mais de dano.",
		function(t) t.long = {length = t.long.length + 1} mult(t, 1.15) end, true),

	branch("B", 10, "deepmore", "sword", "Deeper Wound", "The shot deals 10% more damage.", "O tiro causa 10% a mais de dano.", function(t) t.deep = {damage = t.deep.damage + 0.1} end),
	branch("B", 11, "deepslow", "push", "Pinning Bolt", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("B", 12, "nailed", "star", "Nailed Down", "The shot deals 15% more damage and each enemy has a 20% chance to be stopped for 1 second.", "O tiro causa 15% a mais de dano e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.deep = {damage = t.deep.damage + 0.15} stun(t, 20, 1000) end, true)
}, {icon = "sword"})

-- --- 6. Hail of Bolts -------------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Hail (wide), glyph B Barrage (barrage)
SpellTree.define("hunter/hail of bolts", {
	g.edge(1, "Heavy Hail"), g.thrift(2, "Thrifty Hail"), g.manaHit(3, "Hail Sip"),
	g.focusPower(4, "Focused Hail"), g.packFury(5, "Pack Hail"), g.ambush(6, "Prepared Ground"),

	branch("A", 7, "widemore", "spread", "Wider Hail", "The area is 1 sqm bigger.", "A area tem 1 sqm a mais.", function(t) t.wide = {radius = t.wide.radius + 1} end),
	branch("A", 8, "widedmg", "flame", "Heavier Bolts", "The bolts deal 10% more damage.", "Os virotes causam 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "deluge", "star", "Deluge of Bolts", "The area is 1 sqm bigger and the bolts deal 15% more damage.", "A area tem 1 sqm a mais e os virotes causam 15% a mais de dano.",
		function(t) t.wide = {radius = t.wide.radius + 1} mult(t, 1.15) end, true),

	branch("B", 10, "barrmore", "burst", "Harder Waves", "Each wave deals 10% more of the damage.", "Cada onda causa 10% a mais do dano.", function(t) t.barrage = {hits = t.barrage.hits, mult = t.barrage.mult + 0.1} end),
	branch("B", 11, "barrslow", "push", "Pinning Waves", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("B", 12, "endless", "star", "Endless Barrage", "1 more wave and each wave deals 10% more of the damage.", "1 onda a mais e cada onda causa 10% a mais do dano.",
		function(t) t.barrage = {hits = t.barrage.hits + 1, mult = t.barrage.mult + 0.1} end, true)
}, {icon = "meteor"})

-- --- 7. Kill Shot -----------------------------------------------------------------------------------------------------------------------------
-- glyph A Execution (execute), glyph B Bounty (bounty)
SpellTree.define("hunter/kill shot", {
	g.edge(1, "Heavy Shot"), g.thrift(2, "Thrifty Shot"), g.focusStart(3, "Steady Aim"),
	g.focusPower(4, "Focused Kill"), g.markHunter(5, "Hunter's Quarry"), g.slain(6, "Trophy"),

	branch("A", 7, "execmore", "skull", "Wider Execution", "The damage doubles below 55% of the health.", "O dano dobra abaixo de 55% da vida.", function(t) t.execute = {threshold = t.execute.threshold + 10} end),
	branch("A", 8, "execdmg", "flame", "Heavier Execution", "The shot deals 10% more damage.", "O tiro causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "deathsentence", "star", "Death Sentence", "The damage doubles below 65% of the health and the shot deals 15% more.", "O dano dobra abaixo de 65% da vida e o tiro causa 15% a mais.",
		function(t) t.execute = {threshold = t.execute.threshold + 20} mult(t, 1.15) end, true),

	branch("B", 10, "bountymore", "star", "Richer Bounty", "You recover 10% more of your maximum mana when the shot kills.", "Voce recupera 10% a mais da sua mana maxima quando o tiro mata.", function(t) t.bounty = {percent = t.bounty.percent + 10} end),
	branch("B", 11, "bountymend", "drop", "Bounty of Blood", "You heal 5% of your maximum health when you cast it.", "Voce cura 5% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 5) end),
	branch("B", 12, "headhunter", "star", "Head Hunter", "You recover 15% more of your maximum mana when the shot kills and the shot deals 10% more.", "Voce recupera 15% a mais da sua mana maxima quando o tiro mata e o tiro causa 10% a mais.",
		function(t) t.bounty = {percent = t.bounty.percent + 15} mult(t, 1.1) end, true)
}, {icon = "skull"})

-- =============================================================== TRAPS =========================================================================

-- --- 8. Snare Trap ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Net (wide), glyph B Barbed Net (barbs)
SpellTree.define("hunter/snare trap", {
	g.edge(1, "Sharp Snare"), g.thrift(2, "Thrifty Snare"), g.trapLong(3, "Lasting Snare"),
	g.trapMore(4, "Extra Snare"), g.trapMax(5, "Snare Field"), g.trapStun(6, "Stunning Snare"),

	branch("A", 7, "widemore", "spread", "Wider Net", "The net snares 1 sqm further.", "A rede prende 1 sqm a mais.", function(t) t.wide = {radius = t.wide.radius + 1} end),
	branch("A", 8, "widedmg", "flame", "Heavier Net", "The trap deals 15% more damage.", "A armadilha causa 15% a mais de dano.", function(t) mult(t, 1.15) end),
	branch("A", 9, "trawl", "star", "Trawling Net", "The net snares 1 sqm further and the trap deals 15% more damage.", "A rede prende 1 sqm a mais e a armadilha causa 15% a mais de dano.",
		function(t) t.wide = {radius = t.wide.radius + 1} mult(t, 1.15) end, true),

	branch("B", 10, "barbmore", "crack", "Sharper Barbs", "The bleeding is 30% of the hit bigger.", "O sangramento e 30% do golpe maior.", function(t) t.barbs = {percent = t.barbs.percent + 30} end),
	branch("B", 11, "barbdmg", "flame", "Heavier Barbs", "The trap deals 15% more damage.", "A armadilha causa 15% a mais de dano.", function(t) mult(t, 1.15) end),
	branch("B", 12, "razor", "star", "Razor Net", "The bleeding is 50% of the hit bigger and the trap deals 15% more.", "O sangramento e 50% do golpe maior e a armadilha causa 15% a mais.",
		function(t) t.barbs = {percent = t.barbs.percent + 50} mult(t, 1.15) end, true)
}, {icon = "spread"})

-- --- 9. Spike Trap ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Spikes (deep), glyph B Venom Spikes (venom)
SpellTree.define("hunter/spike trap", {
	g.edge(1, "Sharp Spikes"), g.thrift(2, "Thrifty Spikes"), g.trapQuick(3, "Hair Trigger"),
	g.trapMore(4, "Extra Spikes"), g.markHunter(5, "Hunter's Quarry"), g.hunger(6, "Finishing Spikes"),

	branch("A", 7, "deepmore", "sword", "Deeper Spikes", "The hit deals 15% more damage.", "O golpe causa 15% a mais de dano.", function(t) t.deep = {damage = t.deep.damage + 0.15} end),
	branch("A", 8, "deepslow", "push", "Crippling Spikes", "The monsters next to the trap are slowed by 30% for 2 seconds.", "Os monstros ao lado da armadilha ficam 30% mais lentos por 2 segundos.", function(t) slowAll(t, 0.3, 2) end),
	branch("A", 9, "impaler", "star", "Impaler", "The hit deals 25% more damage and the monsters next to the trap have a 20% chance to be stopped for 1 second.", "O golpe causa 25% a mais de dano e os monstros ao lado da armadilha tem 20% de chance de ficar parados por 1 segundo.",
		function(t) t.deep = {damage = t.deep.damage + 0.25} stun(t, 20, 1000) end, true),

	branch("B", 10, "venommore", "crack", "Stronger Venom", "The poison is 30% of the hit bigger.", "O veneno e 30% do golpe maior.", function(t) t.venom = {percent = t.venom.percent + 30} end),
	branch("B", 11, "venomdmg", "flame", "Heavier Spikes", "The hit deals 10% more damage.", "O golpe causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "toxic", "star", "Toxic Spikes", "The poison is 50% of the hit bigger and the hit deals 15% more damage.", "O veneno e 50% do golpe maior e o golpe causa 15% a mais de dano.",
		function(t) t.venom = {percent = t.venom.percent + 50} mult(t, 1.15) end, true)
}, {icon = "crack"})

-- --- 10. Frost Trap ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Deep Frost (deep), glyph B Brittle Frost (brittle)
SpellTree.define("hunter/frost trap", {
	g.edge(1, "Biting Frost"), g.salvage(2, "Frost Salvage"), g.trapLong(3, "Lasting Frost"),
	g.trapMore(4, "Extra Frost"), g.markHunter(5, "Hunter's Quarry"), g.trapMax(6, "Frozen Field"),

	branch("A", 7, "frostmore", "spread", "Wider Frost", "The frost covers 1 more sqm.", "O gelo cobre 1 sqm a mais.", function(t) t.deep = {radius = t.deep.radius + 1} end),
	branch("A", 8, "frostdmg", "flame", "Harder Frost", "The trap deals 15% more damage.", "A armadilha causa 15% a mais de dano.", function(t) mult(t, 1.15) end),
	branch("A", 9, "glacier", "star", "Glacier", "The frost covers 1 more sqm and the trap deals 15% more damage.", "O gelo cobre 1 sqm a mais e a armadilha causa 15% a mais de dano.",
		function(t) t.deep = {radius = t.deep.radius + 1} mult(t, 1.15) end, true),

	branch("B", 10, "brittlemore", "crack", "More Brittle", "The monsters take 5% more damage.", "Os monstros recebem 5% a mais de dano.", function(t) t.brittle = {percent = t.brittle.percent + 5} end),
	branch("B", 11, "brittledmg", "flame", "Harder Frost", "The trap deals 10% more damage.", "A armadilha causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "shatter", "star", "Shattering Frost", "The monsters take 8% more damage and the trap deals 15% more.", "Os monstros recebem 8% a mais de dano e a armadilha causa 15% a mais.",
		function(t) t.brittle = {percent = t.brittle.percent + 8} mult(t, 1.15) end, true)
}, {icon = "crack"})

-- --- 11. Fire Trap ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Blaze (wide), glyph B Long Blaze (long)
SpellTree.define("hunter/fire trap", {
	g.edge(1, "Hot Fire"), g.thrift(2, "Thrifty Fire"), g.trapLong(3, "Lasting Fire"),
	g.trapMore(4, "Extra Fire"), g.trapSlow(5, "Smoke Trap"), g.trapMax(6, "Fire Field"),

	branch("A", 7, "blazemore", "spread", "Wider Blaze", "The fire covers 1 more sqm.", "O fogo cobre 1 sqm a mais.", function(t) t.wide = {radius = t.wide.radius + 1} end),
	branch("A", 8, "blazedmg", "flame", "Hotter Blaze", "The fire deals 15% more damage.", "O fogo causa 15% a mais de dano.", function(t) mult(t, 1.15) end),
	branch("A", 9, "inferno", "star", "Inferno Trap", "The fire covers 1 more sqm and deals 15% more damage.", "O fogo cobre 1 sqm a mais e causa 15% a mais de dano.",
		function(t) t.wide = {radius = t.wide.radius + 1} mult(t, 1.15) end, true),

	branch("B", 10, "pulsemore", "wing", "Longer Blaze", "The ground burns for 2 more seconds.", "O chao queima por 2 segundos a mais.", function(t) t.long = {pulses = t.long.pulses + 2} end),
	branch("B", 11, "pulsedmg", "flame", "Hotter Embers", "The fire deals 10% more damage.", "O fogo causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "wildfire", "star", "Wildfire", "The ground burns for 3 more seconds and the fire deals 15% more damage.", "O chao queima por 3 segundos a mais e o fogo causa 15% a mais de dano.",
		function(t) t.long = {pulses = t.long.pulses + 3} mult(t, 1.15) end, true)
}, {icon = "flame"})

-- --- 12. Poison Trap --------------------------------------------------------------------------------------------------------------------------
-- glyph A Thick Cloud (thick), glyph B Corrosive Cloud (corrosive)
SpellTree.define("hunter/poison trap", {
	g.edge(1, "Strong Poison"), g.salvage(2, "Poison Salvage"), g.trapQuick(3, "Hair Trigger"),
	g.trapMore(4, "Extra Cloud"), g.markHunter(5, "Hunter's Quarry"), g.trapSlow(6, "Choking Cloud"),

	branch("A", 7, "thickmore", "spread", "Thicker Cloud", "The cloud covers 1 more sqm.", "A nuvem cobre 1 sqm a mais.", function(t) t.thick = {radius = t.thick.radius + 1} end),
	branch("A", 8, "thickdmg", "flame", "Stronger Cloud", "The trap deals 15% more damage.", "A armadilha causa 15% a mais de dano.", function(t) mult(t, 1.15) end),
	branch("A", 9, "miasma", "star", "Miasma", "The cloud covers 1 more sqm and the trap deals 15% more damage.", "A nuvem cobre 1 sqm a mais e a armadilha causa 15% a mais de dano.",
		function(t) t.thick = {radius = t.thick.radius + 1} mult(t, 1.15) end, true),

	branch("B", 10, "corrmore", "crack", "More Corrosive", "The monsters take 4% more damage.", "Os monstros recebem 4% a mais de dano.", function(t) t.corrosive = {percent = t.corrosive.percent + 4} end),
	branch("B", 11, "corrdmg", "flame", "Stronger Poison", "The trap deals 10% more damage.", "A armadilha causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "acid", "star", "Acid Cloud", "The monsters take 6% more damage and the trap deals 15% more.", "Os monstros recebem 6% a mais de dano e a armadilha causa 15% a mais.",
		function(t) t.corrosive = {percent = t.corrosive.percent + 6} mult(t, 1.15) end, true)
}, {icon = "drop"})

-- --- 13. Shock Trap ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Static Web (web), glyph B Forked Shock (forked)
SpellTree.define("hunter/shock trap", {
	g.edge(1, "Strong Shock"), g.thrift(2, "Thrifty Shock"), g.salvage(3, "Shock Salvage"),
	g.trapMore(4, "Extra Shock"), g.trapMax(5, "Shock Field"), g.hunger(6, "Finishing Shock"),

	branch("A", 7, "webmore", "wing", "Longer Web", "The paralysis lasts 1 second longer.", "A paralisia dura 1 segundo a mais.", function(t) t.web = {ms = t.web.ms + 1000} end),
	branch("A", 8, "webdmg", "flame", "Stronger Web", "The trap deals 15% more damage.", "A armadilha causa 15% a mais de dano.", function(t) mult(t, 1.15) end),
	branch("A", 9, "tangle", "star", "Tangling Web", "The paralysis lasts 1.5 seconds longer and the trap deals 15% more damage.", "A paralisia dura 1,5 segundo a mais e a armadilha causa 15% a mais de dano.",
		function(t) t.web = {ms = t.web.ms + 1500} mult(t, 1.15) end, true),

	branch("B", 10, "forkmore", "bolt", "More Forks", "The discharge jumps to 1 more enemy.", "A descarga salta para 1 inimigo a mais.", function(t) t.forked = {jumps = t.forked.jumps + 1} end),
	branch("B", 11, "forkdmg", "flame", "Stronger Discharge", "The trap deals 10% more damage.", "A armadilha causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "storm", "star", "Chain Storm", "The discharge jumps to 2 more enemies and the trap deals 10% more damage.", "A descarga salta para 2 inimigos a mais e a armadilha causa 10% a mais de dano.",
		function(t) t.forked = {jumps = t.forked.jumps + 2} mult(t, 1.1) end, true)
}, {icon = "bolt"})

-- --- 14. Lure Trap ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Far Lure (long), glyph B Armored Lure (armor)
SpellTree.define("hunter/lure trap", {
	g.thrift(1, "Thrifty Lure"), g.trapLong(2, "Lasting Lure"), g.petMend(3, "Pet Comfort", 10),
	g.petAegis(4, "Armored Companion", 10, 6), g.petHaste(5, "Eager Companion"), g.trapMax(6, "Lure Field"),

	branch("A", 7, "lurelong", "spread", "Farther Lure", "The lure reaches 1 more sqm.", "O chamariz alcanca 1 sqm a mais.", function(t) t.long = {radius = t.long.radius + 1} end),
	branch("A", 8, "luremend", "drop", "Comforting Lure", "Your pet recovers 10% of its maximum health when you cast it.", "Seu pet recupera 10% da vida maxima dele ao usar a magia.", function(t) add(t, "petMend", 10) end),
	branch("A", 9, "siren", "star", "Siren Call", "The lure reaches 2 more sqm and your pet recovers 10% of its maximum health.", "O chamariz alcanca 2 sqm a mais e seu pet recupera 10% da vida maxima dele.",
		function(t) t.long = {radius = t.long.radius + 2} add(t, "petMend", 10) end, true),

	branch("B", 10, "armormore", "shield", "Thicker Armor", "Your pet takes 10% less damage more.", "Seu pet recebe 10% menos dano a mais.", function(t) t.armor = {percent = t.armor.percent + 10} end),
	branch("B", 11, "armorhaste", "wing", "Rushing Armor", "Your pet gains haste for 3 seconds when you cast it.", "Seu pet ganha haste por 3 segundos ao usar a magia.", function(t) t.petHaste = math.max(t.petHaste or 0, 3000) end),
	branch("B", 12, "bulwark", "star", "Pack Bulwark", "Your pet takes 15% less damage more and recovers 15% of its maximum health.", "Seu pet recebe 15% menos dano a mais e recupera 15% da vida maxima dele.",
		function(t) t.armor = {percent = t.armor.percent + 15} add(t, "petMend", 15) end, true)
}, {icon = "shield"})

-- --- 15. Blast Trap ---------------------------------------------------------------------------------------------------------------------------
-- glyph A Big Blast (big), glyph B Chain Reaction (chain)
SpellTree.define("hunter/blast trap", {
	g.edge(1, "Big Charge"), g.thrift(2, "Thrifty Charge"), g.trapLong(3, "Lasting Charge"),
	g.trapMore(4, "Extra Charge"), g.trapMax(5, "Blast Field"), g.markHunter(6, "Hunter's Quarry"),

	branch("A", 7, "bigmore", "spread", "Bigger Blast", "The explosion covers 1 more sqm.", "A explosao cobre 1 sqm a mais.", function(t) t.big = {radius = t.big.radius + 1} end),
	branch("A", 8, "bigdmg", "flame", "Harder Blast", "The trap deals 15% more damage.", "A armadilha causa 15% a mais de dano.", function(t) mult(t, 1.15) end),
	branch("A", 9, "demolition", "star", "Demolition", "The explosion covers 1 more sqm and the trap deals 15% more damage.", "A explosao cobre 1 sqm a mais e a armadilha causa 15% a mais de dano.",
		function(t) t.big = {radius = t.big.radius + 1} mult(t, 1.15) end, true),

	branch("B", 10, "chainmore", "burst", "Longer Chain", "The traps it sets off deal 30% more damage.", "As armadilhas que ela detona causam 30% a mais de dano.", function(t) t.chain = {damage = t.chain.damage + 0.3} end),
	branch("B", 11, "chaindmg", "flame", "Harder Blast", "The trap deals 10% more damage.", "A armadilha causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "cascade", "star", "Cascade", "The traps it sets off deal 50% more damage and the trap deals 10% more.", "As armadilhas que ela detona causam 50% a mais de dano e a armadilha causa 10% a mais.",
		function(t) t.chain = {damage = t.chain.damage + 0.5} mult(t, 1.1) end, true)
}, {icon = "burst"})

-- =============================================================== PET ===========================================================================

-- --- 16. Pet Skill 1 --------------------------------------------------------------------------------------------------------------------------
-- glyph A Empowered Ability (power), glyph B Bonded Strike (leech)
SpellTree.define("hunter/pet skill 1", {
	g.edge(1, "Fierce Ability"), g.thrift(2, "Thrifty Ability"), g.petMend(3, "Pet Comfort", 10),
	g.markHunter(4, "Hunter's Quarry"), g.packFury(5, "Pack Fury"), g.petAegis(6, "Armored Companion", 10, 6),

	branch("A", 7, "powermore", "flame", "Stronger Ability", "The ability is 10% stronger.", "A habilidade e 10% mais forte.", function(t) t.power = {mult = t.power.mult + 0.1} end),
	branch("A", 8, "powerslow", "push", "Crippling Ability", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "alpha", "star", "Alpha Ability", "The ability is 15% stronger and each enemy has a 20% chance to be stopped for 1 second.", "A habilidade e 15% mais forte e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.power = {mult = t.power.mult + 0.15} stun(t, 20, 1000) end, true),

	branch("B", 10, "leechmore", "drop", "Deeper Bond", "You recover 10% more of the damage the ability does.", "Voce recupera 10% a mais do dano que a habilidade causa.", function(t) t.leech = {percent = t.leech.percent + 10} end),
	branch("B", 11, "leechsede", "drop", "Mending Bond", "You heal 4% of your maximum health when you cast it.", "Voce cura 4% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 4) end),
	branch("B", 12, "soulbond", "star", "Soul Bond", "You recover 15% more of the damage and the ability is 10% stronger.", "Voce recupera 15% a mais do dano e a habilidade e 10% mais forte.",
		function(t) t.leech = {percent = t.leech.percent + 15} mult(t, 1.1) end, true)
}, {icon = "star"})

-- --- 17. Pet Skill 2 --------------------------------------------------------------------------------------------------------------------------
-- glyph A Empowered Ability (power), glyph B Echo (echo)
SpellTree.define("hunter/pet skill 2", {
	g.edge(1, "Fierce Ability"), g.thrift(2, "Thrifty Ability"), g.sede(3, "Ability Siphon"),
	g.markHunter(4, "Hunter's Quarry"), g.packFury(5, "Pack Fury"), g.petHaste(6, "Eager Companion"),

	branch("A", 7, "powermore", "flame", "Stronger Ability", "The ability is 10% stronger.", "A habilidade e 10% mais forte.", function(t) t.power = {mult = t.power.mult + 0.1} end),
	branch("A", 8, "powerslow", "push", "Crippling Ability", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "alpha", "star", "Alpha Ability", "The ability is 15% stronger and each enemy has a 20% chance to be stopped for 1 second.", "A habilidade e 15% mais forte e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.power = {mult = t.power.mult + 0.15} stun(t, 20, 1000) end, true),

	branch("B", 10, "echomore", "burst", "Louder Echo", "The repeat has 15% more of the strength.", "A repeticao tem 15% a mais da forca.", function(t) t.echo = {mult = t.echo.mult + 0.15} end),
	branch("B", 11, "echodmg", "flame", "Harder Ability", "The ability deals 10% more damage.", "A habilidade causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "chorus", "star", "Chorus of the Wild", "The repeat has 25% more of the strength and the ability deals 10% more damage.", "A repeticao tem 25% a mais da forca e a habilidade causa 10% a mais de dano.",
		function(t) t.echo = {mult = t.echo.mult + 0.25} mult(t, 1.1) end, true)
}, {icon = "burst"})

-- --- 18. Pet Skill 3 --------------------------------------------------------------------------------------------------------------------------
-- glyph A Empowered Ability (power), glyph B Echo (echo)
SpellTree.define("hunter/pet skill 3", {
	g.edge(1, "Fierce Ability"), g.thrift(2, "Thrifty Ability"), g.manaHit(3, "Ability Sip"),
	g.markHunter(4, "Hunter's Quarry"), g.packFury(5, "Pack Fury"), g.hunger(6, "Finishing Ability"),

	branch("A", 7, "powermore", "flame", "Stronger Ability", "The ability is 10% stronger.", "A habilidade e 10% mais forte.", function(t) t.power = {mult = t.power.mult + 0.1} end),
	branch("A", 8, "powerslow", "push", "Crippling Ability", "The enemies hit are slowed by 20% for 2 seconds.", "Os inimigos atingidos ficam 20% mais lentos por 2 segundos.", function(t) slowAll(t, 0.2, 2) end),
	branch("A", 9, "alpha", "star", "Alpha Ability", "The ability is 15% stronger and each enemy has a 20% chance to be stopped for 1 second.", "A habilidade e 15% mais forte e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.power = {mult = t.power.mult + 0.15} stun(t, 20, 1000) end, true),

	branch("B", 10, "echomore", "burst", "Louder Echo", "The repeat has 15% more of the strength.", "A repeticao tem 15% a mais da forca.", function(t) t.echo = {mult = t.echo.mult + 0.15} end),
	branch("B", 11, "echodmg", "flame", "Harder Ability", "The ability deals 10% more damage.", "A habilidade causa 10% a mais de dano.", function(t) mult(t, 1.1) end),
	branch("B", 12, "chorus", "star", "Chorus of the Wild", "The repeat has 25% more of the strength and the ability deals 10% more damage.", "A repeticao tem 25% a mais da forca e a habilidade causa 10% a mais de dano.",
		function(t) t.echo = {mult = t.echo.mult + 0.25} mult(t, 1.1) end, true)
}, {icon = "meteor"})

-- --- 19. Pet Heal -----------------------------------------------------------------------------------------------------------------------------
-- glyph A Greater Heal (great), glyph B Shared Heal (share)
SpellTree.define("hunter/pet heal", {
	g.heal(1, "Deeper Heal"), g.thrift(2, "Thrifty Heal"), g.selfMend(3, "Shared Comfort", 4),
	g.petAegis(4, "Healing Aegis", 10, 6), g.petHaste(5, "Eager Companion"), g.aegis(6, "Caring Aegis", 10, 6),

	branch("A", 7, "greatmore", "drop", "Bigger Heal", "The heal is 10% of the maximum health of the pet bigger.", "A cura e 10% da vida maxima do pet maior.", function(t) t.great = {percent = t.great.percent + 10} end),
	branch("A", 8, "greatheal", "drop", "Warm Heal", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("A", 9, "revive", "star", "Wild Revival", "The heal is 15% of the maximum health of the pet bigger and your pet takes 10% less damage for 6 seconds.", "A cura e 15% da vida maxima do pet maior e seu pet recebe 10% menos dano por 6 segundos.",
		function(t) t.great = {percent = t.great.percent + 15} petAegis(t, 10, 6) end, true),

	branch("B", 10, "sharemore", "drop", "Deeper Sharing", "You are healed 10% more of the maximum health of the pet.", "Voce e curado em 10% a mais da vida maxima do pet.", function(t) t.share = {percent = t.share.percent + 10} end),
	branch("B", 11, "shareheal", "drop", "Warm Sharing", "The heal is 10% bigger.", "A cura e 10% maior.", function(t) heals(t, 1.1) end),
	branch("B", 12, "kinship", "star", "Kinship", "You are healed 15% more of the maximum health of the pet and you take 10% less damage for 6 seconds.", "Voce e curado em 15% a mais da vida maxima do pet e recebe 10% menos dano por 6 segundos.",
		function(t) t.share = {percent = t.share.percent + 15} aegis(t, 10, 6) end, true)
}, {icon = "drop"})

-- --- 20. Pack Tactics -------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Pact (long), glyph B Deep Pact (deep)
SpellTree.define("hunter/pack tactics", {
	g.thrift(1, "Thrifty Pact"), g.lengthen(2, "Lasting Pact"), g.petMend(3, "Pack Comfort", 10),
	g.petHaste(4, "Pack Rush"), g.rush(5, "Hunter's Rush"), g.focusStart(6, "Pack Focus"),

	branch("A", 7, "pactlong", "wing", "Longer Pact", "The pact lasts 2 seconds longer.", "O pacto dura 2 segundos a mais.", function(t) t.long = {ms = t.long.ms + 2000} end),
	branch("A", 8, "pactmend", "drop", "Healing Pact", "Your pet recovers 10% of its maximum health when you cast it.", "Seu pet recupera 10% da vida maxima dele ao usar a magia.", function(t) add(t, "petMend", 10) end),
	branch("A", 9, "pride", "star", "Pride of the Pack", "The pact lasts 3 seconds longer and you gain haste for 4 seconds.", "O pacto dura 3 segundos a mais e voce ganha haste por 4 segundos.",
		function(t) t.long = {ms = t.long.ms + 3000} t.rush = math.max(t.rush or 0, 4000) end, true),

	branch("B", 10, "deepmore", "shield", "Deeper Pact", "5% less damage more.", "5% menos dano a mais.", function(t) t.deep = {percent = t.deep.percent + 5} end),
	branch("B", 11, "deepmend", "drop", "Mending Pact", "You heal 5% of your maximum health when you cast it.", "Voce cura 5% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 5) end),
	branch("B", 12, "ironpack", "star", "Iron Pack", "8% less damage more and your pet gains haste for 3 seconds.", "8% menos dano a mais e seu pet ganha haste por 3 segundos.",
		function(t) t.deep = {percent = t.deep.percent + 8} t.petHaste = math.max(t.petHaste or 0, 3000) end, true)
}, {icon = "shield"})

-- --- 21. Wild Bond ----------------------------------------------------------------------------------------------------------------------------
-- glyph A Long Bond (long), glyph B Savage Bond (savage)
SpellTree.define("hunter/wild bond", {
	g.thrift(1, "Thrifty Bond"), g.lengthen(2, "Lasting Bond"), g.focusStart(3, "Bond Focus"),
	node(4, "bondplus", "flame", "Fiercer Bond", 2, 30, "The bond gives 5% more damage (25% instead of 20%).", "O vinculo da 5% a mais de dano (25% em vez de 20%).", function(t) add(t, "bondBonus", 5) end),
	g.aegis(5, "Bond Aegis", 10, 8), g.petMend(6, "Bond Comfort", 10, 2),

	branch("A", 7, "bondlong", "wing", "Longer Bond", "The bond lasts 2 seconds longer.", "O vinculo dura 2 segundos a mais.", function(t) t.long = {ms = t.long.ms + 2000} end),
	branch("A", 8, "bonddmg", "flame", "Fiercer Bond", "The bond gives 5% more damage.", "O vinculo da 5% a mais de dano.", function(t) add(t, "bondBonus", 5) end),
	branch("A", 9, "primal", "star", "Primal Bond", "The bond lasts 3 seconds longer and gives 5% more damage.", "O vinculo dura 3 segundos a mais e da 5% a mais de dano.",
		function(t) t.long = {ms = t.long.ms + 3000} add(t, "bondBonus", 5) end, true),

	branch("B", 10, "savagemore", "burst", "Wilder Bond", "+5% more critical chance.", "+5% a mais de chance de critico.", function(t) t.savage = {critical = t.savage.critical + 5} end),
	branch("B", 11, "savagemend", "drop", "Savage Mending", "You heal 5% of your maximum health when you cast it.", "Voce cura 5% da sua vida maxima ao usar a magia.", function(t) add(t, "selfMend", 5) end),
	branch("B", 12, "feral", "star", "Feral Bond", "+8% more critical chance and the bond gives 5% more damage.", "+8% a mais de chance de critico e o vinculo da 5% a mais de dano.",
		function(t) t.savage = {critical = t.savage.critical + 8} add(t, "bondBonus", 5) end, true)
}, {icon = "star"})
