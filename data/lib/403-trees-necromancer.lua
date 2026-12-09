-- Skill trees of the 23 Necromancer spells (keys "necromancer/<script>"; the Lich shares them). Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Necromancer different: the SUMMONS (the army), the SOUL, the CORPSES and death / poison. The nodes write the GENERIC
-- fields described in data/lib/373-necromancer.lua ("Tree: generic fields"): the scripts of the spells call Necro.cast / Necro.strike, the
-- summons read the fields of the spell that raised them. The damage of the spells is the `damage` field (SpellBalance) plus three DYNAMIC nodes:
--   legion = {percent, max}    +percent% damage for each summon you have (up to max)
--   soulful = {percent, per}   +percent% damage for every `per` soul you have
--   lone = x                   x times the damage while you have no summon
-- (Glyphs.multiplier is extended below to read them.)
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "legion", "soulful", "lone", "thrift", "mend", "soulCast", "summonMend", "summonGuard", "summonHaste", "lengthen",
	"shred", "slowAll", "stunAll", "poisonOn", "manaHit", "sede", "feedAll", "soulHit", "slain",
	"vitality", "regen", "summonDamage", "soulSave", "corpseSave", "summonArmor", "bornGuard", "bornHaste", "pack", "summonSlow", "summonPoison",
	"summonLeech", "summonShred", "burstDamage",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"taunt", "pierce", "slow", "twin", "resist", "drain", "burst", "mana", "feed", "cloud", "wide", "reap", "poison", "push", "ticks", "buff", "party",
	"turns", "share", "armor", "later", "spikes", "frenzy", "leech", "refund", "heal", "healing", "radius", "link", "haste", "guard", "selfHeal",
	"summonHeal", "execute", "soul", "tauntRadius", "blast", "chain", "count", "duration"}) do
	SpellTree.knownFields[name] = true
end

-- dynamic damage nodes: SpellBalance (and Necro.damageValues) ask Glyphs.multiplier for the damage of every spell
local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(kind == "damage" and type(key) == "string" and key:sub(1, 12) == "necromancer/") then
		local glyph = Glyphs.get(cid, key)
		if(glyph and (glyph.legion or glyph.soulful or glyph.lone)) then
			local summons = #Necro.summons(cid, false, true)
			if(glyph.legion) then
				value = value * (1 + glyph.legion.percent / 100 * math.min(summons, glyph.legion.max))
			end

			if(glyph.soulful) then
				value = value * (1 + glyph.soulful.percent / 100 * math.floor(getPlayerSoul(cid) / glyph.soulful.per))
			end

			if(glyph.lone and summons == 0) then
				value = value * glyph.lone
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
local function lengthen(t) t.lengthen = (t.lengthen or 1) + 0.25 end
local function sdamage(t, factor) t.summonDamage = (t.summonDamage or 1) * factor end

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

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.damage(slot, name)
	return node(slot, "edge", "skull", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.", function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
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

function g.shred(slot, name, tier)
	local percent, seconds = tier == 1 and 8 or 10, tier == 1 and 6 or 8
	return node(slot, "shred", "crack", name, tier, tier == 1 and 15 or 30,
		"The monsters hit lose " .. percent .. "% death, poison and physical resistance for " .. seconds .. " seconds.",
		"Os monstros atingidos perdem " .. percent .. "% de resistencia a morte, veneno e fisico por " .. seconds .. " segundos.", function(t) shred(t, percent, seconds) end)
end

function g.slow(slot, name, percent, seconds)
	return node(slot, "slow", "crack", name, 1, 15, "The enemies hit are slowed by " .. math.floor(percent * 100) .. "% for " .. seconds .. " seconds.",
		"Os inimigos atingidos ficam " .. math.floor(percent * 100) .. "% mais lentos por " .. seconds .. " segundos.", function(t) slowAll(t, percent, seconds) end)
end

function g.stun(slot, name, chance, ms)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a " .. chance .. "% chance to be stopped for " .. (ms / 1000) .. " second" .. (ms > 1000 and "s" or "") .. ".",
		"Cada inimigo atingido tem " .. chance .. "% de chance de ficar parado por " .. (ms / 1000) .. " segundo" .. (ms > 1000 and "s" or "") .. ".", function(t) stun(t, chance, ms) end)
end

function g.feed(slot, name)
	return node(slot, "feed", "drop", name, 1, 15, "Your summons recover 2% of their health for each enemy hit (up to 5).",
		"Seus summons recuperam 2% da vida por inimigo atingido (ate 5).", function(t) t.feedAll = {percent = 2, targets = 5} end)
end

function g.poisonOn(slot, name)
	return node(slot, "toxin", "drop", name, 1, 15, "The enemies hit are poisoned for 4 seconds.", "Os inimigos atingidos sao envenenados por 4 segundos.",
		function(t) t.poisonOn = {ticks = 4, mult = 1} end)
end

function g.legion(slot, name)
	return node(slot, "legion", "spread", name, 2, 30, "+4% damage for each summon you have (up to 5).", "+4% de dano por summon que voce tiver (ate 5).",
		function(t) t.legion = {percent = 4, max = 5} end)
end

function g.soulful(slot, name)
	return node(slot, "soulful", "star", name, 2, 30, "+3% damage for every 5 soul you have.", "+3% de dano a cada 5 soul que voce tiver.",
		function(t) t.soulful = {percent = 3, per = 5} end)
end

function g.lone(slot, name)
	return node(slot, "lone", "mark", name, 2, 30, "+30% damage while you have no summon.", "+30% de dano enquanto voce nao tiver summon.", function(t) t.lone = 1.3 end)
end

function g.soulHit(slot, name)
	return node(slot, "soulhit", "burst", name, 2, 30, "25% chance of 1 soul when the spell hits an enemy.", "25% de chance de 1 soul quando a magia atinge um inimigo.",
		function(t) t.soulHit = {chance = 25, amount = 1, targets = 1} end)
end

function g.slain(slot, name)
	return node(slot, "harvest", "skull", name, 2, 30, "Each kill with the spell gives 1 soul.", "Cada morte com a magia da 1 soul.", function(t) t.slain = {soul = 1, mana = t.slain and t.slain.mana, heal = t.slain and t.slain.heal} end)
end

function g.lengthen(slot, name)
	return node(slot, "lengthen", "wing", name, 1, 15, "The buffs of the spell last 25% longer.", "Os buffs da magia duram 25% mais.", function(t) lengthen(t) end)
end

function g.mend(slot, name, percent, tier)
	return node(slot, "mend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "mend", percent) end)
end

function g.soulCast(slot, name, chance, tier)
	return node(slot, "soulcast", "burst", name, tier or 1, tier == 2 and 30 or 15, chance .. "% chance of 1 soul when you cast it.", chance .. "% de chance de 1 soul ao usar a magia.",
		function(t) t.soulCast = {chance = chance, amount = 1} end)
end

function g.summonMend(slot, name, percent, tier)
	return node(slot, "bonemend", "drop", name, tier or 1, tier == 2 and 30 or 15, "Your summons recover " .. percent .. "% of their health when you cast it.",
		"Seus summons recuperam " .. percent .. "% da vida quando voce usa a magia.", function(t) add(t, "summonMend", percent) end)
end

function g.summonGuard(slot, name, percent, seconds)
	return node(slot, "guard", "shield", name, 2, 30, "Your summons take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Seus summons recebem " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.",
		function(t) t.summonGuard = {percent = (t.summonGuard and t.summonGuard.percent or 0) + percent, duration = seconds * 1000} end)
end

function g.summonHaste(slot, name, seconds)
	return node(slot, "haste", "wing", name, 2, 30, "Your summons gain haste for " .. seconds .. " seconds after the cast.", "Seus summons ganham haste por " .. seconds .. " segundos depois de usar.",
		function(t) t.summonHaste = math.max(t.summonHaste or 0, seconds * 1000) end)
end

-- summons: the nodes of the spells that raise them -------------------------------------------------------------------------------------------
function g.vitality(slot, name)
	return node(slot, "vitality", "shield", name, 1, 15, "The summon is raised with 20% more health.", "O summon nasce com 20% mais vida.", function(t) t.vitality = (t.vitality or 1) + 0.2 end)
end

function g.sdamage(slot, name)
	return node(slot, "fangs", "sword", name, 1, 15, "The summon deals 10% more damage.", "O summon causa 10% a mais de dano.", function(t) sdamage(t, 1.1) end)
end

function g.regen(slot, name)
	return node(slot, "regen", "drop", name, 1, 15, "The summon recovers 0.5% of its health every second.", "O summon recupera 0,5% da vida por segundo.", function(t) add(t, "regen", 0.5) end)
end

function g.soulSave(slot, name)
	return node(slot, "soulsave", "burst", name, 1, 15, "+15% chance of not spending the soul when you raise it.", "+15% de chance de nao gastar o soul ao invocar.", function(t) add(t, "soulSave", 15) end)
end

function g.corpse(slot, name)
	return node(slot, "corpse", "mark", name, 1, 15, "25% chance of the corpse staying where it is when you raise the summon.", "25% de chance do corpo continuar no lugar quando voce invoca o summon.",
		function(t) add(t, "corpseSave", 25) end)
end

function g.armor(slot, name)
	return node(slot, "armor", "shield", name, 2, 30, "The summon has 15% physical resistance.", "O summon tem 15% de resistencia fisica.", function(t) t.summonArmor = (t.summonArmor or 0) + 15 end)
end

function g.bornGuard(slot, name)
	return node(slot, "bornguard", "shield", name, 2, 30, "The summon takes 8% less damage from every element.", "O summon recebe 8% menos dano de todo elemento.", function(t) add(t, "bornGuard", 8) end)
end

function g.bornHaste(slot, name)
	return node(slot, "bornhaste", "wing", name, 2, 30, "The summon is raised with haste.", "O summon nasce com haste.", function(t) t.bornHaste = true end)
end

function g.pack(slot, name)
	return node(slot, "pack", "spread", name, 2, 30, "+5% damage for each other summon you have (up to 5).", "+5% de dano por outro summon que voce tiver (ate 5).",
		function(t) t.pack = {percent = 5, max = 5} end)
end

function g.sSlow(slot, name)
	return node(slot, "sslow", "crack", name, 2, 30, "Each hit of the summon slows the target by 25% for 2 seconds.", "Cada golpe do summon deixa o alvo 25% mais lento por 2 segundos.",
		function(t) t.summonSlow = {percent = 0.25, duration = 2000} end)
end

function g.sPoison(slot, name)
	return node(slot, "spoison", "drop", name, 2, 30, "Each hit of the summon poisons the target for 4 seconds.", "Cada golpe do summon envenena o alvo por 4 segundos.",
		function(t) t.summonPoison = {ticks = 4, mult = 1} end)
end

function g.sLeech(slot, name)
	return node(slot, "sleech", "drop", name, 2, 30, "The summon recovers 5% of the damage of each hit as health.", "O summon recupera 5% do dano de cada golpe em vida.",
		function(t) add(t, "summonLeech", 5) end)
end

function g.sShred(slot, name)
	return node(slot, "sshred", "crack", name, 2, 30, "Each hit of the summon makes the target lose 8% death, poison and physical resistance for 6 seconds.",
		"Cada golpe do summon faz o alvo perder 8% de resistencia a morte, veneno e fisico por 6 segundos.", function(t) t.summonShred = {percent = 8, duration = 6000} end)
end

-- =============================================================== SUMMONS =======================================================================

-- --- 1. Summon Skeleton -----------------------------------------------------------------------------------------------------------------
-- glyph A Bone Fencer (vitality 1.3, summonDamage 1.2), glyph B Frugal Soul (soulSave)
SpellTree.define("necromancer/summon skeleton", {
	g.vitality(1, "Thick Bones"), g.sdamage(2, "Sharp Bones"), g.corpse(3, "Bone Thrift"),
	g.pack(4, "Pack Tactics"), g.armor(5, "Bone Plates"), g.sSlow(6, "Hamstringing Blades"),

	branch("A", 7, "bonier", "shield", "Bonier Bones", "The skeleton has 20% more health.", "O esqueleto tem 20% a mais de vida.", function(t) t.vitality = t.vitality + 0.2 end),
	branch("A", 8, "keener", "sword", "Keener Blades", "The skeleton deals 15% more damage.", "O esqueleto causa 15% a mais de dano.", function(t) sdamage(t, 1.15) end),
	branch("A", 9, "lord", "star", "Bone Lord", "The skeleton has 40% more health and deals 25% more damage.", "O esqueleto tem 40% a mais de vida e causa 25% a mais de dano.",
		function(t) t.vitality = t.vitality + 0.4 sdamage(t, 1.25) end, true),

	branch("B", 10, "frugal", "burst", "Frugal Dead", "15% more chance of not spending the soul.", "Mais 15% de chance de nao gastar o soul.", function(t) add(t, "soulSave", 15) end),
	branch("B", 11, "reuse", "mark", "Reused Bones", "25% chance of the corpse staying where it is.", "25% de chance do corpo continuar no lugar.", function(t) add(t, "corpseSave", 25) end),
	branch("B", 12, "graveyard", "star", "Endless Graveyard", "25% more chance of not spending the soul and 25% more chance of keeping the corpse.", "Mais 25% de chance de nao gastar o soul e mais 25% de manter o corpo.",
		function(t) add(t, "soulSave", 25) add(t, "corpseSave", 25) end, true)
}, {icon = "skull"})

-- --- 2. Summon Ghoul --------------------------------------------------------------------------------------------------------------------
-- glyph A Rotten Flesh (vitality, regen), glyph B Stench of the Grave (taunt)
SpellTree.define("necromancer/summon ghoul", {
	g.vitality(1, "Thick Flesh"), g.regen(2, "Rotting Flesh"), g.soulSave(3, "Frugal Ghoul"),
	g.armor(4, "Toughened Hide"), g.sLeech(5, "Ghoul Feast"), g.sSlow(6, "Clutching Claws"),

	branch("A", 7, "fleshier", "shield", "Fleshier Ghoul", "The ghoul has 20% more health.", "O ghoul tem 20% a mais de vida.", function(t) t.vitality = t.vitality + 0.2 end),
	branch("A", 8, "regenmore", "drop", "Rapid Rot", "The ghoul recovers 1% more of its health every second.", "O ghoul recupera 1% a mais da vida por segundo.", function(t) t.regen = t.regen + 1 end),
	branch("A", 9, "undying", "star", "Undying Ghoul", "The ghoul has 40% more health and recovers 1.5% more every second.", "O ghoul tem 40% a mais de vida e recupera 1,5% a mais por segundo.",
		function(t) t.vitality = t.vitality + 0.4 t.regen = t.regen + 1.5 end, true),

	branch("B", 10, "wider", "spread", "Wider Stench", "The taunt reaches 1 sqm further.", "O taunt alcanca 1 sqm a mais.",
		function(t) t.taunt = {radius = t.taunt.radius + 1, slow = t.taunt.slow, duration = t.taunt.duration} end),
	branch("B", 11, "sluggish", "crack", "Sluggish Stench", "The monsters challenged are 15% slower.", "Os monstros desafiados ficam 15% mais lentos.",
		function(t) t.taunt = {radius = t.taunt.radius, slow = t.taunt.slow + 0.15, duration = t.taunt.duration} end),
	branch("B", 12, "grave", "star", "Grave Stench", "The taunt reaches 1 sqm further, slows 20% more and lasts 2 seconds longer.", "O taunt alcanca 1 sqm a mais, deixa 20% mais lento e dura 2 segundos a mais.",
		function(t) t.taunt = {radius = t.taunt.radius + 1, slow = t.taunt.slow + 0.2, duration = t.taunt.duration + 2000} end, true)
}, {icon = "shield"})

-- --- 3. Summon Banshee ----------------------------------------------------------------------------------------------------------------------
-- glyph A Piercing Wail (pierce), glyph B Keening (slow)
SpellTree.define("necromancer/summon banshee", {
	g.sdamage(1, "Shrill Voice"), g.vitality(2, "Restless Spirit"), g.soulSave(3, "Frugal Banshee"),
	g.pack(4, "Chorus of the Dead"), g.sShred(5, "Withering Wail"), g.bornGuard(6, "Veiled Spirit"),

	branch("A", 7, "longerwail", "wing", "Longer Wail", "The wail goes 2 sqm further.", "O grito vai 2 sqm mais longe.", function(t) t.pierce = {length = t.pierce.length + 2} end),
	branch("A", 8, "louder", "sword", "Louder Wail", "The banshee deals 15% more damage.", "A banshee causa 15% a mais de dano.", function(t) sdamage(t, 1.15) end),
	branch("A", 9, "soulpiercer", "star", "Soul Piercer", "The wail goes 3 sqm further and the banshee deals 20% more damage.", "O grito vai 3 sqm mais longe e a banshee causa 20% a mais de dano.",
		function(t) t.pierce = {length = t.pierce.length + 3} sdamage(t, 1.2) end, true),

	branch("B", 10, "colder", "crack", "Colder Keening", "The slow is 15% stronger.", "A lentidao e 15% mais forte.",
		function(t) t.slow = {percent = t.slow.percent + 0.15, duration = t.slow.duration} end),
	branch("B", 11, "lingering", "wing", "Lingering Keening", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.",
		function(t) t.slow = {percent = t.slow.percent, duration = t.slow.duration + 2000} end),
	branch("B", 12, "chilling", "star", "Chilling Keening", "The slow is 30% stronger and the target loses 8% resistance for 6 seconds.", "A lentidao e 30% mais forte e o alvo perde 8% de resistencia por 6 segundos.",
		function(t) t.slow = {percent = t.slow.percent + 0.3, duration = t.slow.duration} t.summonShred = {percent = 8, duration = 6000} end, true)
}, {icon = "wing"})

-- --- 4. Summon Phantasm ---------------------------------------------------------------------------------------------------------------
-- glyph A Twin Haunt (twin), glyph B Withering Haunt (resist)
SpellTree.define("necromancer/summon phantasm", {
	g.sdamage(1, "Cold Touch"), g.vitality(2, "Solid Specter"), g.corpse(3, "Ghostly Thrift"),
	g.pack(4, "Haunting Pack"), g.sPoison(5, "Toxic Haunt"), g.armor(6, "Misty Veil"),

	branch("A", 7, "strongerhaunt", "sword", "Stronger Haunt", "Each strike deals 10% more of the damage.", "Cada golpe causa 10% a mais do dano.",
		function(t) t.twin = {hits = t.twin.hits, interval = t.twin.interval, share = t.twin.share + 0.1} end),
	branch("A", 8, "quickhaunt", "wing", "Quick Haunt", "The strikes come 0.15 second closer.", "Os golpes vem 0,15 segundo mais perto.",
		function(t) t.twin = {hits = t.twin.hits, interval = t.twin.interval - 150, share = t.twin.share} end),
	branch("A", 9, "triple", "star", "Triple Haunt", "A third strike, each one with 60% of the damage.", "Um terceiro golpe, cada um com 60% do dano.",
		function(t) t.twin = {hits = 3, interval = t.twin.interval, share = 0.6} end, true),

	branch("B", 10, "witheringmore", "crack", "Deeper Withering", "The monsters lose 8% more resistance.", "Os monstros perdem 8% a mais de resistencia.",
		function(t) t.resist = {percent = t.resist.percent + 8, duration = t.resist.duration} end),
	branch("B", 11, "witheringlong", "wing", "Lasting Withering", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent, duration = t.resist.duration + 4000} end),
	branch("B", 12, "rotting", "star", "Rotting Haunt", "The monsters lose 12% more resistance for 4 seconds longer.", "Os monstros perdem 12% a mais de resistencia por 4 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent + 12, duration = t.resist.duration + 4000} end, true)
}, {icon = "star"})

-- --- 5. Summon Dragon Skeleton ----------------------------------------------------------------------------------------------------------
-- glyph A Ancient Bones (drain), glyph B Dragon's Fury (burst)
SpellTree.define("necromancer/summon dragon skeleton", {
	g.vitality(1, "Titanic Bones"), g.sdamage(2, "Dragon Fangs"), g.thrift(3, "Thrifty Ritual"),
	g.armor(4, "Scaled Bones"), g.sSlow(5, "Crushing Weight"), g.sShred(6, "Dragon's Curse"),

	branch("A", 7, "slowerdrain", "wing", "Slower Decay", "The dragon loses 0.15% less health per second.", "O dragao perde 0,15% a menos de vida por segundo.", function(t) t.drain = t.drain - 0.15 end),
	branch("A", 8, "bigdragon", "shield", "Greater Bones", "The dragon has 30% more health.", "O dragao tem 30% a mais de vida.", function(t) t.vitality = (t.vitality or 1) + 0.3 end),
	branch("A", 9, "eternalbones", "star", "Eternal Bones", "The dragon loses 0.35% less health per second and has 50% more health.", "O dragao perde 0,35% a menos de vida por segundo e tem 50% a mais de vida.",
		function(t) t.drain = t.drain - 0.35 t.vitality = (t.vitality or 1) + 0.5 end, true),

	branch("B", 10, "hotter", "burst", "Hotter Bursts", "Grave Burst deals 20% more damage.", "O Grave Burst causa 20% a mais de dano.",
		function(t) t.burst = {damage = t.burst.damage + 0.2, every = t.burst.every} end),
	branch("B", 11, "morefrequent", "wing", "Frequent Bursts", "Grave Burst happens every second sooner.", "O Grave Burst acontece 1 segundo mais cedo.",
		function(t) t.burst = {damage = t.burst.damage, every = t.burst.every - 1000} end),
	branch("B", 12, "dragonfire", "star", "Dragonfire Fury", "Grave Burst deals 40% more damage and happens every 3.5 seconds.", "O Grave Burst causa 40% a mais de dano e acontece a cada 3,5 segundos.",
		function(t) t.burst = {damage = t.burst.damage + 0.4, every = 3500} end, true)
}, {icon = "meteor"})

-- --- 6. Summon Bone Abomination ---------------------------------------------------------------------------------------------------------
-- glyph A Colossal Bones (vitality, tauntRadius), glyph B Volatile Marrow (blast)
SpellTree.define("necromancer/summon bone abomination", {
	g.vitality(1, "Massive Bones"), g.sdamage(2, "Crushing Fists"), g.soulSave(3, "Frugal Abomination"),
	g.armor(4, "Ossified Hide"), g.pack(5, "Horde Master"), g.sSlow(6, "Heavy Steps"),

	branch("A", 7, "bigger", "shield", "Bigger Bones", "The abomination has 20% more health.", "A abomination tem 20% a mais de vida.", function(t) t.vitality = t.vitality + 0.2 end),
	branch("A", 8, "widertaunt", "spread", "Wider Taunt", "The taunt reaches 1 sqm further.", "O taunt alcanca 1 sqm a mais.", function(t) t.tauntRadius = t.tauntRadius + 1 end),
	branch("A", 9, "titan", "star", "Bone Titan", "The abomination has 50% more health and deals 20% more damage.", "A abomination tem 50% a mais de vida e causa 20% a mais de dano.",
		function(t) t.vitality = t.vitality + 0.5 sdamage(t, 1.2) end, true),

	branch("B", 10, "bigblast", "burst", "Bigger Blast", "The explosion deals 30% more damage.", "A explosao causa 30% a mais de dano.", function(t) t.blast = {damage = t.blast.damage + 0.3} end),
	branch("B", 11, "heavyfists", "sword", "Heavier Fists", "The abomination deals 15% more damage.", "A abomination causa 15% a mais de dano.", function(t) sdamage(t, 1.15) end),
	branch("B", 12, "detonation", "star", "Detonation", "The explosion deals 70% more damage.", "A explosao causa 70% a mais de dano.", function(t) t.blast = {damage = t.blast.damage + 0.7} end, true)
}, {icon = "burst"})

-- --- 7. Army of the Dead ----------------------------------------------------------------------------------------------------------------
-- glyph A Legion (count, duration), glyph B Undying Vanguard (duration, taunt, slow)
SpellTree.define("necromancer/army of the dead", {
	g.sdamage(1, "Sharpened Blades"), g.vitality(2, "Thick Bones"), g.thrift(3, "Thrifty Ritual"),
	g.armor(4, "Bone Shields"), g.sLeech(5, "Hungry Dead"), g.sPoison(6, "Venomed Blades"),

	branch("A", 7, "onemore", "spread", "One More Soldier", "1 more soldier.", "Mais 1 soldado.", function(t) t.count = t.count + 1 end),
	branch("A", 8, "longerlegion", "wing", "Longer Legion", "The soldiers last 5 seconds longer.", "Os soldados duram 5 segundos a mais.", function(t) t.duration = t.duration + 5000 end),
	branch("A", 9, "endlesslegion", "star", "Endless Legion", "2 more soldiers that last 5 seconds longer.", "Mais 2 soldados que duram 5 segundos a mais.",
		function(t) t.count = t.count + 2 t.duration = t.duration + 5000 end, true),

	branch("B", 10, "longervanguard", "wing", "Longer Vanguard", "The soldiers last 10 seconds longer.", "Os soldados duram 10 segundos a mais.", function(t) t.duration = t.duration + 10000 end),
	branch("B", 11, "widervanguard", "spread", "Wider Challenge", "The soldiers challenge monsters 2 sqm further.", "Os soldados desafiam monstros a 2 sqm a mais.",
		function(t) t.taunt = {radius = t.taunt.radius + 2, every = t.taunt.every} end),
	branch("B", 12, "immortal", "star", "Immortal Vanguard", "The soldiers last 15 seconds longer and every hit slows 20% more.", "Os soldados duram 15 segundos a mais e cada golpe deixa 20% mais lento.",
		function(t) t.duration = t.duration + 15000 t.slow = {percent = t.slow.percent + 0.2, duration = t.slow.duration} end, true)
}, {icon = "skull"})

-- =============================================================== ATTACKS =======================================================================

-- --- 8. Death Touch ---------------------------------------------------------------------------------------------------------------------
-- glyph A Soul Tap (mana), glyph B Marked for Death (resist)
SpellTree.define("necromancer/death touch", {
	g.damage(1, "Grim Touch"), g.shred(2, "Withering Touch", 1), g.sede(3, "Soul Leech"),
	g.legion(4, "Raised Hand"), g.soulful(5, "Soul Fuel"), g.lone(6, "Lone Reaper"),

	branch("A", 7, "tapmore", "drop", "Deeper Tap", "You recover 8% more of the damage as mana.", "Voce recupera 8% a mais do dano como mana.", function(t) t.mana = {percent = t.mana.percent + 8} end),
	branch("A", 8, "sparks", "burst", "Soul Spark", "20% chance of 1 soul when the touch hits.", "20% de chance de 1 soul quando o toque acerta.", function(t) t.soulHit = {chance = 20, amount = 1, targets = 1} end),
	branch("A", 9, "well", "star", "Soul Well", "You recover 20% more of the damage as mana.", "Voce recupera 20% a mais do dano como mana.", function(t) t.mana = {percent = t.mana.percent + 20} end, true),

	branch("B", 10, "markmore", "crack", "Deeper Mark", "The monster loses 8% more death resistance.", "O monstro perde 8% a mais de resistencia a morte.",
		function(t) t.resist = {percent = t.resist.percent + 8, duration = t.resist.duration} end),
	branch("B", 11, "marklong", "wing", "Lasting Mark", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent, duration = t.resist.duration + 4000} end),
	branch("B", 12, "deathsmark", "star", "Death's Mark", "The monster loses 12% more death resistance for 4 seconds longer.", "O monstro perde 12% a mais de resistencia a morte por 4 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent + 12, duration = t.resist.duration + 4000} end, true)
}, {icon = "skull"})

-- --- 9. Venom Touch ---------------------------------------------------------------------------------------------------------------------
-- glyph A Festering Wound (poison), glyph B Crippling Venom (slow)
SpellTree.define("necromancer/venom touch", {
	g.damage(1, "Sharp Venom"), g.sede(2, "Venom Leech"), g.shred(3, "Eroding Venom", 1),
	g.legion(4, "Raised Venom"), g.soulful(5, "Soul Venom"), g.slain(6, "Poison Harvest"),

	branch("A", 7, "potent", "drop", "Potent Wound", "The poison deals 50% more damage.", "O veneno causa 50% a mais de dano.", function(t) t.poison = {ticks = t.poison.ticks, mult = t.poison.mult + 0.5} end),
	branch("A", 8, "lasting", "wing", "Lasting Wound", "The poison lasts 5 seconds longer.", "O veneno dura 5 segundos a mais.", function(t) t.poison = {ticks = t.poison.ticks + 5, mult = t.poison.mult} end),
	branch("A", 9, "plaguebearer", "star", "Plague Bearer", "The poison deals twice as much damage and lasts 5 seconds longer.", "O veneno causa o dobro de dano e dura 5 segundos a mais.",
		function(t) t.poison = {ticks = t.poison.ticks + 5, mult = t.poison.mult + 1} end, true),

	branch("B", 10, "cripplemore", "crack", "Deeper Cripple", "The slow is 20% stronger.", "A lentidao e 20% mais forte.",
		function(t) t.slow = {percent = t.slow.percent + 0.2, duration = t.slow.duration} end),
	branch("B", 11, "cripplelong", "wing", "Lasting Cripple", "The slow lasts 3 seconds longer.", "A lentidao dura 3 segundos a mais.",
		function(t) t.slow = {percent = t.slow.percent, duration = t.slow.duration + 3000} end),
	branch("B", 12, "paralytic", "star", "Paralytic Venom", "The slow is 30% stronger and each enemy has a 20% chance to be stopped for 1 second.", "A lentidao e 30% mais forte e cada inimigo tem 20% de chance de ficar parado por 1 segundo.",
		function(t) t.slow = {percent = t.slow.percent + 0.3, duration = t.slow.duration + 2000} stun(t, 20, 1000) end, true)
}, {icon = "drop"})

-- --- 10. Dark Orb -------------------------------------------------------------------------------------------------------------------------
-- glyph A Grim Burst (damage), glyph B Feeding Orb (feed)
SpellTree.define("necromancer/dark orb", {
	g.damage(1, "Heavy Orb"), g.soulHit(2, "Orb Harvest"), g.shred(3, "Withering Orb", 1),
	g.legion(4, "Escorted Orb"), g.soulful(5, "Soulfire"), g.stun(6, "Orb Shock", 20, 1000),

	branch("A", 7, "grimmer", "burst", "Grimmer Burst", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("A", 8, "chains", "crack", "Grim Chains", "The enemies hit are slowed by 30% for 2 seconds.", "Os inimigos atingidos ficam 30% mais lentos por 2 segundos.", function(t) slowAll(t, 0.3, 2) end),
	branch("A", 9, "eruption", "star", "Grim Eruption", "+30% damage and 25% chance of 1 soul.", "+30% de dano e 25% de chance de 1 soul.",
		function(t) mult(t, 1.3) t.soulHit = {chance = 25, amount = 1, targets = 1} end, true),

	branch("B", 10, "feedmore", "drop", "Hungrier Orb", "Your summons recover 2% more for each enemy hit.", "Seus summons recuperam 2% a mais por inimigo atingido.",
		function(t) t.feed = {percent = t.feed.percent + 2, targets = t.feed.targets} end),
	branch("B", 11, "feedwide", "spread", "Wider Hunger", "The recovery counts up to 3 more enemies.", "A recuperacao conta ate 3 inimigos a mais.",
		function(t) t.feed = {percent = t.feed.percent, targets = t.feed.targets + 3} end),
	branch("B", 12, "feast", "star", "Feast of the Dead", "Your summons recover 3% more for each enemy hit (up to 3 more enemies).", "Seus summons recuperam 3% a mais por inimigo atingido (ate 3 inimigos a mais).",
		function(t) t.feed = {percent = t.feed.percent + 3, targets = t.feed.targets + 3} end, true)
}, {icon = "burst"})

-- --- 11. Venom Orb ------------------------------------------------------------------------------------------------------------------------
-- glyph A Toxic Cloud (cloud), glyph B Plague Spores (resist)
SpellTree.define("necromancer/venom orb", {
	g.damage(1, "Heavy Venom Orb"), g.sede(2, "Orb Leech"), g.feed(3, "Feeding Spores"),
	g.legion(4, "Escorted Orb"), g.lone(5, "Lone Plague"), g.slain(6, "Plague Harvest"),

	branch("A", 7, "cloudmore", "drop", "Denser Cloud", "The cloud deals 30% more of the damage in total.", "A nuvem causa 30% a mais do dano no total.",
		function(t) t.cloud = {ticks = t.cloud.ticks, interval = t.cloud.interval, percent = t.cloud.percent + 30} end),
	branch("A", 8, "cloudlong", "wing", "Lingering Cloud", "The cloud lasts 2 seconds longer.", "A nuvem dura 2 segundos a mais.",
		function(t) t.cloud = {ticks = t.cloud.ticks + 2, interval = t.cloud.interval, percent = t.cloud.percent} end),
	branch("A", 9, "miasma", "star", "Miasma", "The cloud deals 60% more of the damage and lasts 3 seconds longer.", "A nuvem causa 60% a mais do dano e dura 3 segundos a mais.",
		function(t) t.cloud = {ticks = t.cloud.ticks + 3, interval = t.cloud.interval, percent = t.cloud.percent + 60} end, true),

	branch("B", 10, "sporemore", "crack", "Deeper Spores", "The monsters lose 10% more poison resistance.", "Os monstros perdem 10% a mais de resistencia a veneno.",
		function(t) t.resist = {percent = t.resist.percent + 10, duration = t.resist.duration} end),
	branch("B", 11, "sporelong", "wing", "Lasting Spores", "The resistance loss lasts 4 seconds longer.", "A perda de resistencia dura 4 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent, duration = t.resist.duration + 4000} end),
	branch("B", 12, "blight", "star", "Blight", "The monsters lose 15% more resistance for 4 seconds longer and are slowed by 30% for 3 seconds.", "Os monstros perdem 15% a mais de resistencia por 4 segundos a mais e ficam 30% mais lentos por 3 segundos.",
		function(t) t.resist = {percent = t.resist.percent + 15, duration = t.resist.duration + 4000} slowAll(t, 0.3, 3) end, true)
}, {icon = "meteor"})

-- --- 12. Death Wave ---------------------------------------------------------------------------------------------------------------------
-- glyph A Wide Wave (wide), glyph B Soul Reaper (reap)
SpellTree.define("necromancer/death wave", {
	g.damage(1, "Heavy Wave"), g.shred(2, "Withering Wave", 1), g.slow(3, "Chilling Wave", 0.3, 2),
	g.legion(4, "Raised Wave"), g.soulful(5, "Soul Wave"), g.stun(6, "Wave Shock", 20, 1000),

	branch("A", 7, "waveedge", "sword", "Sharper Wave", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("A", 8, "wavefeed", "drop", "Feeding Wave", "Your summons recover 2% of their health for each enemy hit (up to 5).", "Seus summons recuperam 2% da vida por inimigo atingido (ate 5).",
		function(t) t.feedAll = {percent = 2, targets = 5} end),
	branch("A", 9, "gale", "star", "Reaping Gale", "+25% damage and the monsters lose 10% resistance for 6 seconds.", "+25% de dano e os monstros perdem 10% de resistencia por 6 segundos.",
		function(t) mult(t, 1.25) shred(t, 10, 6) end, true),

	branch("B", 10, "reapchance", "burst", "Hungry Reaper", "The chance of the soul goes up by 15%.", "A chance do soul sobe 15%.",
		function(t) t.reap = {targets = t.reap.targets, chance = t.reap.chance + 15, soul = t.reap.soul} end),
	branch("B", 11, "reaptargets", "spread", "Quick Reaper", "The wave needs 1 enemy less to reap.", "A onda precisa de 1 inimigo a menos para ceifar.",
		function(t) t.reap = {targets = t.reap.targets - 1, chance = t.reap.chance, soul = t.reap.soul} end),
	branch("B", 12, "harvester", "star", "Soul Harvester", "The chance of the soul goes up by 30% and it gives 1 more soul.", "A chance do soul sobe 30% e da 1 soul a mais.",
		function(t) t.reap = {targets = t.reap.targets, chance = t.reap.chance + 30, soul = t.reap.soul + 1} end, true)
}, {icon = "spread"})

-- --- 13. Venom Wave -------------------------------------------------------------------------------------------------------------------
-- glyph A Virulent Wave (poison), glyph B Retching Gust (push)
SpellTree.define("necromancer/venom wave", {
	g.damage(1, "Heavy Venom Wave"), g.sede(2, "Wave Leech"), g.siphon(3, "Wave Sip"),
	g.legion(4, "Raised Wave"), g.soulful(5, "Soul Venom"), g.slain(6, "Plague Harvest"),

	branch("A", 7, "wavepotent", "drop", "Stronger Virulence", "The poison deals 50% more damage.", "O veneno causa 50% a mais de dano.", function(t) t.poison = {ticks = t.poison.ticks, mult = t.poison.mult + 0.5} end),
	branch("A", 8, "wavelasting", "wing", "Lasting Virulence", "The poison lasts 5 seconds longer.", "O veneno dura 5 segundos a mais.", function(t) t.poison = {ticks = t.poison.ticks + 5, mult = t.poison.mult} end),
	branch("A", 9, "plaguewave", "star", "Plague Wave", "The poison deals 100% more damage.", "O veneno causa 100% a mais de dano.", function(t) t.poison = {ticks = t.poison.ticks, mult = t.poison.mult + 1} end, true),

	branch("B", 10, "gustslow", "crack", "Clinging Gust", "The enemies hit are slowed by 30% for 3 seconds.", "Os inimigos atingidos ficam 30% mais lentos por 3 segundos.", function(t) slowAll(t, 0.3, 3) end),
	branch("B", 11, "gustshred", "crack", "Rotting Gust", "The monsters lose 8% resistance for 6 seconds.", "Os monstros perdem 8% de resistencia por 6 segundos.", function(t) shred(t, 8, 6) end),
	branch("B", 12, "gale", "star", "Gale of Rot", "+20% damage and each enemy has a 25% chance to be stopped for 1 second.", "+20% de dano e cada inimigo tem 25% de chance de ficar parado por 1 segundo.",
		function(t) mult(t, 1.2) stun(t, 25, 1000) end, true)
}, {icon = "spread"})

-- --- 14. Rain of Poison ---------------------------------------------------------------------------------------------------------------
-- glyph A Acid Rain (ticks), glyph B Corrosive Rain (buff, party)
SpellTree.define("necromancer/rain of poison", {
	g.damage(1, "Heavy Rain"), g.siphon(2, "Rain Sip"), g.thrift(3, "Thrifty Rain"),
	g.legion(4, "Raised Rain"), g.soulful(5, "Soul Rain"), g.lone(6, "Lone Storm"),

	branch("A", 7, "moredrops", "wing", "Longer Rain", "The rain lasts 2 pulses longer.", "A chuva dura 2 pulsos a mais.", function(t) t.ticks = t.ticks + 2 end),
	branch("A", 8, "acidedge", "drop", "Stronger Acid", "+10% damage.", "+10% de dano.", function(t) mult(t, 1.1) end),
	branch("A", 9, "endlessrain", "star", "Endless Rain", "The rain lasts 4 pulses longer and deals 15% more damage.", "A chuva dura 4 pulsos a mais e causa 15% a mais de dano.",
		function(t) t.ticks = t.ticks + 4 mult(t, 1.15) end, true),

	branch("B", 10, "widerparty", "spread", "Wider Corrosion", "The buff reaches the party 3 sqm further.", "O buff alcanca a party 3 sqm a mais.", function(t) t.party = t.party + 3 end),
	branch("B", 11, "corroded", "crack", "Corroded Armor", "The monsters in the rain lose 8% resistance for 6 seconds.", "Os monstros na chuva perdem 8% de resistencia por 6 segundos.", function(t) shred(t, 8, 6) end),
	branch("B", 12, "cloud", "star", "Plague Cloud", "The buff reaches the party 5 sqm further and the rain deals 15% more damage.", "O buff alcanca a party 5 sqm a mais e a chuva causa 15% a mais de dano.",
		function(t) t.party = t.party + 5 mult(t, 1.15) end, true)
}, {icon = "drop"})

-- --- 15. Death Tornado --------------------------------------------------------------------------------------------------------------------
-- glyph A Twin Gale (turns, share), glyph B Dead Calm (slow)
SpellTree.define("necromancer/death tornado", {
	g.damage(1, "Heavy Gale"), g.sede(2, "Gale Leech"), g.feed(3, "Feeding Gale"),
	g.legion(4, "Raised Gale"), g.soulful(5, "Soul Gale"), g.stun(6, "Gale Shock", 20, 1000),

	branch("A", 7, "fiercer", "burst", "Fiercer Turns", "Each turn deals 10% more of the damage.", "Cada volta causa 10% a mais do dano.", function(t) t.share = t.share + 0.1 end),
	branch("A", 8, "gashred", "crack", "Stripping Gale", "The monsters lose 8% resistance for 6 seconds.", "Os monstros perdem 8% de resistencia por 6 segundos.", function(t) shred(t, 8, 6) end),
	branch("A", 9, "triplegale", "star", "Triple Gale", "The tornado sweeps 3 times, each with 60% of the damage.", "O tornado varre 3 vezes, cada uma com 60% do dano.", function(t) t.turns = 3 t.share = 0.6 end, true),

	branch("B", 10, "calmmore", "crack", "Deeper Calm", "The slow is 15% stronger.", "A lentidao e 15% mais forte.", function(t) t.slow = {percent = t.slow.percent + 0.15, duration = t.slow.duration} end),
	branch("B", 11, "calmlong", "wing", "Lasting Calm", "The slow lasts 3 seconds longer.", "A lentidao dura 3 segundos a mais.", function(t) t.slow = {percent = t.slow.percent, duration = t.slow.duration + 3000} end),
	branch("B", 12, "silence", "star", "Dead Silence", "The slow is 25% stronger and each enemy has a 25% chance to be stopped for 1.5 seconds.", "A lentidao e 25% mais forte e cada inimigo tem 25% de chance de ficar parado por 1,5 segundo.",
		function(t) t.slow = {percent = t.slow.percent + 0.25, duration = t.slow.duration} stun(t, 25, 1500) end, true)
}, {icon = "spread"})

-- --- 16. Soul Siphon ----------------------------------------------------------------------------------------------------------------------
-- glyph A Greater Siphon (selfHeal, summonHeal), glyph B Reaping Siphon (execute, soul)
SpellTree.define("necromancer/soul siphon", {
	g.damage(1, "Heavy Siphon"), g.shred(2, "Withering Siphon", 1), g.soulHit(3, "Soul Tithe"),
	g.legion(4, "Raised Siphon"), g.soulful(5, "Soul Fuel"), g.slain(6, "Reaper's Tithe"),

	branch("A", 7, "selfmore", "drop", "Hungrier Siphon", "You recover 10% more of the damage.", "Voce recupera 10% a mais do dano.", function(t) t.selfHeal = t.selfHeal + 0.1 end),
	branch("A", 8, "summonmore", "drop", "Shared Siphon", "Your summons recover 10% more of the damage.", "Seus summons recuperam 10% a mais do dano.", function(t) t.summonHeal = t.summonHeal + 0.1 end),
	branch("A", 9, "vampiric", "star", "Vampiric Siphon", "You recover 20% more and your summons 15% more of the damage.", "Voce recupera 20% a mais e seus summons 15% a mais do dano.",
		function(t) t.selfHeal = t.selfHeal + 0.2 t.summonHeal = t.summonHeal + 0.15 end, true),

	branch("B", 10, "execbelow", "skull", "Wider Reaping", "The execute starts at 40% health instead of 30%.", "O execute comeca em 40% de vida em vez de 30%.",
		function(t) t.execute = {below = t.execute.below + 10, damage = t.execute.damage} end),
	branch("B", 11, "execdamage", "sword", "Heavier Reaping", "The execute deals 25% more damage.", "O execute causa 25% a mais de dano.",
		function(t) t.execute = {below = t.execute.below, damage = t.execute.damage + 0.25} end),
	branch("B", 12, "finale", "star", "Reaping Finale", "The execute starts at 45% health, deals 50% more damage and a kill gives 1 more soul.", "O execute comeca em 45% de vida, causa 50% a mais de dano e a morte da 1 soul a mais.",
		function(t) t.execute = {below = t.execute.below + 15, damage = t.execute.damage + 0.5} t.soul = (t.soul or 1) + 1 end, true)
}, {icon = "skull"})

-- --- 17. Corpse Explosion -----------------------------------------------------------------------------------------------------------------
-- glyph A Chain Detonation (chain), glyph B Shattering Blast (slow)
SpellTree.define("necromancer/corpse explosion", {
	g.damage(1, "Heavy Blast"), g.shred(2, "Blast Dust", 1), g.siphon(3, "Blast Sip"),
	g.legion(4, "Raised Blast"), g.soulful(5, "Soul Blast"), g.slain(6, "Blast Harvest"),

	branch("A", 7, "morecorpses", "burst", "More Corpses", "1 more corpse explodes.", "Mais 1 corpo explode.", function(t) t.chain = {corpses = t.chain.corpses + 1, share = t.chain.share, radius = t.chain.radius} end),
	branch("A", 8, "strongerchain", "sword", "Stronger Chain", "The other corpses deal 20% more of the damage.", "Os outros corpos causam 20% a mais do dano.",
		function(t) t.chain = {corpses = t.chain.corpses, share = t.chain.share + 0.2, radius = t.chain.radius} end),
	branch("A", 9, "cascade", "star", "Cascade", "2 more corpses, 30% more damage on them and 1 sqm more reach.", "Mais 2 corpos, 30% a mais de dano neles e 1 sqm a mais de alcance.",
		function(t) t.chain = {corpses = t.chain.corpses + 2, share = t.chain.share + 0.3, radius = t.chain.radius + 1} end, true),

	branch("B", 10, "stickier", "crack", "Stickier Blast", "The slow is 20% stronger.", "A lentidao e 20% mais forte.", function(t) t.slow = {percent = math.min(0.9, t.slow.percent + 0.2), duration = t.slow.duration} end),
	branch("B", 11, "slowerblast", "wing", "Lasting Blast", "The slow lasts 2 seconds longer.", "A lentidao dura 2 segundos a mais.", function(t) t.slow = {percent = t.slow.percent, duration = t.slow.duration + 2000} end),
	branch("B", 12, "concussive", "star", "Concussive Blast", "The slow lasts 2 seconds longer and each enemy has a 30% chance to be stopped for 1.5 seconds.", "A lentidao dura 2 segundos a mais e cada inimigo tem 30% de chance de ficar parado por 1,5 segundo.",
		function(t) t.slow = {percent = t.slow.percent, duration = t.slow.duration + 2000} stun(t, 30, 1500) end, true)
}, {icon = "burst"})

-- =============================================================== SUPPORT =======================================================================

-- --- 18. Bone Armor ---------------------------------------------------------------------------------------------------------------------
-- glyph A Ossified Armor (armor, later), glyph B Spiked Bones (spikes)
SpellTree.define("necromancer/bone armor", {
	g.lengthen(1, "Lasting Armor"), g.thrift(2, "Thrifty Armor"), g.summonMend(3, "Marrow Mend", 5),
	g.summonGuard(4, "Ghostly Guard", 10, 8), g.summonHaste(5, "Hasty Dead", 4), g.mend(6, "Bone Warmth", 8, 2),

	branch("A", 7, "plated", "shield", "Heavier Plates", "+10% physical resistance.", "+10% de resistencia fisica.", function(t) t.armor = t.armor + 10 end),
	branch("A", 8, "armorlong", "wing", "Lasting Plates", "The armor lasts 25% longer.", "A armadura dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "fortress", "star", "Fortress of Bone", "+15% physical resistance and the armor lasts 25% longer.", "+15% de resistencia fisica e a armadura dura 25% mais.",
		function(t) t.armor = t.armor + 15 lengthen(t) end, true),

	branch("B", 10, "sharper", "sword", "Sharper Spikes", "The spikes return 10% more of the damage.", "Os espinhos devolvem 10% a mais do dano.", function(t) t.spikes = t.spikes + 10 end),
	branch("B", 11, "spikelong", "wing", "Lasting Spikes", "The armor lasts 25% longer.", "A armadura dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "thorned", "star", "Thorned Dead", "The spikes return 20% more of the damage.", "Os espinhos devolvem 20% a mais do dano.", function(t) t.spikes = t.spikes + 20 end, true)
}, {icon = "shield"})

-- --- 19. Unholy Frenzy ------------------------------------------------------------------------------------------------------------------
-- glyph A Dire Frenzy (frenzy), glyph B Bloodthirsty Dead (leech)
SpellTree.define("necromancer/unholy frenzy", {
	g.lengthen(1, "Lasting Frenzy"), g.thrift(2, "Thrifty Frenzy"), g.summonMend(3, "Frenzied Mend", 5),
	g.summonGuard(4, "Wild Guard", 10, 8), g.summonHaste(5, "Hasty Frenzy", 4), g.mend(6, "Frenzy Warmth", 8, 2),

	branch("A", 7, "fiercer", "sword", "Fiercer Frenzy", "+10% more damage on the summons.", "+10% a mais de dano nos summons.", function(t) t.frenzy = t.frenzy + 0.1 end),
	branch("A", 8, "frenzylong", "wing", "Lasting Frenzy", "The frenzy lasts 25% longer.", "O frenzy dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "berserk", "star", "Berserk Dead", "+20% more damage on the summons and they gain haste for 4 seconds.", "+20% a mais de dano nos summons e eles ganham haste por 4 segundos.",
		function(t) t.frenzy = t.frenzy + 0.2 t.summonHaste = math.max(t.summonHaste or 0, 4000) end, true),

	branch("B", 10, "thirstier", "drop", "Thirstier Dead", "The summons recover 3% more of the damage.", "Os summons recuperam 3% a mais do dano.", function(t) t.leech = t.leech + 3 end),
	branch("B", 11, "leechlong", "wing", "Lasting Thirst", "The frenzy lasts 25% longer.", "O frenzy dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "bloodsworn", "star", "Bloodsworn Dead", "The summons recover 7% more of the damage.", "Os summons recuperam 7% a mais do dano.", function(t) t.leech = t.leech + 7 end, true)
}, {icon = "burst"})

-- --- 20. Soul Sacrifice -------------------------------------------------------------------------------------------------------------------
-- glyph A Mercy of the Fallen (refund), glyph B Dark Pact (buff, heal)
SpellTree.define("necromancer/soul sacrifice", {
	g.lengthen(1, "Lasting Pact"), g.thrift(2, "Thrifty Pact"), g.mend(3, "Soul Warmth", 5),
	g.soulCast(4, "Dark Bounty", 50, 2), g.summonGuard(5, "Pact Guard", 10, 8), g.summonMend(6, "Pact Mend", 8, 2),

	branch("A", 7, "morerefund", "burst", "Greater Mercy", "1 more soul given back.", "Mais 1 soul devolvido.", function(t) t.refund = t.refund + 1 end),
	branch("A", 8, "refundlong", "wing", "Lasting Mercy", "The bonus lasts 25% longer.", "O bonus dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 9, "overflow", "star", "Mercy Overflow", "2 more soul given back and 50% chance of 1 more.", "Mais 2 soul devolvidos e 50% de chance de mais 1.",
		function(t) t.refund = t.refund + 2 t.soulCast = {chance = 50, amount = 1} end, true),

	branch("B", 10, "pactheal", "drop", "Deeper Pact", "You recover 5% more of your health.", "Voce recupera 5% a mais da vida.", function(t) t.heal = t.heal + 5 end),
	branch("B", 11, "pactlong", "wing", "Lasting Covenant", "The pact lasts 25% longer.", "O pacto dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "covenant", "star", "Dark Covenant", "You recover 10% more of your health.", "Voce recupera 10% a mais da vida.", function(t) t.heal = t.heal + 10 end, true)
}, {icon = "skull"})

-- --- 21. Bone Shell -----------------------------------------------------------------------------------------------------------------------
-- glyph A Reinforced Shell (buff), glyph B Shell Burst (buff)
SpellTree.define("necromancer/bone shell", {
	g.lengthen(1, "Lasting Shell"), g.thrift(2, "Thrifty Shell"), g.summonMend(3, "Shell Mend", 5),
	g.soulCast(4, "Shell Bounty", 50, 2), g.summonGuard(5, "Shell Guard", 10, 8), g.mend(6, "Shell Warmth", 8, 2),

	branch("A", 7, "shelllong", "wing", "Lasting Plates", "The shell lasts 25% longer.", "A casca dura 25% mais.", function(t) lengthen(t) end),
	branch("A", 8, "shellheal", "drop", "Healing Plates", "You heal 8% of your maximum health when you cast it.", "Voce cura 8% da sua vida maxima ao usar a magia.", function(t) add(t, "mend", 8) end),
	branch("A", 9, "osseous", "star", "Osseous Bulwark", "The shell lasts 25% longer and your summons take 15% less damage for 8 seconds.", "A casca dura 25% mais e seus summons recebem 15% menos dano por 8 segundos.",
		function(t) lengthen(t) t.summonGuard = {percent = (t.summonGuard and t.summonGuard.percent or 0) + 15, duration = 8000} end, true),

	branch("B", 10, "burstmore", "burst", "Bigger Burst", "The explosion deals 30% more damage.", "A explosao causa 30% a mais de dano.", function(t) t.burstDamage = (t.burstDamage or 1) + 0.3 end),
	branch("B", 11, "burstlong", "wing", "Lasting Burst", "The shell lasts 25% longer.", "A casca dura 25% mais.", function(t) lengthen(t) end),
	branch("B", 12, "detonate", "star", "Grave Detonation", "The explosion deals 70% more damage.", "A explosao causa 70% a mais de dano.", function(t) t.burstDamage = (t.burstDamage or 1) + 0.7 end, true)
}, {icon = "shield"})

-- --- 22. Bone Mend ------------------------------------------------------------------------------------------------------------------------
-- glyph A Greater Mend (healing, radius), glyph B Marrow Link (link)
SpellTree.define("necromancer/bone mend", {
	g.thrift(1, "Thrifty Mend"), g.mend(2, "Marrow Warmth", 5), g.soulCast(3, "Bone Dust", 25),
	g.summonGuard(4, "Mending Guard", 10, 8), g.summonHaste(5, "Hasty Mend", 4), g.summonMend(6, "Overflowing Marrow", 8, 2),

	branch("A", 7, "healmore", "drop", "Deeper Mend", "The heal is 20% bigger.", "A cura e 20% maior.", function(t) t.healing = t.healing + 0.2 end),
	branch("A", 8, "radiusmore", "spread", "Wider Mend", "The spell reaches 2 sqm further.", "A magia alcanca 2 sqm a mais.", function(t) t.radius = t.radius + 2 end),
	branch("A", 9, "greatermend", "star", "Greater Marrow", "The heal is 40% bigger and reaches 3 sqm further.", "A cura e 40% maior e alcanca 3 sqm a mais.",
		function(t) t.healing = t.healing + 0.4 t.radius = t.radius + 3 end, true),

	branch("B", 10, "linkmore", "drop", "Stronger Link", "You recover 15% more of the healing.", "Voce recupera 15% a mais da cura.", function(t) t.link = {percent = t.link.percent + 15} end),
	branch("B", 11, "linkguard", "shield", "Guarded Link", "Your summons take 10% less damage for 6 seconds.", "Seus summons recebem 10% menos dano por 6 segundos.",
		function(t) t.summonGuard = {percent = (t.summonGuard and t.summonGuard.percent or 0) + 10, duration = 6000} end),
	branch("B", 12, "bond", "star", "Marrow Bond", "You recover 30% more of the healing.", "Voce recupera 30% a mais da cura.", function(t) t.link = {percent = t.link.percent + 30} end, true)
}, {icon = "drop"})

-- --- 23. Recall -----------------------------------------------------------------------------------------------------------------------------
-- glyph A Swift Recall (haste), glyph B Bone Barrier (guard)
SpellTree.define("necromancer/recall", {
	g.thrift(1, "Thrifty Recall"), g.soulCast(2, "Gravedust", 25), g.summonMend(3, "Recall Mend", 5),
	g.summonHaste(4, "Wind of the Dead", 3), g.mend(5, "Recall Warmth", 8, 2), g.summonGuard(6, "Recall Guard", 10, 6),

	branch("A", 7, "hastemore", "wing", "Longer Haste", "The haste lasts 2 seconds longer.", "O haste dura 2 segundos a mais.", function(t) t.haste = {duration = t.haste.duration + 2000} end),
	branch("A", 8, "hastemend", "drop", "Mended Road", "Your summons recover 5% of their health when you cast it.", "Seus summons recuperam 5% da vida quando voce usa a magia.", function(t) add(t, "summonMend", 5) end),
	branch("A", 9, "ghostroad", "star", "Ghost Road", "The haste lasts 3 seconds longer and your summons recover 10% of their health.", "O haste dura 3 segundos a mais e seus summons recuperam 10% da vida.",
		function(t) t.haste = {duration = t.haste.duration + 3000} add(t, "summonMend", 10) end, true),

	branch("B", 10, "barriermore", "shield", "Thicker Barrier", "The barrier blocks 10% more damage.", "A barreira bloqueia 10% a mais de dano.", function(t) t.guard = {percent = t.guard.percent + 10, duration = t.guard.duration} end),
	branch("B", 11, "barrierlong", "wing", "Lasting Barrier", "The barrier lasts 4 seconds longer.", "A barreira dura 4 segundos a mais.", function(t) t.guard = {percent = t.guard.percent, duration = t.guard.duration + 4000} end),
	branch("B", 12, "bonewall", "star", "Bone Wall", "The barrier blocks 15% more damage and lasts 4 seconds longer.", "A barreira bloqueia 15% a mais de dano e dura 4 segundos a mais.",
		function(t) t.guard = {percent = t.guard.percent + 15, duration = t.guard.duration + 4000} end, true)
}, {icon = "wing"})
