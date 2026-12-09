-- Spell trees of the Strike spells (Energy, Terra, Ice and Death Strike). The scripts use the engine of data/lib/403-strike.lua, which
-- understands the fields the nodes write (see the list at the top of that file). Same layout as the Flame Strike tree:
--   tier 1: status of the element, +8% damage (2 ranks), resistance shred      tier 2: haste on kill, execute, bonus against the status
--   glyph A / B (the existing glyphs)  ->  branch of 2 nodes + 1 keystone each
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

-- tier 1 and tier 2 shared by the four spells; `s` names things and gives the status node
local function common(s)
	return {
		node(s.status.id, s.status.icon, s.status.name, 1, 15, s.status.en, s.status.pt, s.status.apply, {slot = 1}),
		node("edge", "sword", s.edge, 1, 10, "+8% damage per rank.", "+8% de dano por rank.",
			function(t, rank) t.damage = (t.damage or 1) * (1 + 0.08 * rank) end, {max = 2, slot = 2}),
		node("shred", "crack", s.shred, 1, 15, "The monster loses 8% " .. s.element .. " resistance for 6 seconds.",
			"O monstro perde 8% de resistencia a " .. s.elementPt .. " por 6 segundos.",
			function(t) Strike.addResist(t, "resist", 8, 6000) end, {slot = 3}),

		node("rush", "wing", s.rush, 2, 30, "If the hit kills the target, you gain haste for 3 seconds.",
			"Se o golpe matar o alvo, voce ganha haste por 3 segundos.", function(t) t.onKill = {haste = 3000} end, {slot = 4}),
		node("finish", "skull", s.finish, 2, 30, "+40% damage against a target with 30% health or less.",
			"+40% de dano em alvo com 30% de vida ou menos.", function(t) t.execute = {below = 30, damage = 1.4} end, {slot = 5}),
		node("feast", "burst", s.feast, 2, 30, "+15% damage against a " .. s.afflicted .. " target.",
			"+15% de dano em alvo " .. s.afflictedPt .. ".", function(t) addAfflicted(t, 15) end, {slot = 6})
	}
end

local function append(list, more)
	for _, item in ipairs(more) do
		table.insert(list, item)
	end

	return list
end

-- --- Energy Strike -------------------------------------------------------------------------------------------------
-- glyph A Triple Thunder (multi), glyph B Chain Lightning (chain)
SpellTree.define("attack/energy strike", append(common({
	element = "energy", elementPt = "energia", afflicted = "shocked", afflictedPt = "chocado",
	edge = "Overcharge", shred = "Conductive Mark", rush = "Static Rush", finish = "Finishing Bolt", feast = "Short Circuit",
	status = {id = "charge", icon = "bolt", name = "Static Charge",
		en = "The target is shocked for 30% of the damage of the hit over 6 seconds.",
		pt = "O alvo leva choque de 30% do dano do golpe ao longo de 6 segundos.",
		apply = function(t) Strike.addDot(t, "dot", 30, 6, 1000) end}
}), {
	node("fast", "wing", "Faster Thunder", 4, 40, "The 3 hits come every 0.12 seconds instead of every 0.2.",
		"Os 3 golpes saem a cada 0,12 segundo, em vez de 0,2.",
		function(t) t.multi = {hits = t.multi.hits, interval = 120} end, branch("A", nil, 7)),
	node("echo", "bolt", "Thunder Echo", 4, 40, "A 4th hit follows the 3 of Triple Thunder.",
		"Um 4o golpe segue os 3 do Triple Thunder.",
		function(t) t.multi = {hits = t.multi.hits + 1, interval = t.multi.interval} end, branch("A", nil, 8)),
	node("clap", "star", "Thunderclap", 4, 100, "Each hit has a 15% chance to stop the target for 1 second.",
		"Cada golpe tem 15% de chance de parar o alvo por 1 segundo.",
		function(t) t.stun = {chance = 15, ms = 1000} end, branch("A", true, 9)),

	node("arc", "spread", "Longer Arc", 4, 40, "The lightning jumps to 1 more creature.",
		"O raio salta para mais 1 criatura.",
		function(t) t.chain = {bounces = t.chain.bounces + 1, damage = t.chain.damage, range = t.chain.range, delay = t.chain.delay} end, branch("B", nil, 10)),
	node("conduct", "bolt", "Conductive Chain", 4, 40, "The creatures the lightning jumps to are shocked too, for 30% of an average hit over 6 seconds.",
		"As criaturas para onde o raio salta tambem levam choque, de 30% de um golpe medio ao longo de 6 segundos.",
		function(t) t.chainDot = {percent = 30, ticks = 6, interval = 1000} end, branch("B", nil, 11)),
	node("conduit", "meteor", "Storm Conduit", 4, 100, "The ricochets lose no damage: each one deals 100% instead of 70%.",
		"Os ricochetes nao perdem dano: cada um causa 100% em vez de 70%.",
		function(t) t.chain = {bounces = t.chain.bounces, damage = 1, range = t.chain.range, delay = t.chain.delay} end, branch("B", true, 12))
}), {icon = "bolt"})

-- --- Terra Strike --------------------------------------------------------------------------------------------------
-- glyph A Toxic Earth (poison), glyph B Withering Earth (resist)
SpellTree.define("attack/terra strike", append(common({
	element = "earth", elementPt = "terra", afflicted = "poisoned", afflictedPt = "envenenado",
	edge = "Gnarled Edge", shred = "Rotting Armor", rush = "Verdant Rush", finish = "Crushing Finish", feast = "Festering Wounds",
	status = {id = "venom", icon = "drop", name = "Venom",
		en = "The target is poisoned for 25% of the damage of the hit over 5 seconds (adds up with the poison of the glyph).",
		pt = "O alvo e envenenado com 25% do dano do golpe ao longo de 5 segundos (soma com o veneno do glifo).",
		apply = function(t) Strike.addDot(t, "poison", 25, 5, 1000) end}
}), {
	node("virulent", "drop", "Virulent Spores", 4, 40, "The poison lasts 4 seconds longer.",
		"O veneno dura 4 segundos a mais.",
		function(t) t.poison = {percent = t.poison.percent, ticks = t.poison.ticks + 4, interval = t.poison.interval} end, branch("A", nil, 7)),
	node("spores", "spread", "Spreading Spores", 4, 40, "The poison also lands on creatures within 1 sqm of the target, with half of it.",
		"O veneno tambem atinge criaturas a ate 1 sqm do alvo, com metade dele.",
		function(t) t.splash = {radius = 1, share = 0.5} end, branch("A", nil, 8)),
	node("plague", "skull", "Plague Bearer", 4, 100, "The poison deals 50% more of the hit and reaches creatures within 2 sqm of the target.",
		"O veneno causa 50% a mais do golpe e alcanca criaturas a ate 2 sqm do alvo.",
		function(t)
			t.poison = {percent = t.poison.percent + 50, ticks = t.poison.ticks, interval = t.poison.interval}
			t.splash = {radius = 2, share = 0.5}
		end, branch("A", true, 9)),

	node("deeprot", "crack", "Deep Rot", 4, 40, "The monster loses 10% more earth resistance.",
		"O monstro perde 10% a mais de resistencia a terra.",
		function(t) Strike.addResist(t, "resist", 10, 0) end, branch("B", nil, 10)),
	node("lasting", "wing", "Lingering Rot", 4, 40, "The resistance loss lasts 8 seconds longer.",
		"A perda de resistencia dura 8 segundos a mais.",
		function(t) t.resist = {percent = t.resist.percent, duration = t.resist.duration + 8000} end, branch("B", nil, 11)),
	node("blight", "star", "Blight", 4, 100, "The monster also loses 15% resistance to every other element for 10 seconds.",
		"O monstro tambem perde 15% de resistencia a todos os outros elementos por 10 segundos.",
		function(t) t.resistAll = {percent = 15, duration = 10000} end, branch("B", true, 12))
}), {icon = "drop"})

-- --- Ice Strike ----------------------------------------------------------------------------------------------------
-- glyph A Glacial Grip (paralyze), glyph B Frost Lance (pierce)
SpellTree.define("attack/ice strike", append(common({
	element = "ice", elementPt = "gelo", afflicted = "slowed", afflictedPt = "lento",
	edge = "Sharp Frost", shred = "Brittle Armor", rush = "Frostwalker", finish = "Shattering Finish", feast = "Shatter",
	status = {id = "chill", icon = "burst", name = "Chill",
		en = "Slows the target by 30% for 3 seconds.",
		pt = "Deixa o alvo 30% mais lento por 3 segundos.",
		apply = function(t) t.chill = {percent = 0.3, duration = 3000} end}
}), {
	node("deep", "shield", "Deep Freeze", 4, 40, "The paralysis lasts 1 second longer.",
		"A paralisia dura 1 segundo a mais.",
		function(t) t.paralyze = {percent = t.paralyze.percent, duration = t.paralyze.duration + 1000} end, branch("A", nil, 7)),
	node("brittle", "crack", "Brittle Ice", 4, 40, "+25% damage against a slowed target.",
		"+25% de dano em alvo lento.", function(t) addAfflicted(t, 25) end, branch("A", nil, 8)),
	node("zero", "star", "Absolute Zero", 4, 100, "20% chance to stop the target for 3 seconds.",
		"20% de chance de parar o alvo por 3 segundos.", function(t) t.stun = {chance = 20, ms = 3000} end, branch("A", true, 9)),

	node("longlance", "push", "Long Lance", 4, 40, "The lance reaches 8 sqm instead of 6.",
		"A lanca alcanca 8 sqm em vez de 6.", function(t) t.pierce = {length = t.pierce.length + 2} end, branch("B", nil, 10)),
	node("trail", "burst", "Shard Trail", 4, 40, "Every creature the lance goes through is slowed by 30% for 3 seconds.",
		"Toda criatura que a lanca atravessa fica 30% mais lenta por 3 segundos.",
		function(t) t.lineSlow = {percent = 0.3, duration = 3000} end, branch("B", nil, 11)),
	node("glacier", "meteor", "Glacier Spear", 4, 100, "Each creature already hit on the line adds 15% damage to the next one.",
		"Cada criatura ja atingida na linha soma 15% de dano a proxima.",
		function(t) t.pierceRamp = 15 end, branch("B", true, 12))
}), {icon = "burst"})

-- --- Death Strike --------------------------------------------------------------------------------------------------
-- glyph A Withering Death (resist), glyph B Dark Curse (curse)
SpellTree.define("attack/death strike", append(common({
	element = "death", elementPt = "morte", afflicted = "cursed", afflictedPt = "amaldicoado",
	edge = "Grim Edge", shred = "Dark Mark", rush = "Reaper's Rush", finish = "Merciless Death", feast = "Withering Touch",
	status = {id = "rot", icon = "spread", name = "Soul Rot",
		en = "Curses the target for 30% of the damage of the hit over 10 seconds (adds up with the curse of the glyph).",
		pt = "Amaldicoa o alvo com 30% do dano do golpe ao longo de 10 segundos (soma com a maldicao do glifo).",
		apply = function(t) Strike.addDot(t, "curse", 30, 5, 2000) end}
}), {
	node("decay", "crack", "Deeper Decay", 4, 40, "The monster loses 10% more death resistance.",
		"O monstro perde 10% a mais de resistencia a morte.",
		function(t) Strike.addResist(t, "resist", 10, 0) end, branch("A", nil, 7)),
	node("drain", "drop", "Soul Drain", 4, 40, "You recover 6% of the damage dealt as health.",
		"Voce recupera 6% do dano causado em vida.", function(t) t.leech = {life = 6} end, branch("A", nil, 8)),
	node("reaper", "mark", "Reaper's Mark", 4, 100, "Each cast on the same target within 8 seconds adds 12% damage, up to 5 stacks.",
		"Cada cast no mesmo alvo em ate 8 segundos soma 12% de dano, ate 5 stacks.",
		function(t) t.focus = {percent = 12, max = 5, duration = 8} end, branch("A", true, 9)),

	node("lingering", "wing", "Lingering Curse", 4, 40, "The curse lasts 6 seconds longer and deals 20% more.",
		"A maldicao dura 6 segundos a mais e causa 20% a mais.",
		function(t) t.curse = {percent = t.curse.percent + 20, ticks = t.curse.ticks + 3, interval = t.curse.interval} end, branch("B", nil, 10)),
	node("contagion", "spread", "Contagion", 4, 40, "The curse also lands on creatures within 1 sqm of the target, with half of it.",
		"A maldicao tambem atinge criaturas a ate 1 sqm do alvo, com metade dela.",
		function(t) t.splash = {radius = 1, share = 0.5} end, branch("B", nil, 11)),
	node("doom", "skull", "Doom", 4, 100, "A cursed target with 20% health or less pays all the rest of the curse at once.",
		"Um alvo amaldicoado com 20% de vida ou menos paga de uma vez todo o resto da maldicao.",
		function(t) t.detonate = {below = 20} end, branch("B", true, 12))
}), {icon = "skull"})
