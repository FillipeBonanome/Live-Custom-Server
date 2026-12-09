-- Skill trees of the 12 Knight spells with a glyph (keys "attack/whirlwind throw", "attack/brutal strike", "attack/groundshaker", "attack/berserk",
-- "attack/fierce berserk", "healing/bruise bane", "healing/wound cleasing", "healing/fair wound cleansing", "healing/intense wound cleansing",
-- "support/charge", "support/protector", "support/blood rage"). Same layout as the other trees:
--   tier 1 (slots 1-3)  ->  tier 2 (4-6, needs 2 of tier 1)  ->  glyph A / B  ->  branch of 2 nodes + 1 keystone (7-9 and 10-12)
-- built on what makes the Knight different: the TANK. The shield (more with it, more without it), holding the line (stronger with enemies around you),
-- armor (physical skin, the shield skill, the ward of the whole party), the taunt (every enemy hit, or every monster near you, attacks you) and
-- the physical resistance and bleeding of the enemies. The nodes write the GENERIC fields described in data/lib/403-knight.lua; the scripts call
-- Knight.cast / Knight.strike.
-- Dynamic nodes (Glyphs.multiplier is extended below, damage and healing): bastion = {percent, max} +percent% per enemy within 2 sqm, shielded = x with a
-- shield in the hands, bare = x without a shield (a weapon in the hands), unbroken = x while your health is 75% or more.
-- Loaded after 403-spelltree.lua (SpellTree). Slots: see 403-spelltree-slots.lua (NEVER change them).

for _, name in ipairs({"damage", "healing", "bastion", "shielded", "bare", "unbroken", "thrift", "mend", "regrow", "cleanseSelf", "aegis", "plate", "fortify",
	"rush", "taunt", "partyMend", "partyWard", "partyHaste", "cleanseParty", "shred", "slowAll", "stunAll", "provoke", "bleedOn", "manaHit", "sede", "slain",
	-- fields the glyphs already had (read by the spell scripts) and the nodes change
	"paralyze", "resist", "chain", "execute", "bleed", "stun", "multi", "heal", "buff", "guard", "hot", "armor", "cleanse", "haste", "immune", "lastStand",
	"shield", "push", "longer", "ward", "regen", "melee", "leech", "wide", "lasting"}) do
	SpellTree.knownFields[name] = true
end

-- dynamic nodes of the Knight spells
local knightKeys = {
	["attack/whirlwind throw"] = true, ["attack/brutal strike"] = true, ["attack/groundshaker"] = true, ["attack/berserk"] = true,
	["attack/fierce berserk"] = true, ["healing/bruise bane"] = true, ["healing/wound cleasing"] = true, ["healing/fair wound cleansing"] = true,
	["healing/intense wound cleansing"] = true
}

local originalMultiplier = Glyphs.multiplier
function Glyphs.multiplier(cid, key, kind)
	local value = originalMultiplier(cid, key, kind)
	if(knightKeys[key] and (kind == "damage" or kind == "healing")) then
		local glyph = Glyphs.get(cid, key)
		if(glyph and (glyph.bastion or glyph.shielded or glyph.bare or glyph.unbroken)) then
			if(glyph.bastion) then
				local near = #Knight.enemiesAround(cid, getCreaturePosition(cid), 2)
				value = value * (1 + glyph.bastion.percent / 100 * math.min(near, glyph.bastion.max))
			end

			if(glyph.shielded and Knight.hasShield(cid)) then
				value = value * glyph.shielded
			end

			if(glyph.bare and not Knight.hasShield(cid)) then
				value = value * glyph.bare
			end

			if(glyph.unbroken and getCreatureHealth(cid) * 100 >= getCreatureMaxHealth(cid) * 75) then
				value = value * glyph.unbroken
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

local function plate(t, percent, seconds)
	local old = t.plate
	t.plate = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, seconds * 1000)}
end

local function aegis(t, percent, seconds)
	local old = t.aegis
	t.aegis = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, seconds * 1000)}
end

local function partyWard(t, percent, seconds)
	local old = t.partyWard
	t.partyWard = {percent = (old and old.percent or 0) + percent, duration = math.max(old and old.duration or 0, seconds * 1000)}
end

local function regrow(t, percent, ticks)
	local old = t.regrow
	t.regrow = {percent = (old and old.percent or 0) + percent, ticks = math.max(old and old.ticks or 0, ticks)}
end

-- generic nodes (the name changes in each spell) ----------------------------------------------------------------------------------------
local g = {}

function g.edge(slot, name)
	return node(slot, "edge", "sword", name, 1, 10, "+8% damage per rank.", "+8% de dano por rank.", function(t, rank) mult(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.heal(slot, name)
	return node(slot, "edge", "drop", name, 1, 10, "+8% healing per rank.", "+8% de cura por rank.", function(t, rank) heals(t, 1 + 0.08 * rank) end, {max = 2})
end

function g.thrift(slot, name)
	return node(slot, "thrift", "shield", name, 1, 15, "25% of the mana cost of the spell comes back.", "25% da mana gasta na magia volta.", function(t) add(t, "thrift", 25) end)
end

function g.shred(slot, name)
	return node(slot, "shred", "crack", name, 1, 15, "The enemies hit lose 8% physical resistance for 6 seconds.", "Os inimigos atingidos perdem 8% de resistencia fisica por 6 segundos.",
		function(t) shred(t, 8, 6) end)
end

function g.slow(slot, name, percent, seconds)
	return node(slot, "slow", "crack", name, 1, 15, "The enemies hit are slowed by " .. math.floor(percent * 100) .. "% for " .. seconds .. " seconds.",
		"Os inimigos atingidos ficam " .. math.floor(percent * 100) .. "% mais lentos por " .. seconds .. " segundos.", function(t) slowAll(t, percent, seconds) end)
end

function g.bleed(slot, name)
	return node(slot, "bleed", "crack", name, 1, 15, "The enemies hit bleed for 40% of the average damage of the spell over 4 seconds.",
		"Os inimigos atingidos sangram por 40% do dano medio da magia ao longo de 4 segundos.", function(t) t.bleedOn = {percent = 40, ticks = 4} end)
end

function g.siphon(slot, name)
	return node(slot, "siphon", "drop", name, 1, 15, "You recover 1% of your maximum mana for each enemy hit (up to 3).",
		"Voce recupera 1% da sua mana maxima por inimigo atingido (ate 3).", function(t) t.manaHit = {percent = 1, targets = 3} end)
end

function g.sede(slot, name)
	return node(slot, "leech", "drop", name, 1, 15, "You recover 1.5% of your maximum health for each enemy hit (up to 3).",
		"Voce recupera 1,5% da sua vida maxima por inimigo atingido (ate 3).", function(t) t.sede = {percent = 1.5, targets = 3} end)
end

function g.plate(slot, name, percent, seconds)
	return node(slot, "plate", "shield", name, 1, 15, "You take " .. percent .. "% less physical damage for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano fisico por " .. seconds .. " segundos depois de usar.", function(t) plate(t, percent, seconds) end)
end

function g.fortify(slot, name)
	return node(slot, "fortify", "shield", name, 1, 15, "+25% shield skill for 8 seconds after the cast.", "+25% de skill de escudo por 8 segundos depois de usar.",
		function(t) t.fortify = {percent = (t.fortify and t.fortify.percent or 0) + 25, duration = 8000} end)
end

function g.mend(slot, name, percent, tier)
	return node(slot, "mend", "drop", name, tier or 1, tier == 2 and 30 or 15, "You heal " .. percent .. "% of your maximum health when you cast it.",
		"Voce cura " .. percent .. "% da sua vida maxima ao usar a magia.", function(t) add(t, "mend", percent) end)
end

function g.regrow(slot, name, percent, seconds, tier)
	return node(slot, "regrow", "drop", name, tier or 2, tier == 1 and 15 or 30, "You recover " .. percent .. "% of your maximum health every second for " .. seconds .. " seconds after the cast.",
		"Voce recupera " .. percent .. "% da sua vida maxima por segundo, por " .. seconds .. " segundos depois de usar.", function(t) regrow(t, percent, seconds) end)
end

function g.provoke(slot, name)
	return node(slot, "provoke", "mark", name, 2, 30, "Every monster hit stops whatever it was doing and attacks you.", "Todo monstro atingido para o que fazia e ataca voce.",
		function(t) t.provoke = true end)
end

function g.taunt(slot, name)
	return node(slot, "taunt", "mark", name, 2, 30, "The monsters within 3 sqm start attacking you when you cast it.", "Os monstros a ate 3 sqm passam a atacar voce ao usar a magia.",
		function(t) t.taunt = {range = 3} end)
end

function g.stun(slot, name)
	return node(slot, "stun", "push", name, 2, 30, "Each enemy hit has a 20% chance to be stopped for 1 second.", "Cada inimigo atingido tem 20% de chance de ficar parado por 1 segundo.",
		function(t) stun(t, 20, 1000) end)
end

function g.slain(slot, name)
	return node(slot, "slain", "skull", name, 2, 30, "Each kill with the spell gives back 3% of your maximum mana and heals you 4% of your maximum health.",
		"Cada morte com a magia devolve 3% da sua mana maxima e cura 4% da sua vida maxima.", function(t) t.slain = {mana = 3, heal = 4} end)
end

function g.bastion(slot, name)
	return node(slot, "bastion", "spread", name, 2, 30, "+4% damage and healing for each enemy within 2 sqm of you (up to 5).",
		"+4% de dano e cura por inimigo a ate 2 sqm de voce (ate 5).", function(t) t.bastion = {percent = 4, max = 5} end)
end

function g.shielded(slot, name)
	return node(slot, "shielded", "shield", name, 2, 30, "+20% damage and healing while you hold a shield.", "+20% de dano e cura enquanto voce segura um escudo.",
		function(t) t.shielded = 1.2 end)
end

function g.bare(slot, name)
	return node(slot, "bare", "sword", name, 2, 30, "+20% damage and healing while you hold no shield.", "+20% de dano e cura enquanto voce nao segura escudo.",
		function(t) t.bare = 1.2 end)
end

function g.unbroken(slot, name)
	return node(slot, "unbroken", "star", name, 2, 30, "+15% damage and healing while your health is 75% or more.", "+15% de dano e cura enquanto sua vida estiver em 75% ou mais.",
		function(t) t.unbroken = 1.15 end)
end

function g.aegis(slot, name, percent, seconds)
	return node(slot, "aegis", "shield", name, 2, 30, "You take " .. percent .. "% less damage from every element for " .. seconds .. " seconds after the cast.",
		"Voce recebe " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos depois de usar.", function(t) aegis(t, percent, seconds) end)
end

function g.partyMend(slot, name, percent)
	return node(slot, "partymend", "drop", name, 2, 30, "You and your party within 4 sqm recover " .. percent .. "% of their health when you cast it.",
		"Voce e sua party a ate 4 sqm recuperam " .. percent .. "% da vida ao usar a magia.", function(t) add(t, "partyMend", percent) end)
end

function g.partyWard(slot, name, percent, seconds)
	return node(slot, "partyward", "shield", name, 2, 30, "You and your party within 4 sqm take " .. percent .. "% less damage from every element for " .. seconds .. " seconds.",
		"Voce e sua party a ate 4 sqm recebem " .. percent .. "% menos dano de todo elemento por " .. seconds .. " segundos.", function(t) partyWard(t, percent, seconds) end)
end

function g.partyHaste(slot, name, seconds)
	return node(slot, "partyhaste", "wing", name, 2, 30, "You and your party within 4 sqm gain haste for " .. seconds .. " seconds.", "Voce e sua party a ate 4 sqm ganham haste por " .. seconds .. " segundos.",
		function(t) t.partyHaste = math.max(t.partyHaste or 0, seconds * 1000) end)
end

function g.cleanseParty(slot, name)
	return node(slot, "cleanseparty", "cross", name, 2, 30, "You and your party within 4 sqm lose every harmful condition.", "Voce e sua party a ate 4 sqm perdem toda condicao nociva.",
		function(t) t.cleanseParty = true end)
end

function g.rush(slot, name, seconds)
	return node(slot, "rush", "wing", name, 2, 30, "You gain haste for " .. seconds .. " seconds after the cast.", "Voce ganha haste por " .. seconds .. " segundos depois de usar.",
		function(t) t.rush = math.max(t.rush or 0, seconds * 1000) end)
end

-- --- 1. Whirlwind Throw ----------------------------------------------------------------------------------------------------------------
-- glyph A Ricochet Throw (chain), glyph B Hamstring (paralyze, resist)
SpellTree.define("attack/whirlwind throw", {
	g.edge(1, "Heavy Throw"), g.shred(2, "Armor Breaker"), g.bleed(3, "Barbed Throw"),
	g.provoke(4, "Provoking Throw"), g.bastion(5, "Hold the Line"), g.bare(6, "Free Hand"),

	branch("A", 7, "bouncemore", "spread", "Longer Ricochet", "The weapon ricochets to 1 more enemy.", "A arma ricocheteia para mais 1 inimigo.",
		function(t) change(t, "chain", {bounces = 1}) end),
	branch("A", 8, "bounceheavy", "sword", "Heavier Ricochet", "Each ricochet deals 15% more of the damage.", "Cada ricochete causa 15% a mais do dano.",
		function(t) change(t, "chain", {damage = 0.15}) end),
	branch("A", 9, "boomerang", "star", "Boomerang", "The weapon ricochets to 2 more enemies, 1 sqm further, and each ricochet deals 20% more of the damage.",
		"A arma ricocheteia para mais 2 inimigos, 1 sqm mais longe, e cada ricochete causa 20% a mais do dano.",
		function(t) change(t, "chain", {bounces = 2, damage = 0.2, range = 1}) end, true),

	branch("B", 10, "hamslow", "crack", "Deeper Hamstring", "The slow is 15% stronger.", "A lentidao e 15% mais forte.",
		function(t) change(t, "paralyze", {}, {percent = math.min(0.9, t.paralyze.percent + 0.15)}) end),
	branch("B", 11, "hamlong", "wing", "Lasting Hamstring", "The slow lasts 2 seconds longer and so does the resistance loss.", "A lentidao dura 2 segundos a mais e a perda de resistencia tambem.",
		function(t) change(t, "paralyze", {duration = 2000}) change(t, "resist", {duration = 2000}) end),
	branch("B", 12, "cripple", "star", "Crippling Throw", "The target loses 15% more physical resistance and each enemy hit has a 25% chance to be stopped for 1 second.",
		"O alvo perde 15% a mais de resistencia fisica e cada inimigo atingido tem 25% de chance de ficar parado por 1 segundo.",
		function(t) change(t, "resist", {percent = 15}) stun(t, 25, 1000) end, true)
}, {icon = "sword"})

-- --- 2. Brutal Strike --------------------------------------------------------------------------------------------------------------------
-- glyph A Crushing Blow (execute), glyph B Sundering Strike (resist, bleed)
SpellTree.define("attack/brutal strike", {
	g.edge(1, "Heavy Blow"), g.shred(2, "Cracked Armor"), g.thrift(3, "Thrifty Strike"),
	g.provoke(4, "Challenging Blow"), g.shielded(5, "Shield Bash"), g.slain(6, "Victor's Rest"),

	branch("A", 7, "execmore", "mark", "Wider Execution", "The strike deals the extra damage to targets with 10% more health.", "O golpe causa o dano extra em alvos com 10% a mais de vida.",
		function(t) change(t, "execute", {below = 10}) end),
	branch("A", 8, "execheavy", "sword", "Crushing Weight", "The extra damage is 20% bigger.", "O dano extra e 20% maior.",
		function(t) change(t, "execute", {damage = 0.2}) end),
	branch("A", 9, "headsman", "star", "Headsman", "The strike deals the extra damage to targets with 15% more health and the extra damage is 30% bigger.",
		"O golpe causa o dano extra em alvos com 15% a mais de vida e o dano extra e 30% maior.",
		function(t) change(t, "execute", {below = 15, damage = 0.3}) end, true),

	branch("B", 10, "sundermore", "crack", "Deeper Sunder", "The target loses 10% more physical resistance.", "O alvo perde 10% a mais de resistencia fisica.",
		function(t) change(t, "resist", {percent = 10}) end),
	branch("B", 11, "gashmore", "drop", "Deeper Gash", "The bleeding deals 30% more of the damage of the strike.", "O sangramento causa 30% a mais do dano do golpe.",
		function(t) change(t, "bleed", {percent = 30}) end),
	branch("B", 12, "rending", "star", "Rending Strike", "The target loses 15% more resistance, the bleeding deals 40% more and lasts 4 seconds longer.",
		"O alvo perde 15% a mais de resistencia, o sangramento causa 40% a mais e dura 4 segundos a mais.",
		function(t) change(t, "resist", {percent = 15}) change(t, "bleed", {percent = 40, ticks = 2}) end, true)
}, {icon = "sword"})

-- --- 3. Groundshaker ---------------------------------------------------------------------------------------------------------------------
-- glyph A Tremor (stun), glyph B Quake Wave (wide, push)
SpellTree.define("attack/groundshaker", {
	g.edge(1, "Heavy Quake"), g.shred(2, "Shattered Ground"), g.slow(3, "Mud Quake", 0.3, 2),
	g.provoke(4, "Thunderous Challenge"), g.bastion(5, "Hold the Ground"), g.aegis(6, "Stone Skin", 8, 5),

	branch("A", 7, "tremormore", "push", "Heavier Tremor", "The chance of paralysis goes up by 15%.", "A chance de paralisia sobe 15%.",
		function(t) change(t, "stun", {chance = 15}) end),
	branch("A", 8, "tremorlong", "wing", "Lasting Tremor", "The paralysis lasts 0.7 second longer.", "A paralisia dura 0,7 segundo a mais.",
		function(t) change(t, "stun", {duration = 700}) end),
	branch("A", 9, "earthquake", "star", "Earthquake", "The chance of paralysis goes up by 25% and it lasts 1 second longer.", "A chance de paralisia sobe 25% e ela dura 1 segundo a mais.",
		function(t) change(t, "stun", {chance = 25, duration = 1000}) end, true),

	branch("B", 10, "quakemore", "sword", "Fiercer Quake", "+12% damage.", "+12% de dano.", function(t) mult(t, 1.12) end),
	branch("B", 11, "rumble", "crack", "Rumbling Ground", "The enemies hit are slowed by 40% for 3 seconds.", "Os inimigos atingidos ficam 40% mais lentos por 3 segundos.",
		function(t) slowAll(t, 0.4, 3) end),
	branch("B", 12, "cataclysm", "star", "Cataclysm", "+20% damage and the enemies hit lose 10% physical resistance for 6 seconds.", "+20% de dano e os inimigos atingidos perdem 10% de resistencia fisica por 6 segundos.",
		function(t) mult(t, 1.2) shred(t, 10, 6) end, true)
}, {icon = "burst"})

-- --- 4. Berserk --------------------------------------------------------------------------------------------------------------------------
-- glyph A Bloodlust (heal), glyph B Rampage (multi)
SpellTree.define("attack/berserk", {
	g.edge(1, "Heavy Fury"), g.shred(2, "Cleaving Rage"), g.thrift(3, "Thrifty Fury"),
	g.bastion(4, "Surrounded"), g.provoke(5, "Roaring Challenge"), g.unbroken(6, "Unbroken Fury"),

	branch("A", 7, "lustmore", "drop", "Deeper Bloodlust", "You recover 1.5% more of your maximum health per enemy hit.", "Voce recupera 1,5% a mais da sua vida maxima por inimigo atingido.",
		function(t) change(t, "heal", {percent = 1.5}) end),
	branch("A", 8, "lustwide", "spread", "Wider Bloodlust", "The healing counts up to 3 more enemies.", "A cura conta ate 3 inimigos a mais.",
		function(t) change(t, "heal", {targets = 3}) end),
	branch("A", 9, "bloodbath", "star", "Bloodbath", "You recover 2% more of your maximum health per enemy hit, counting up to 3 more enemies.", "Voce recupera 2% a mais da sua vida maxima por inimigo atingido, contando ate 3 inimigos a mais.",
		function(t) change(t, "heal", {percent = 2, targets = 3}) end, true),

	branch("B", 10, "rampfast", "wing", "Faster Rampage", "The strikes come 0.1 second closer together.", "Os golpes vem 0,1 segundo mais proximos.",
		function(t) change(t, "multi", {}, {interval = math.max(150, t.multi.interval - 100)}) end),
	branch("B", 11, "rampthird", "sword", "Third Strike", "One more strike, each strike with 20% less of the damage.", "Mais um golpe, cada golpe com 20% a menos do dano.",
		function(t) change(t, "multi", {hits = 1}) mult(t, 0.8) end),
	branch("B", 12, "rampendless", "star", "Endless Rampage", "One more strike, each strike with 15% less of the damage.", "Mais um golpe, cada golpe com 15% a menos do dano.",
		function(t) change(t, "multi", {hits = 1}) mult(t, 0.85) end, true)
}, {icon = "flame"})

-- --- 5. Fierce Berserk -------------------------------------------------------------------------------------------------------------------
-- glyph A Savage Fury (buff), glyph B Warlord's Roar (guard, resist)
SpellTree.define("attack/fierce berserk", {
	g.edge(1, "Heavy Onslaught"), g.shred(2, "Breaking Onslaught"), g.thrift(3, "Thrifty Onslaught"),
	g.bastion(4, "Tide of Steel"), g.provoke(5, "Warlord's Challenge"), g.slain(6, "Reaper of the Field"),

	branch("A", 7, "furymore", "flame", "Stronger Fury", "+10% physical damage more.", "+10% de dano fisico a mais.",
		function(t) change(t, "buff", {amp = 10}) end),
	branch("A", 8, "furylong", "wing", "Lasting Fury", "The fury lasts 3 seconds longer.", "A furia dura 3 segundos a mais.",
		function(t) change(t, "buff", {duration = 3000}) end),
	branch("A", 9, "unstoppable", "star", "Unstoppable Fury", "+15% physical damage and +10% critical chance more, and the fury lasts 4 seconds longer.", "+15% de dano fisico e +10% de chance de critico a mais, e a furia dura 4 segundos a mais.",
		function(t) change(t, "buff", {amp = 15, critical = 10, duration = 4000}) end, true),

	branch("B", 10, "roarmore", "shield", "Thicker Roar", "You take 8% less damage more.", "Voce recebe 8% menos dano a mais.",
		function(t) change(t, "guard", {percent = 8}) end),
	branch("B", 11, "roarlong", "wing", "Lasting Roar", "The roar and the resistance loss last 3 seconds longer.", "O grito e a perda de resistencia duram 3 segundos a mais.",
		function(t) change(t, "guard", {duration = 3000}) change(t, "resist", {duration = 3000}) end),
	branch("B", 12, "command", "star", "Warlord's Command", "You take 12% less damage more, the enemies lose 10% more resistance and your party within 4 sqm takes 10% less damage for 6 seconds.",
		"Voce recebe 12% menos dano a mais, os inimigos perdem 10% a mais de resistencia e sua party a ate 4 sqm recebe 10% menos dano por 6 segundos.",
		function(t) change(t, "guard", {percent = 12}) change(t, "resist", {percent = 10}) partyWard(t, 10, 6) end, true)
}, {icon = "meteor"})

-- --- 6. Bruise Bane ----------------------------------------------------------------------------------------------------------------------
-- glyph A Second Wind (hot), glyph B Hardened Skin (armor)
SpellTree.define("healing/bruise bane", {
	g.heal(1, "Deeper Bane"), g.thrift(2, "Thrifty Bane"), g.plate(3, "Toughened Bruises", 10, 5),
	g.bastion(4, "Grit"), g.shielded(5, "Shielded Mending"), g.partyMend(6, "Shared Bandages", 4),

	branch("A", 7, "windmore", "drop", "Richer Second Wind", "The heal over time is 20% bigger.", "A cura ao longo do tempo e 20% maior.",
		function(t) change(t, "hot", {percent = 20}) end),
	branch("A", 8, "windlong", "wing", "Lasting Second Wind", "The heal over time lasts 2 seconds longer.", "A cura ao longo do tempo dura 2 segundos a mais.",
		function(t) change(t, "hot", {ticks = 2}) end),
	branch("A", 9, "windendless", "star", "Endless Wind", "The heal over time is 40% bigger and lasts 3 seconds longer.", "A cura ao longo do tempo e 40% maior e dura 3 segundos a mais.",
		function(t) change(t, "hot", {percent = 40, ticks = 3}) end, true),

	branch("B", 10, "skinmore", "shield", "Thicker Skin", "You take 8% less physical damage more.", "Voce recebe 8% menos dano fisico a mais.",
		function(t) change(t, "armor", {physical = 8}) end),
	branch("B", 11, "skinlong", "wing", "Lasting Skin", "The skin lasts 3 seconds longer.", "A pele dura 3 segundos a mais.",
		function(t) change(t, "armor", {duration = 3000}) end),
	branch("B", 12, "ironhide", "star", "Iron Hide", "You take 12% less physical damage more for 4 seconds longer and recover 1% of your maximum health every second for 4 seconds.",
		"Voce recebe 12% menos dano fisico a mais por 4 segundos a mais e recupera 1% da sua vida maxima por segundo por 4 segundos.",
		function(t) change(t, "armor", {physical = 12, duration = 4000}) regrow(t, 1, 4) end, true)
}, {icon = "drop"})

-- --- 7. Wound Cleansing --------------------------------------------------------------------------------------------------------------------
-- glyph A Purifying Blood (cleanse, haste), glyph B Iron Will (immune)
SpellTree.define("healing/wound cleasing", {
	g.heal(1, "Deeper Cleansing"), g.thrift(2, "Thrifty Cleansing"), g.plate(3, "Cleansed Skin", 10, 5),
	g.aegis(4, "Purified Guard", 10, 6), g.partyMend(5, "Field Dressing", 4), g.cleanseParty(6, "Purifying Rite"),

	branch("A", 7, "rushmore", "wing", "Longer Rush", "The haste lasts 2 seconds longer.", "O haste dura 2 segundos a mais.",
		function(t) change(t, "haste", {duration = 2000}) end),
	branch("A", 8, "cleansefull", "drop", "Fuller Cleanse", "+15% healing.", "+15% de cura.", function(t) heals(t, 1.15) end),
	branch("A", 9, "rushingblood", "star", "Rushing Blood", "The haste lasts 3 seconds longer and your party within 4 sqm gains haste for 3 seconds.", "O haste dura 3 segundos a mais e sua party a ate 4 sqm ganha haste por 3 segundos.",
		function(t) change(t, "haste", {duration = 3000}) t.partyHaste = math.max(t.partyHaste or 0, 3000) end, true),

	branch("B", 10, "willlong", "wing", "Longer Will", "You cannot be paralyzed for 3 seconds longer.", "Voce nao pode ser paralisado por 3 segundos a mais.",
		function(t) change(t, "immune", {duration = 3000}) end),
	branch("B", 11, "willmend", "drop", "Iron Mend", "You heal 4% of your maximum health when you cast it.", "Voce cura 4% da sua vida maxima ao usar a magia.",
		function(t) add(t, "mend", 4) end),
	branch("B", 12, "unbreakable", "star", "Unbreakable", "You cannot be paralyzed for 4 seconds longer and you take 10% less physical damage for 6 seconds.", "Voce nao pode ser paralisado por 4 segundos a mais e recebe 10% menos dano fisico por 6 segundos.",
		function(t) change(t, "immune", {duration = 4000}) plate(t, 10, 6) end, true)
}, {icon = "cross"})

-- --- 8. Fair Wound Cleansing ---------------------------------------------------------------------------------------------------------------
-- glyph A Soothing Rest (healing), glyph B Battle Recovery (cleanse)
SpellTree.define("healing/fair wound cleansing", {
	g.heal(1, "Deeper Wound Care"), g.thrift(2, "Thrifty Wound Care"), g.plate(3, "Hardened Scabs", 10, 5),
	g.bastion(4, "Stand Firm"), g.shielded(5, "Shielded Recovery"), g.regrow(6, "Steady Recovery", 1, 4),

	branch("A", 7, "restmore", "drop", "Fuller Soothing", "+10% healing.", "+10% de cura.", function(t) heals(t, 1.1) end),
	branch("A", 8, "restwarm", "wing", "Warm Rest", "You recover 1% of your maximum health every second for 5 seconds after the cast.", "Voce recupera 1% da sua vida maxima por segundo, por 5 segundos depois de usar.",
		function(t) regrow(t, 1, 5) end),
	branch("A", 9, "resteternal", "star", "Eternal Rest", "+20% healing and you recover 1.5% of your maximum health every second for 6 seconds.", "+20% de cura e voce recupera 1,5% da sua vida maxima por segundo, por 6 segundos.",
		function(t) heals(t, 1.2) regrow(t, 1.5, 6) end, true),

	branch("B", 10, "cleansemend", "drop", "Deeper Cleanse", "You heal 3% of your maximum health when you cast it.", "Voce cura 3% da sua vida maxima ao usar a magia.",
		function(t) add(t, "mend", 3) end),
	branch("B", 11, "fellowship", "cross", "Cleansing Fellowship", "Your party within 4 sqm also loses every harmful condition.", "Sua party a ate 4 sqm tambem perde toda condicao nociva.",
		function(t) t.cleanseParty = true end),
	branch("B", 12, "battlerite", "star", "Battle Rite", "You take 10% less damage and your party within 4 sqm 8% less damage from every element for 6 seconds.", "Voce recebe 10% menos dano e sua party a ate 4 sqm 8% menos dano de todo elemento por 6 segundos.",
		function(t) aegis(t, 10, 6) partyWard(t, 8, 6) end, true)
}, {icon = "drop"})

-- --- 9. Intense Wound Cleansing --------------------------------------------------------------------------------------------------------------
-- glyph A Last Stand (lastStand), glyph B Unyielding (shield)
SpellTree.define("healing/intense wound cleansing", {
	g.heal(1, "Deeper Emergency Care"), g.thrift(2, "Thrifty Emergency Care"), g.plate(3, "Battle Hardened", 10, 6),
	g.aegis(4, "Emergency Guard", 10, 6), g.bastion(5, "Back to the Wall"), g.partyMend(6, "Rally the Line", 5),

	branch("A", 7, "standmore", "drop", "Deeper Last Stand", "The heal is up to 25% bigger when you are almost dead.", "A cura e ate 25% maior quando voce esta quase morto.",
		function(t) change(t, "lastStand", {bonus = 25}) end),
	branch("A", 8, "defiant", "wing", "Defiant Heal", "You recover 1% of your maximum health every second for 5 seconds after the cast.", "Voce recupera 1% da sua vida maxima por segundo, por 5 segundos depois de usar.",
		function(t) regrow(t, 1, 5) end),
	branch("A", 9, "deathsdoor", "star", "Death's Door", "The heal is up to 50% bigger when you are almost dead and it removes every harmful condition.", "A cura e ate 50% maior quando voce esta quase morto e remove toda condicao nociva.",
		function(t) change(t, "lastStand", {bonus = 50}) t.cleanseSelf = true end, true),

	branch("B", 10, "unyieldmore", "shield", "Thicker Unyielding", "You take 8% less damage more.", "Voce recebe 8% menos dano a mais.",
		function(t) change(t, "shield", {percent = 8}) end),
	branch("B", 11, "unyieldlong", "wing", "Lasting Unyielding", "The effect lasts 4 seconds longer.", "O efeito dura 4 segundos a mais.",
		function(t) change(t, "shield", {duration = 4000}) end),
	branch("B", 12, "immortal", "star", "Immortal Resolve", "You take 10% less damage more for 4 seconds longer and your party within 4 sqm takes 10% less damage for 6 seconds.",
		"Voce recebe 10% menos dano a mais por 4 segundos a mais e sua party a ate 4 sqm recebe 10% menos dano por 6 segundos.",
		function(t) change(t, "shield", {percent = 10, duration = 4000}) partyWard(t, 10, 6) end, true)
}, {icon = "shield"})

-- --- 10. Charge ------------------------------------------------------------------------------------------------------------------------------
-- glyph A Shoulder Charge (push), glyph B Long Rush (longer)
SpellTree.define("support/charge", {
	g.thrift(1, "Thrifty Charge"), g.fortify(2, "Shield Forward"), g.plate(3, "Charging Plate", 12, 5),
	g.aegis(4, "Armored Charge", 10, 5), g.taunt(5, "Rallying Charge"), g.partyHaste(6, "Cavalry Charge", 3),

	branch("A", 7, "shouldermore", "push", "Wider Shoulder", "The enemies up to 1 sqm further are pushed.", "Os inimigos a ate 1 sqm a mais sao empurrados.",
		function(t) change(t, "push", {range = 1}) end),
	branch("A", 8, "dazing", "crack", "Dazing Shoulder", "Each enemy near you has a 30% chance to be stopped for 1 second.", "Cada inimigo perto de voce tem 30% de chance de ficar parado por 1 segundo.",
		function(t) stun(t, 30, 1000) end),
	branch("A", 9, "trample", "star", "Trample", "The enemies up to 1 sqm further are pushed, have a 50% chance to be stopped for 1.5 seconds and are slowed by 50% for 3 seconds.",
		"Os inimigos a ate 1 sqm a mais sao empurrados, tem 50% de chance de ficar parados por 1,5 segundo e ficam 50% mais lentos por 3 segundos.",
		function(t) change(t, "push", {range = 1}) stun(t, 50, 1500) slowAll(t, 0.5, 3) end, true),

	branch("B", 10, "rushlong", "wing", "Longer Rush", "The speed lasts 3 seconds longer.", "A velocidade dura 3 segundos a mais.",
		function(t) change(t, "longer", {duration = 3000}) end),
	branch("B", 11, "rushguard", "shield", "Rushing Guard", "You take 12% less physical damage for 6 seconds.", "Voce recebe 12% menos dano fisico por 6 segundos.",
		function(t) plate(t, 12, 6) end),
	branch("B", 12, "relentless", "star", "Relentless Rush", "The speed lasts 4 seconds longer, your party within 4 sqm gains haste for 4 seconds and you take 10% less damage for 6 seconds.",
		"A velocidade dura 4 segundos a mais, sua party a ate 4 sqm ganha haste por 4 segundos e voce recebe 10% menos dano por 6 segundos.",
		function(t) change(t, "longer", {duration = 4000}) t.partyHaste = math.max(t.partyHaste or 0, 4000) aegis(t, 10, 6) end, true)
}, {icon = "wing"})

-- --- 11. Protector -----------------------------------------------------------------------------------------------------------------------------
-- glyph A Iron Wall (ward), glyph B Healing Aegis (regen)
SpellTree.define("support/protector", {
	g.thrift(1, "Thrifty Protector"), g.mend(2, "Steel Resolve", 4), g.regrow(3, "Mending Plates", 1, 4, 1),
	g.taunt(4, "Bulwark's Call"), g.partyWard(5, "Shield Wall", 8, 6), g.partyMend(6, "Guardian's Mend", 4),

	branch("A", 7, "wallmore", "shield", "Thicker Wall", "You take 8% less damage more.", "Voce recebe 8% menos dano a mais.",
		function(t) change(t, "ward", {percent = 8}) end),
	branch("A", 8, "walllong", "wing", "Lasting Wall", "The wall lasts 3 seconds longer.", "A muralha dura 3 segundos a mais.",
		function(t) change(t, "ward", {duration = 3000}) end),
	branch("A", 9, "unbreachable", "star", "Unbreachable Wall", "You take 12% less damage more, the wall lasts 4 seconds longer and removes every harmful condition.", "Voce recebe 12% menos dano a mais, a muralha dura 4 segundos a mais e remove toda condicao nociva.",
		function(t) change(t, "ward", {percent = 12, duration = 4000}) t.cleanseSelf = true end, true),

	branch("B", 10, "aegismore", "drop", "Richer Aegis", "You recover 0.5% more of your maximum health every second.", "Voce recupera 0,5% a mais da sua vida maxima por segundo.",
		function(t) change(t, "regen", {percent = 0.5}) end),
	branch("B", 11, "aegislong", "wing", "Lasting Aegis", "The healing lasts 4 seconds longer.", "A cura dura 4 segundos a mais.",
		function(t) change(t, "regen", {ticks = 4}) end),
	branch("B", 12, "fountain", "star", "Fountain of Life", "You recover 1% more of your maximum health every second for 5 seconds longer and your party within 4 sqm recovers 5% of their health.",
		"Voce recupera 1% a mais da sua vida maxima por segundo por 5 segundos a mais e sua party a ate 4 sqm recupera 5% da vida.",
		function(t) change(t, "regen", {percent = 1, ticks = 5}) add(t, "partyMend", 5) end, true)
}, {icon = "shield"})

-- --- 12. Blood Rage ------------------------------------------------------------------------------------------------------------------------------
-- glyph A Berserker's Heart (melee, regen), glyph B Frenzy (leech)
SpellTree.define("support/blood rage", {
	g.thrift(1, "Thrifty Rage"), g.mend(2, "Rage Mending", 4), g.plate(3, "Raging Plate", 10, 6),
	g.taunt(4, "Raging Challenge"), g.aegis(5, "Berserker Armor", 10, 6), g.rush(6, "Raging Charge", 3),

	branch("A", 7, "heartmore", "flame", "Fiercer Heart", "The melee bonus is 10% bigger.", "O bonus de combate corpo a corpo e 10% maior.",
		function(t) t.melee = t.melee + 10 end),
	branch("A", 8, "heartbeat", "drop", "Beating Heart", "You recover 0.5% more of your maximum health every second.", "Voce recupera 0,5% a mais da sua vida maxima por segundo.",
		function(t) change(t, "regen", {percent = 0.5}) end),
	branch("A", 9, "heartberserk", "star", "Heart of the Berserker", "The melee bonus is 15% bigger and you recover 1% more of your maximum health every second.", "O bonus de combate corpo a corpo e 15% maior e voce recupera 1% a mais da sua vida maxima por segundo.",
		function(t) t.melee = t.melee + 15 change(t, "regen", {percent = 1}) end, true),

	branch("B", 10, "frenzymore", "drop", "Deeper Frenzy", "You recover 2% more of the damage you deal as health.", "Voce recupera 2% a mais do dano que causa em vida.",
		function(t) t.leech = t.leech + 2 end),
	branch("B", 11, "frenzyhide", "shield", "Frenzied Hide", "You take 12% less physical damage for 8 seconds.", "Voce recebe 12% menos dano fisico por 8 segundos.",
		function(t) plate(t, 12, 8) end),
	branch("B", 12, "insatiable", "star", "Insatiable", "You recover 4% more of the damage you deal as health and 0.5% of your maximum health every second.", "Voce recupera 4% a mais do dano que causa em vida e 0,5% da sua vida maxima por segundo.",
		function(t) t.leech = t.leech + 4 t.regen = {percent = 0.5, ticks = 10, interval = 1000} end, true)
}, {icon = "flame"})
