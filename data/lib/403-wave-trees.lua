-- Spell trees of the area spells (Fire Wave, Energy Beam, Thunderstorm, Great Energy Beam, Great Fireball, Energy Wave). The scripts use the
-- engine of data/lib/403-wave.lua, which understands the fields the nodes write (see the list at the top of that file). Same layout as the
-- other trees: tier 1 (status on everything hit, +8% damage, resistance shred), tier 2 (haste for hitting 3+, execute, bonus against the
-- status), the glyph, and a branch of 2 nodes + 1 keystone for each glyph.
-- Loaded after 403-spelltree.lua (SpellTree) and before the spell scripts.

local function node(id, icon, name, tier, cost, en, pt, apply, extra)
	local n = {id = id, icon = icon, name = name, tier = tier, cost = cost, description = en, descriptionPt = pt, apply = apply}
	for field, value in pairs(extra or {}) do
		n[field] = value
	end

	return n
end

-- slot: the position of the node in the saved data of the players. NEVER change it (see 403-spelltree.lua and 403-spelltree-slots.lua)
local function branch(letter, keystone, slot)
	return {glyph = letter, keystone = keystone, slot = slot}
end

local function addAfflicted(t, percent)
	t.afflicted = {percent = (t.afflicted and t.afflicted.percent or 0) + percent}
end

-- tier 1 and tier 2 shared by the six spells; `s` names things and gives the status node
local function common(s)
	return {
		node(s.status.id, s.status.icon, s.status.name, 1, 15, s.status.en, s.status.pt, s.status.apply, {slot = 1}),
		node("edge", "sword", s.edge, 1, 10, "+8% damage per rank.", "+8% de dano por rank.",
			function(t, rank) t.damage = (t.damage or 1) * (1 + 0.08 * rank) end, {max = 2, slot = 2}),
		node("shred", "crack", s.shred, 1, 15, "Every monster hit loses 8% " .. s.element .. " resistance for 6 seconds.",
			"Todo monstro atingido perde 8% de resistencia a " .. s.elementPt .. " por 6 segundos.",
			function(t) Strike.addResist(t, "resist", 8, 6000) end, {slot = 3}),

		node("momentum", "wing", s.momentum, 2, 30, "If the spell hits 3 or more enemies, you gain haste for 3 seconds.",
			"Se a magia atingir 3 ou mais inimigos, voce ganha haste por 3 segundos.", function(t) t.crowdHaste = {min = 3, duration = 3000} end, {slot = 4}),
		node("cull", "skull", s.cull, 2, 30, "Enemies with 30% health or less take an extra 40% of the damage of the spell.",
			"Inimigos com 30% de vida ou menos levam 40% a mais do dano da magia.", function(t) t.execute = {below = 30, damage = 1.4} end, {slot = 5}),
		node("feast", "burst", s.feast, 2, 30, "Enemies that are " .. s.afflicted .. " take an extra 15% of the damage of the spell.",
			"Inimigos " .. s.afflictedPt .. " levam 15% a mais do dano da magia.", function(t) addAfflicted(t, 15) end, {slot = 6})
	}
end

local function append(list, more)
	for _, item in ipairs(more) do
		table.insert(list, item)
	end

	return list
end

-- --- Fire Wave -----------------------------------------------------------------------------------------------------
-- glyph A Great Wave (wide), glyph B Scorching Wave (burn)
SpellTree.define("attack/fire wave", append(common({
	element = "fire", elementPt = "fogo", afflicted = "burning", afflictedPt = "queimando",
	edge = "Kindled Wave", shred = "Melting Heat", momentum = "Wildfire Rush", cull = "Cinder Finish", feast = "Fuel the Flames",
	status = {id = "scorch", icon = "flame", name = "Scorch",
		en = "Every enemy hit burns for 25% of the average damage of the spell over 5 seconds (adds up with the burn of the glyph).",
		pt = "Todo inimigo atingido queima por 25% do dano medio da magia ao longo de 5 segundos (soma com a queimadura do glifo).",
		apply = function(t) Strike.addDot(t, "burn", 25, 5, 1000) end}
}), {
	node("trail", "flame", "Trailing Flames", 4, 40, "Each tile hit has a 35% chance to keep burning: 3 hits over 3 seconds, 75% of the damage in total.",
		"Cada tile atingido tem 35% de chance de continuar queimando: 3 golpes em 3 segundos, 75% do dano no total.",
		function(t) t.zone = {chance = 35, ticks = 3, interval = 1000, percent = 75} end, branch("A", nil, 7)),
	node("haze", "crack", "Heat Haze", 4, 40, "Monsters hit lose 10% more fire resistance.",
		"Monstros atingidos perdem 10% a mais de resistencia a fogo.",
		function(t) Strike.addResist(t, "resist", 10, 6000) end, branch("A", nil, 8)),
	node("inferno", "meteor", "Inferno Wave", 4, 100, "The wave comes again 0.6 seconds later, with 60% of the damage.",
		"A onda vem de novo 0,6 segundo depois, com 60% do dano.",
		function(t) t.echo = {delay = 600, share = 0.6} end, branch("A", true, 9)),

	node("slowburn", "wing", "Slow Burn", 4, 40, "The burn lasts 6 seconds longer and deals 20% more.",
		"A queimadura dura 6 segundos a mais e causa 20% a mais.",
		function(t) t.burn = {percent = t.burn.percent + 20, ticks = t.burn.ticks + 3, interval = t.burn.interval} end, branch("B", nil, 10)),
	node("spreadfire", "spread", "Spreading Fire", 4, 40, "The burn also lands on creatures within 1 sqm of each enemy hit, with half of it.",
		"A queimadura tambem atinge criaturas a ate 1 sqm de cada inimigo atingido, com metade dela.",
		function(t) t.splash = {radius = 1, share = 0.5} end, branch("B", nil, 11)),
	node("pyre", "mark", "Pyre Wave", 4, 100, "Enemies that are already burning take an extra 50% of the damage of the wave.",
		"Inimigos que ja estao queimando levam 50% a mais do dano da onda.",
		function(t) addAfflicted(t, 50) end, branch("B", true, 12))
}), {icon = "flame"})

-- --- Energy Beam ---------------------------------------------------------------------------------------------------
-- glyph A Overcharged Beam (+15%), glyph B Static Rush (haste)
SpellTree.define("attack/energy beam", append(common({
	element = "energy", elementPt = "energia", afflicted = "shocked", afflictedPt = "chocados",
	edge = "Overdrive", shred = "Conductive Mark", momentum = "Static Dash", cull = "Finishing Bolt", feast = "Short Circuit",
	status = {id = "shock", icon = "bolt", name = "Static Shock",
		en = "Every enemy hit is shocked for 25% of the average damage of the spell over 5 seconds.",
		pt = "Todo inimigo atingido leva choque de 25% do dano medio da magia ao longo de 5 segundos.",
		apply = function(t) Strike.addDot(t, "dot", 25, 5, 1000) end}
}), {
	node("focus", "push", "Focused Beam", 4, 40, "The beam reaches 7 sqm instead of 5.",
		"O feixe alcanca 7 sqm em vez de 5.", function(t) t.area = "reach" end, branch("A", nil, 7)),
	node("numb", "burst", "Paralyzing Current", 4, 40, "Every enemy hit is slowed by 30% for 3 seconds.",
		"Todo inimigo atingido fica 30% mais lento por 3 segundos.",
		function(t) t.chill = {percent = 0.3, duration = 3000} end, branch("A", nil, 8)),
	node("overload", "star", "Overload", 4, 100, "Each enemy hit takes an extra 4% of the damage for every OTHER enemy hit (up to 20%).",
		"Cada inimigo atingido leva 4% a mais do dano por cada OUTRO inimigo atingido (ate 20%).",
		function(t) t.crowd = {percent = 4, max = 20} end, branch("A", true, 9)),

	node("quick", "wing", "Quickened Pulse", 4, 40, "The chance of haste goes from 25% to 40%.",
		"A chance de haste vai de 25% para 40%.",
		function(t) t.haste = {chance = 40, duration = t.haste.duration} end, branch("B", nil, 10)),
	node("longrush", "wing", "Long Rush", 4, 40, "The haste lasts 8 seconds instead of 5.",
		"O haste dura 8 segundos em vez de 5.",
		function(t) t.haste = {chance = t.haste.chance, duration = 8000} end, branch("B", nil, 11)),
	node("surge", "meteor", "Surge", 4, 100, "While you have haste, the beam deals 25% more damage.",
		"Enquanto voce tem haste, o feixe causa 25% a mais de dano.",
		function(t) t.hasted = {percent = 25} end, branch("B", true, 12))
}), {icon = "bolt"})

-- --- Thunderstorm --------------------------------------------------------------------------------------------------
-- glyph A Storm Web (smaller area + chain), glyph B Lingering Storm (zone)
SpellTree.define("attack/thunderstorm", append(common({
	element = "energy", elementPt = "energia", afflicted = "shocked", afflictedPt = "chocados",
	edge = "Rising Storm", shred = "Charged Air", momentum = "Storm Rush", cull = "Thunder Finish", feast = "Static Field",
	status = {id = "shock", icon = "bolt", name = "Static Shock",
		en = "Every enemy hit is shocked for 25% of the average damage of the spell over 5 seconds.",
		pt = "Todo inimigo atingido leva choque de 25% do dano medio da magia ao longo de 5 segundos.",
		apply = function(t) Strike.addDot(t, "dot", 25, 5, 1000) end}
}), {
	node("wider", "spread", "Wider Web", 4, 40, "The chain lightnings jump 1 more time.",
		"Os raios em cadeia saltam mais 1 vez.",
		function(t) t.chain = {bounces = t.chain.bounces + 1, damage = t.chain.damage, range = t.chain.range, delay = t.chain.delay} end, branch("A", nil, 7)),
	node("charged", "bolt", "Charged Web", 4, 40, "The creatures the chains jump to are shocked too, for 30% of an average hit over 6 seconds.",
		"As criaturas para onde as cadeias saltam tambem levam choque, de 30% de um golpe medio ao longo de 6 segundos.",
		function(t) t.chainDot = {percent = 30, ticks = 6, interval = 1000} end, branch("A", nil, 8)),
	node("tempest", "meteor", "Tempest Web", 4, 100, "The chains jump 2 more times and lose no damage (100% instead of 50%).",
		"As cadeias saltam mais 2 vezes e nao perdem dano (100% em vez de 50%).",
		function(t) t.chain = {bounces = t.chain.bounces + 2, damage = 1, range = t.chain.range, delay = t.chain.delay} end, branch("A", true, 9)),

	node("crackle", "bolt", "Crackling Ground", 4, 40, "The chance of a tile to keep zapping goes from 20% to 35%.",
		"A chance de um tile continuar dando choques vai de 20% para 35%.",
		function(t) t.zone = {chance = t.zone.chance + 15, ticks = t.zone.ticks, interval = t.zone.interval, percent = t.zone.percent} end, branch("B", nil, 10)),
	node("lasting", "wing", "Lasting Charge", 4, 40, "The zones zap for 2.5 seconds longer and deal 50% more in total.",
		"As zonas dao choque por 2,5 segundos a mais e causam 50% a mais no total.",
		function(t) t.zone = {chance = t.zone.chance, ticks = t.zone.ticks + 5, interval = t.zone.interval, percent = t.zone.percent + 50} end, branch("B", nil, 11)),
	node("eye", "star", "Eye of the Storm", 4, 100, "Creatures standing on a zapping tile are slowed by 30%.",
		"Criaturas em um tile que da choque ficam 30% mais lentas.",
		function(t)
			t.zone = {chance = t.zone.chance, ticks = t.zone.ticks, interval = t.zone.interval, percent = t.zone.percent,
				slow = {percent = 0.3, duration = 1500}}
		end, branch("B", true, 12))
}), {icon = "meteor"})

-- --- Great Energy Beam ---------------------------------------------------------------------------------------------
-- glyph A Longshot Beam (long + 10%), glyph B Conductive Beam (resist)
SpellTree.define("attack/great energy beam", append(common({
	element = "energy", elementPt = "energia", afflicted = "shocked", afflictedPt = "chocados",
	edge = "Great Overdrive", shred = "Conductive Mark", momentum = "Static Dash", cull = "Finishing Bolt", feast = "Short Circuit",
	status = {id = "shock", icon = "bolt", name = "Static Shock",
		en = "Every enemy hit is shocked for 25% of the average damage of the spell over 5 seconds.",
		pt = "Todo inimigo atingido leva choque de 25% do dano medio da magia ao longo de 5 segundos.",
		apply = function(t) Strike.addDot(t, "dot", 25, 5, 1000) end}
}), {
	node("overload", "sword", "Overload", 4, 40, "+10% damage.", "+10% de dano.",
		function(t) t.damage = (t.damage or 1) * 1.1 end, branch("A", nil, 7)),
	node("broad", "cross", "Broad Beam", 4, 40, "The beam is 3 sqm wide.",
		"O feixe tem 3 sqm de largura.", function(t) t.broad = true end, branch("A", nil, 8)),
	node("sunbeam", "meteor", "Sunbeam", 4, 100, "The beam fires again 0.5 seconds later, with 50% of the damage.",
		"O feixe dispara de novo 0,5 segundo depois, com 50% do dano.",
		function(t) t.echo = {delay = 500, share = 0.5} end, branch("A", true, 9)),

	node("drain", "crack", "Deep Drain", 4, 40, "The monsters lose 10% more energy resistance.",
		"Os monstros perdem 10% a mais de resistencia a energia.",
		function(t) Strike.addResist(t, "resist", 10, 0) end, branch("B", nil, 10)),
	node("lingering", "wing", "Lingering Drain", 4, 40, "The resistance loss lasts 6 seconds longer.",
		"A perda de resistencia dura 6 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent, duration = t.resist.duration + 6000} end, branch("B", nil, 11)),
	node("conduction", "star", "Total Conduction", 4, 100, "The monsters also lose 15% resistance to every other element for 8 seconds.",
		"Os monstros tambem perdem 15% de resistencia a todos os outros elementos por 8 segundos.",
		function(t) t.resistAll = {percent = 15, duration = 8000} end, branch("B", true, 12))
}), {icon = "bolt"})

-- --- Great Fireball ------------------------------------------------------------------------------------------------
-- glyph A Compact Fireball (smaller area + 15%), glyph B Kindling (bonus against burning)
SpellTree.define("attack/great fireball", append(common({
	element = "fire", elementPt = "fogo", afflicted = "burning", afflictedPt = "queimando",
	edge = "Blazing Core", shred = "Melting Heat", momentum = "Wildfire Rush", cull = "Cinder Finish", feast = "Fuel the Flames",
	status = {id = "ignite", icon = "flame", name = "Ignite",
		en = "Every enemy hit burns for 25% of the average damage of the spell over 5 seconds.",
		pt = "Todo inimigo atingido queima por 25% do dano medio da magia ao longo de 5 segundos.",
		apply = function(t) Strike.addDot(t, "burn", 25, 5, 1000) end}
}), {
	node("hot", "sword", "Searing Core", 4, 40, "+10% damage.", "+10% de dano.",
		function(t) t.damage = (t.damage or 1) * 1.1 end, branch("A", nil, 7)),
	node("bullseye", "mark", "Bullseye", 4, 40, "The creature in the center takes an extra 30% of the damage of the spell.",
		"A criatura do centro leva 30% a mais do dano da magia.", function(t) t.bullseye = {percent = 30} end, branch("A", nil, 8)),
	node("supernova", "meteor", "Supernova", 4, 100, "A second explosion follows 0.5 seconds later, with 50% of the damage.",
		"Uma segunda explosao vem 0,5 segundo depois, com 50% do dano.",
		function(t) t.echo = {delay = 500, share = 0.5} end, branch("A", true, 9)),

	node("fuel", "burst", "Fuel the Fire", 4, 40, "Burning creatures take an extra 15% more (30% in total).",
		"Criaturas queimando levam 15% a mais (30% no total).",
		function(t) t.burnBonus = {percent = t.burnBonus.percent + 15} end, branch("B", nil, 10)),
	node("cinders", "wing", "Smoldering Cinders", 4, 40, "The burn lasts 5 seconds longer and deals 20% more.",
		"A queimadura dura 5 segundos a mais e causa 20% a mais.",
		function(t)
			if(t.burn) then
				t.burn = {percent = t.burn.percent + 20, ticks = t.burn.ticks + 5, interval = t.burn.interval}
			else
				t.burn = {percent = 20, ticks = 10, interval = 1000}
			end
		end, branch("B", nil, 11)),
	node("reaction", "cross", "Chain Reaction", 4, 100, "Burning creatures explode: a cross of 5 tiles takes 30% of the damage of the spell.",
		"Criaturas queimando explodem: uma cruz de 5 tiles leva 30% do dano da magia.",
		function(t) t.blast = {share = 0.3} end, branch("B", true, 12))
}), {icon = "flame"})

-- --- Energy Wave ---------------------------------------------------------------------------------------------------
-- glyph A Shockwave (push), glyph B Mana Siphon (siphon)
SpellTree.define("attack/energy wave", append(common({
	element = "energy", elementPt = "energia", afflicted = "shocked", afflictedPt = "chocados",
	edge = "Surging Wave", shred = "Conductive Mark", momentum = "Current Dash", cull = "Finishing Bolt", feast = "Short Circuit",
	status = {id = "shock", icon = "bolt", name = "Arc Burn",
		en = "Every enemy hit is shocked for 25% of the average damage of the spell over 5 seconds.",
		pt = "Todo inimigo atingido leva choque de 25% do dano medio da magia ao longo de 5 segundos.",
		apply = function(t) Strike.addDot(t, "dot", 25, 5, 1000) end}
}), {
	node("slowpush", "burst", "Stunning Push", 4, 40, "The creatures pushed are slowed by 40% for 3 seconds.",
		"As criaturas empurradas ficam 40% mais lentas por 3 segundos.",
		function(t) t.pushSlow = {percent = 0.4, duration = 3000} end, branch("A", nil, 7)),
	node("farpush", "push", "Far Push", 4, 40, "The creatures are pushed 2 sqm instead of 1.",
		"As criaturas sao empurradas 2 sqm em vez de 1.", function(t) t.pushTwice = true end, branch("A", nil, 8)),
	node("wall", "skull", "Crushing Wall", 4, 100, "A creature that cannot be pushed (a wall or another creature behind it) takes an extra 60% of the damage.",
		"Uma criatura que nao pode ser empurrada (parede ou outra criatura atras) leva 60% a mais do dano.",
		function(t) t.wallHit = {percent = 60} end, branch("A", true, 9)),

	node("deepsiphon", "drop", "Deep Siphon", 4, 40, "Each enemy gives back 8% of the average damage as mana instead of 5%.",
		"Cada inimigo devolve 8% do dano medio em mana, em vez de 5%.",
		function(t) t.siphon = {percent = 8, targets = t.siphon.targets} end, branch("B", nil, 10)),
	node("sharing", "spread", "Shared Current", 4, 40, "Party members within 5 sqm recover half of that mana.",
		"Membros da party a ate 5 sqm recuperam metade dessa mana.",
		function(t) t.siphonParty = {share = 0.5, radius = 5} end, branch("B", nil, 11)),
	node("overflow", "star", "Overflow", 4, 100, "You and your party within 5 sqm also recover health equal to half of the mana siphoned.",
		"Voce e sua party a ate 5 sqm tambem recuperam vida igual a metade da mana drenada.",
		function(t) t.siphonHeal = {share = 0.5} end, branch("B", true, 12))
}), {icon = "bolt"})

-- --- the ultimates: Rage of the Skies and Hells Core -----------------------------------------------------------------
-- Same tiers 1 and 2, except that the "haste for hitting 3+" is a haste when you cast (a rain has no single list of creatures hit).
-- The per-hit nodes also work on the bolts of a rain, scaled by the share of each bolt.

local function copy(source, changes)
	local result = {}
	for field, value in pairs(source) do
		result[field] = value
	end

	for field, value in pairs(changes or {}) do
		result[field] = value
	end

	return result
end

local function ultimate(spec)
	local list = common(spec)
	list[4] = node("surge", "wing", spec.momentum, 2, 30, "You gain haste for 3 seconds when you cast the spell.",
		"Voce ganha haste por 3 segundos ao lancar a magia.", function(t) t.haste = {chance = 100, duration = 3000} end, {slot = 4})
	return list
end

-- Rage of the Skies: glyph A Skyfall (rain), glyph B Storm Rage (buff)
SpellTree.define("attack/rage of the skies", append(ultimate({
	element = "energy", elementPt = "energia", afflicted = "shocked", afflictedPt = "chocados",
	edge = "Rising Fury", shred = "Charged Air", momentum = "Storm Dash", cull = "Thunder Finish", feast = "Static Field",
	status = {id = "shock", icon = "bolt", name = "Static Shock",
		en = "Every enemy hit is shocked for 25% of the average damage of the spell over 5 seconds (a bolt of the rain gives a share of it).",
		pt = "Todo inimigo atingido leva choque de 25% do dano medio da magia ao longo de 5 segundos (um raio da chuva da uma parte disso).",
		apply = function(t) Strike.addDot(t, "dot", 25, 5, 1000) end}
}), {
	node("clouds", "spread", "Heavy Clouds", 4, 40, "15 more lightning bolts fall (75 instead of 60).",
		"Caem 15 raios a mais (75 em vez de 60).", function(t) t.rain = copy(t.rain, {drops = t.rain.drops + 15}) end, branch("A", nil, 7)),
	node("widerstorm", "cross", "Wider Storm", 4, 40, "The storm covers a radius of 8 sqm instead of 6.",
		"A tempestade cobre um raio de 8 sqm em vez de 6.", function(t) t.rain = copy(t.rain, {radius = t.rain.radius + 2}) end, branch("A", nil, 8)),
	node("endless", "meteor", "Endless Storm", 4, 100, "The storm lasts 3 seconds longer and 25 more bolts fall.",
		"A tempestade dura 3 segundos a mais e caem 25 raios a mais.",
		function(t) t.rain = copy(t.rain, {duration = t.rain.duration + 3000, drops = t.rain.drops + 25}) end, branch("A", true, 9)),

	node("lingering", "wing", "Lingering Storm", 4, 40, "Storm Rage lasts 5 seconds longer.",
		"O Storm Rage dura 5 segundos a mais.", function(t) t.buff = copy(t.buff, {duration = t.buff.duration + 5000}) end, branch("B", nil, 10)),
	node("sharpened", "sword", "Sharpened Storm", 4, 40, "Storm Rage gives 10% more critical chance and 15% more energy damage.",
		"O Storm Rage da 10% a mais de chance de critico e 15% a mais de dano de energia.",
		function(t) t.buff = copy(t.buff, {critical = t.buff.critical + 10, amp = t.buff.amp + 15}) end, branch("B", nil, 11)),
	node("heart", "star", "Storm Heart", 4, 100, "While Storm Rage lasts you recover 1% of your maximum health every second.",
		"Enquanto o Storm Rage dura voce recupera 1% da sua vida maxima por segundo.",
		function(t) t.buff = copy(t.buff, {regen = {percent = 1}}) end, branch("B", true, 12))
}), {icon = "meteor"})

-- Hells Core: glyph A Infernal Legion (summon), glyph B Meteor Storm (rain)
SpellTree.define("attack/hells core", append(ultimate({
	element = "fire", elementPt = "fogo", afflicted = "burning", afflictedPt = "queimando",
	edge = "Infernal Edge", shred = "Melting Heat", momentum = "Hellish Dash", cull = "Cinder Finish", feast = "Fuel the Flames",
	status = {id = "scorch", icon = "flame", name = "Scorch",
		en = "Every enemy hit burns for 25% of the average damage of the spell over 5 seconds (a meteor gives a share of it).",
		pt = "Todo inimigo atingido queima por 25% do dano medio da magia ao longo de 5 segundos (um meteoro da uma parte disso).",
		apply = function(t) Strike.addDot(t, "burn", 25, 5, 1000) end}
}), {
	node("pact", "wing", "Longer Pact", 4, 40, "The infernal creatures fight for 4 seconds longer.",
		"As criaturas infernais lutam por 4 segundos a mais.",
		function(t) t.summon = copy(t.summon, {duration = t.summon.duration + 4000}) end, branch("A", nil, 7)),
	node("legion", "spread", "Larger Legion", 4, 40, "Up to 14 creatures instead of 10.",
		"Ate 14 criaturas em vez de 10.", function(t) t.summon = copy(t.summon, {max = t.summon.max + 4}) end, branch("A", nil, 8)),
	node("demon", "skull", "Demon Lord", 4, 100, "Each creature is of the kind one step above in the list (a Fire Devil becomes a Fire Elemental...).",
		"Cada criatura e do tipo um degrau acima na lista (um Fire Devil vira um Fire Elemental...).",
		function(t) t.summon = copy(t.summon, {boost = 1}) end, branch("A", true, 9)),

	node("meteors", "meteor", "More Meteors", 4, 40, "16 more meteors fall (64 instead of 48).",
		"Caem 16 meteoros a mais (64 em vez de 48).", function(t) t.rain = copy(t.rain, {drops = t.rain.drops + 16}) end, branch("B", nil, 10)),
	node("fall", "cross", "Wider Fall", 4, 40, "The meteors fall within a radius of 7 sqm instead of 5.",
		"Os meteoros caem num raio de 7 sqm em vez de 5.", function(t) t.rain = copy(t.rain, {radius = t.rain.radius + 2}) end, branch("B", nil, 11)),
	node("scorched", "flame", "Scorched Earth", 4, 100, "Each meteor has a 60% chance to leave its tile burning: 3 hits over 3 seconds, 15% of the damage in total.",
		"Cada meteoro tem 60% de chance de deixar o tile em chamas: 3 golpes em 3 segundos, 15% do dano no total.",
		function(t) t.zone = {chance = 60, ticks = 3, interval = 1000, percent = 15} end, branch("B", true, 12))
}), {icon = "meteor"})
