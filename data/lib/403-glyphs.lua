-- Glyphs: every attack spell of the sorcerer, of the paladin, the druid, the knight, the cleric and every spell of the necromancer and of the assassin has two glyphs (A and B); the player picks ONE of them to change the spell.
-- Glyphs are bought with bestiary points (see doc/sistemas/04-bestiary.md); swapping to the other glyph costs only gold.
-- See doc/sistemas/42-glifos.md. Everything that can be tuned is in config.lua (glyph* keys).
--
-- Glyphs.spell(name)                 spell entry by name (nil if it has no glyphs)
-- Glyphs.get(cid, key)               the active glyph of the player for a spell key ("attack/flame strike"): glyph table, "A" | "B"
-- Glyphs.multiplier(cid, key, kind)  damage / healing multiplier of the active glyph (1 without glyph), used by SpellBalance
-- Glyphs.cost(spell)                 price in bestiary points of a glyph of that spell
-- Glyphs.requiredLevel(spell)        player level needed
-- Glyphs.swapGold(spell)             gold to swap the chosen glyph
-- Glyphs.freePoints(cid)             bestiary points not spent yet
-- Glyphs.choose(cid, spell, letter)  buys (points) or swaps (gold) the glyph. Returns true, message or false, reason
--
-- HOW TO DESIGN A GLYPH (fill the "glyphs" table of a spell below):
--   glyphs = {
--     A = {name = "Ember Trail", description = "what it does, in words (shown to the player)", descriptionPt = "o mesmo em portugues (opcional, sem acentos)", damage = 1.15},
--     B = {name = "...", description = "...", cooldown = ...}
--   }
--   damage / healing = multiplier applied by SpellBalance automatically. Anything else (burn, area, converted element...)
--   is read by the spell script: local glyph = Glyphs.get(cid, "attack/flame strike") and then glyph.<field>.
--   A spell with an empty "glyphs" table cannot be bought yet.
--
-- The ORDER of Glyphs.spells defines the storage of each spell (glyphStorageBase + position): never reorder, add at the end.

Glyphs = {
	vocations = {1, 3, 2, 4, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 29, 31, 33} -- base vocations (data/XML/vocations.xml) that have glyphs: 1 = sorcerer, 3 = paladin, 2 = druid, 4 = knight, 9 = cleric, 11 = necromancer, 13 = assassin, 15 = berserker, 17 = archer, 19 = geomancer, 21 = blood mage, 23 = dragon knight, 25 = hydromancer, 27 = monk, 29 = bard, 31 = spiritblade, 33 = hunter (promotions follow)
}

-- name, key (script in data/spells/scripts, no extension), level (lvl in spells.xml), the glyphs and vocation (base vocation that
-- can use them: 1 = sorcerer when omitted, 3 = paladin, 2 = druid, 4 = knight, 9 = cleric, 11 = necromancer, 13 = assassin)
Glyphs.spells = {
	{name = "Flame Strike", key = "attack/flame strike", level = 12, glyphs = {
		-- names are provisional
		A = {name = "Kinetic Flame", description = "+15% damage and a 30% chance to push the target 1 sqm away from you.",
			descriptionPt = "+15% de dano e 30% de chance de empurrar o alvo 1 sqm para longe de voce.",
			damage = 1.15, push = {chance = 30}},
		B = {name = "Cross Flame", description = "The strike also hits the 4 sqm around the target (a cross of 5 sqm).",
			descriptionPt = "O golpe tambem atinge os 4 sqm ao redor do alvo (uma cruz de 5 sqm).",
			area = "plus"}
	}},
	{name = "Energy Strike", key = "attack/energy strike", level = 12, glyphs = {
		-- names are provisional. damage = multiplier of EACH hit: 3 hits of 1.3 / 3 = 130% of the original in total
		A = {name = "Triple Thunder", description = "Strikes 3 times, once every 0.2 seconds, for a total of 130% of the original damage.",
			descriptionPt = "Golpeia 3 vezes, uma a cada 0,2 segundo, num total de 130% do dano original.",
			damage = 1.3 / 3, multi = {hits = 3, interval = 200}},
		-- damage = share of the original damage of each ricochet, range = sqm from the last creature hit, delay = ms between jumps
		B = {name = "Chain Lightning", description = "The lightning jumps to up to 2 more creatures within 3 sqm of the last one hit, each ricochet dealing 70% of the damage.",
			descriptionPt = "O raio salta para ate 2 criaturas a mais, a ate 3 sqm da ultima atingida, e cada ricochete causa 70% do dano.",
			chain = {bounces = 2, damage = 0.7, range = 3, delay = 150}}
	}},
	{name = "Terra Strike", key = "attack/terra strike", level = 13, glyphs = {
		-- names and numbers are provisional.
		-- poison: percent of the damage of the hit, paid in `ticks` hits, one every `interval` ms
		A = {name = "Toxic Earth", description = "Poisons the target for 50% of the damage of the strike, over 6 seconds.",
			descriptionPt = "Envenena o alvo com 50% do dano do golpe, ao longo de 6 segundos.",
			poison = {percent = 50, ticks = 6, interval = 1000}},
		-- resist: points of earth resistance taken from the monster for `duration` ms (before the hit, so the hit already benefits)
		B = {name = "Withering Earth", description = "Lowers the earth resistance of the monster by 10% for 10 seconds.",
			descriptionPt = "Reduz em 10% a resistencia a terra do monstro por 10 segundos.",
			resist = {percent = 10, duration = 10000}}
	}},
	{name = "Ice Strike", key = "attack/ice strike", level = 15, glyphs = {
		-- paralyze: slow in % (0.95 = almost stopped) for `duration` ms
		A = {name = "Glacial Grip", description = "Paralyzes the target for 1.5 seconds.",
			descriptionPt = "Paralisa o alvo por 1,5 segundo.",
			paralyze = {percent = 0.95, duration = 1500}},
		-- pierce: the strike goes through the target and hits everyone on its path, up to `length` sqm from you (walls stop it)
		B = {name = "Frost Lance", description = "The ice goes through the target and hits every creature on its path, up to 6 sqm from you.",
			descriptionPt = "O gelo atravessa o alvo e atinge todas as criaturas no caminho, ate 6 sqm de voce.",
			pierce = {length = 6}}
	}},
	{name = "Death Strike", key = "attack/death strike", level = 16, glyphs = {
		-- names and numbers are provisional
		A = {name = "Withering Death", description = "Lowers the death resistance of the monster by 10% for 10 seconds.",
			descriptionPt = "Reduz em 10% a resistencia a morte do monstro por 10 segundos.",
			resist = {percent = 10, duration = 10000}},
		-- curse: percent of the damage of the hit, paid in `ticks` hits, one every `interval` ms (darkness damage over time)
		B = {name = "Dark Curse", description = "Curses the target: 50% of the damage of the strike again as darkness damage over 10 seconds.",
			descriptionPt = "Amaldicoa o alvo: mais 50% do dano do golpe como dano de trevas, ao longo de 10 segundos.",
			curse = {percent = 50, ticks = 5, interval = 2000}}
	}},
	{name = "Fire Wave", key = "attack/fire wave", level = 18, glyphs = {
		-- names and numbers are provisional
		A = {name = "Great Wave", description = "A bigger wave: 1 more sqm of range and 2 more sqm of width at the far end.",
			descriptionPt = "Uma onda maior: 1 sqm a mais de alcance e 2 sqm a mais de largura na ponta.",
			wide = true},
		-- burn: percent of the average damage of the spell, paid in `ticks` hits, one every `interval` ms
		B = {name = "Scorching Wave", description = "Every creature hit burns for 50% of the average damage of the wave, over 10 seconds.",
			descriptionPt = "Toda criatura atingida queima por 50% do dano medio da onda, ao longo de 10 segundos.",
			burn = {percent = 50, ticks = 5, interval = 2000}}
	}},
	{name = "Energy Beam", key = "attack/energy beam", level = 23, glyphs = {
		-- names and numbers are provisional
		A = {name = "Overcharged Beam", description = "+15% damage.",
			descriptionPt = "+15% de dano.", damage = 1.15},
		-- haste: chance in % per cast and duration in ms (same speed bonus as the Haste spell, +30%)
		B = {name = "Static Rush", description = "25% chance to gain haste (+30% speed) for 5 seconds each time you cast the spell.",
			descriptionPt = "25% de chance de ganhar haste (+30% de velocidade) por 5 segundos cada vez que voce lanca a magia.",
			haste = {chance = 25, duration = 5000}}
	}},
	{name = "Thunderstorm", key = "attack/thunderstorm", level = 28, glyphs = {
		-- names and numbers are provisional
		-- chain: every enemy hit throws a lightning to up to `bounces` creatures that were not hit yet (damage = share of the spell)
		A = {name = "Storm Web", description = "The area is 1 sqm smaller, but every enemy hit throws a chain lightning (up to 2 jumps, 50% damage each) to creatures that were not hit.",
			descriptionPt = "A area fica 1 sqm menor, mas cada inimigo atingido solta um chain lightning (ate 2 saltos, 50% do dano cada) para criaturas que nao foram atingidas.",
			small = true, chain = {bounces = 2, damage = 0.5, range = 3, delay = 150}},
		-- zone: chance (%) of each tile hit to keep zapping: `ticks` hits, one every `interval` ms, 150% of the damage of the spell in total
		B = {name = "Lingering Storm", description = "Each tile hit has a 20% chance to keep zapping 10 times over 5 seconds, for 150% of the damage of the spell in total.",
			descriptionPt = "Cada tile atingido tem 20% de chance de continuar dando choques 10 vezes ao longo de 5 segundos, num total de 150% do dano da magia.",
			zone = {chance = 20, ticks = 10, interval = 500, percent = 150}}
	}},
	{name = "Great Energy Beam", key = "attack/great energy beam", level = 29, glyphs = {
		-- names and numbers are provisional (designed by Claude, not by the owner)
		-- long: a longer beam (10 sqm instead of 7) and a damage multiplier
		A = {name = "Longshot Beam", description = "The beam reaches 10 sqm instead of 7 and deals 10% more damage.",
			descriptionPt = "O feixe alcanca 10 sqm em vez de 7 e causa 10% mais dano.",
			long = true, damage = 1.1},
		-- resist: points of energy resistance taken from every monster hit for `duration` ms
		B = {name = "Conductive Beam", description = "Monsters hit lose 15% energy resistance for 8 seconds.",
			descriptionPt = "Monstros atingidos perdem 15% de resistencia a energia por 8 segundos.",
			resist = {percent = 15, duration = 8000}}
	}},
	{name = "Great Fireball", key = "attack/great fireball", level = 30, glyphs = {
		-- names and numbers are provisional
		A = {name = "Compact Fireball", description = "The area is 1 sqm smaller (5x5 instead of 7x7), but the damage is 15% higher.",
			descriptionPt = "A area fica 1 sqm menor (5x5 em vez de 7x7), mas o dano e 15% maior.",
			small = true, damage = 1.15},
		-- burnBonus: creatures that are burning take an extra hit of this % of the damage of the spell
		B = {name = "Kindling", description = "Creatures that are burning take 15% more damage.",
			descriptionPt = "Criaturas que estao queimando recebem 15% a mais de dano.",
			burnBonus = {percent = 15}}
	}},
	{name = "Energy Wave", key = "attack/energy wave", level = 38, glyphs = {
		-- names and numbers are provisional (designed by Claude, not by the owner)
		-- push: every creature hit is pushed 1 sqm away from you (the farthest first); see data/lib/404-push.lua
		A = {name = "Shockwave", description = "Every creature hit is pushed 1 sqm away from you.",
			descriptionPt = "Toda criatura atingida e empurrada 1 sqm para longe de voce.",
			push = {chance = 100}},
		-- siphon: mana back for each enemy hit (up to `targets`), a percent of the average damage of the wave
		B = {name = "Mana Siphon", description = "You recover mana for each enemy hit (up to 5): 5% of the average damage of the wave for each one.",
			descriptionPt = "Voce recupera mana por cada inimigo atingido (ate 5): 5% do dano medio da onda para cada um.",
			siphon = {percent = 5, targets = 5}}
	}},
	{name = "Rage of the Skies", key = "attack/rage of the skies", level = 55, glyphs = {
		-- names and numbers are provisional
		-- rain: replaces the blast by `drops` bolts that fall at random moments of `duration` ms on random tiles within `radius`
		-- sqm of you (each one hits a cross of 5 sqm); share = fraction of the damage of the spell that each bolt deals
		A = {name = "Skyfall", description = "Instead of the blast, 60 lightning bolts fall at random around you for 5 seconds.",
			descriptionPt = "No lugar da explosao, 60 raios caem aleatoriamente ao seu redor por 5 segundos.",
			rain = {radius = 6, drops = 60, duration = 5000, flight = 250, share = 0.4, combatType = COMBAT_ENERGYDAMAGE,
				animation = CONST_ANI_ENERGY, effect = CONST_ME_ENERGYHIT}},
		-- buff: after the blast, for `duration` ms: critical chance %, dodge %, energy damage % (elemental amplification) and
		-- haste (0.7 = the same as Strong Haste)
		B = {name = "Storm Rage", description = "After the blast you get, for 10 seconds: +15% critical chance, +15% dodge, +25% energy damage and a lot of speed.",
			descriptionPt = "Depois da explosao voce ganha, por 10 segundos: +15% de chance de critico, +15% de esquiva, +25% de dano de energia e muita velocidade.",
			buff = {duration = 10000, critical = 15, dodge = 15, amp = 25, haste = 0.7}}
	}},
	{name = "Hells Core", key = "attack/hells core", level = 60, glyphs = {
		-- names and numbers are provisional
		-- summon: one creature next to each enemy hit (up to `max`), for `duration` ms, that depends on the level of the caster
		-- (the highest tier whose level you reached)
		A = {name = "Infernal Legion", description = "Every enemy hit gets an infernal creature that fights for you for 6 seconds (up to 10). Its kind depends on your level.",
			descriptionPt = "Cada inimigo atingido ganha uma criatura infernal que luta por voce por 6 segundos (ate 10). O tipo depende do seu nivel.",
			summon = {duration = 6000, max = 10, effect = CONST_ME_FIREAREA, tiers = {
				{0, "Fire Devil"}, {80, "Fire Elemental"}, {120, "Massive Fire Elemental"}, {160, "Hellfire Fighter"},
				{220, "Hellhound"}, {300, "Demon"}}}},
		-- rain: replaces the blast by meteors (see Rage of the Skies)
		B = {name = "Meteor Storm", description = "Instead of the blast, 48 meteors fall at random around you for 4 seconds.",
			descriptionPt = "No lugar da explosao, 48 meteoros caem aleatoriamente ao seu redor por 4 segundos.",
			rain = {radius = 5, drops = 48, duration = 4000, flight = 300, share = 0.375, combatType = COMBAT_FIREDAMAGE,
				animation = CONST_ANI_FIRE, effect = CONST_ME_FIREAREA}}
	}},

	-- --- paladin (vocation = 3). Names and numbers are provisional (designed by Claude, not by the owner) ---
	{name = "Ethereal Spear", key = "attack/ethereal spear", level = 23, vocation = 3, glyphs = {
		-- pierce: the spear goes through the target and hits everyone on the line, up to `length` sqm from you (walls stop it)
		A = {name = "Piercing Lance", description = "The spear goes through the target and hits every creature on its path, up to 5 sqm from you.",
			descriptionPt = "A lanca atravessa o alvo e atinge todas as criaturas no caminho, ate 5 sqm de voce.",
			pierce = {length = 5}},
		-- execute: the hit deals `damage` times more when the target has `below`% of its health or less
		B = {name = "Executioner", description = "The spear deals 50% more damage to targets with 30% health or less.",
			descriptionPt = "A lanca causa 50% a mais de dano em alvos com 30% de vida ou menos.",
			execute = {below = 30, damage = 1.5}}
	}},
	{name = "Divine Missile", key = "attack/divine missile", level = 40, vocation = 3, glyphs = {
		-- damage = multiplier of EACH hit: 2 hits of 1.3 / 2 = 130% of the original in total
		A = {name = "Twin Missile", description = "Fires 2 missiles, 0.25 seconds apart, for a total of 130% of the original damage.",
			descriptionPt = "Dispara 2 misseis, com 0,25 segundo de intervalo, num total de 130% do dano original.",
			damage = 1.3 / 2, multi = {hits = 2, interval = 250}},
		-- resist: percent of holy resistance taken from the monster for `duration` ms (before the hit, so the hit already benefits)
		B = {name = "Sanctified Mark", description = "Lowers the holy resistance of the monster by 10% for 10 seconds.",
			descriptionPt = "Reduz em 10% a resistencia a sagrado do monstro por 10 segundos.",
			resist = {percent = 10, duration = 10000}}
	}},
	{name = "Divine Caldera", key = "attack/divine caldera", level = 50, vocation = 3, glyphs = {
		-- zone: chance (%) of each tile hit to turn into holy ground: `ticks` hits, one every `interval` ms, `percent`% of the
		-- damage of the spell in total
		A = {name = "Hallowed Ground", description = "The area stays holy for 5 seconds: it keeps hurting for 80% of the damage of the spell in total.",
			descriptionPt = "A area continua sagrada por 5 segundos: segue causando dano, 80% do dano da magia no total.",
			zone = {chance = 100, ticks = 5, interval = 1000, percent = 80}},
		-- push: every creature hit is pushed 1 sqm away from you (the farthest first); see data/lib/404-push.lua
		B = {name = "Repelling Light", description = "Every creature hit is pushed 1 sqm away from you.",
			descriptionPt = "Toda criatura atingida e empurrada 1 sqm para longe de voce.",
			push = {chance = 100}}
	}},
	{name = "Divine Grenade", key = "attack/divine grenade", level = 82, vocation = 3, glyphs = {
		-- twin: a second blast on the same spot `delay` ms after the first, with `percent`% of the damage
		A = {name = "Twin Grenade", description = "A second blast hits the same spot 1.5 seconds after the first, for 60% of the damage.",
			descriptionPt = "Uma segunda explosao atinge o mesmo local 1,5 segundo depois da primeira, com 60% do dano.",
			twin = {delay = 1500, percent = 60}},
		-- paralyze: slow in % (0.95 = almost stopped) for `duration` ms, on every creature hit
		B = {name = "Blinding Flash", description = "Every creature hit is paralyzed for 2 seconds.",
			descriptionPt = "Toda criatura atingida fica paralisada por 2 segundos.",
			paralyze = {percent = 0.95, duration = 2000}}
	}},
	{name = "Strong Ethereal Spear", key = "attack/strong ethereal spear", level = 90, vocation = 3, glyphs = {
		A = {name = "Impaling Lance", description = "The spear goes through the target and hits every creature on its path, up to 7 sqm from you, with 10% more damage.",
			descriptionPt = "A lanca atravessa o alvo e atinge todas as criaturas no caminho, ate 7 sqm de voce, com 10% a mais de dano.",
			pierce = {length = 7}, damage = 1.1},
		B = {name = "Hunter's Mark", description = "Lowers the physical resistance of the monster by 10% for 10 seconds.",
			descriptionPt = "Reduz em 10% a resistencia fisica do monstro por 10 segundos.",
			resist = {percent = 10, duration = 10000}}
	}},

	-- --- druid (vocation = 2). Names and numbers are provisional (designed by Claude, not by the owner) ---
	{name = "Ice Wave", key = "attack/ice wave", level = 18, vocation = 2, glyphs = {
		-- paralyze: slow in % (0.4 = 40% slower) for `duration` ms, on every creature hit
		A = {name = "Frostbite", description = "Every creature hit is slowed by 40% for 4 seconds.",
			descriptionPt = "Toda criatura atingida fica 40% mais lenta por 4 segundos.",
			paralyze = {percent = 0.4, duration = 4000}},
		-- haste: speed of the Haste spell (+30%) for `duration` ms, only if the wave hit at least one enemy
		B = {name = "Glacial Slide", description = "If the wave hits at least 1 enemy you gain haste (+30% speed) for 3 seconds.",
			descriptionPt = "Se a onda atingir pelo menos 1 inimigo voce ganha haste (+30% de velocidade) por 3 segundos.",
			haste = {duration = 3000}}
	}},
	{name = "Stone Shower", key = "attack/stone shower", level = 28, vocation = 2, glyphs = {
		-- stun: chance (%) of each creature hit to be slowed almost to a stop (percent 0.95) for `duration` ms
		A = {name = "Stunning Stones", description = "Each creature hit has a 25% chance to be paralyzed for 1.5 seconds.",
			descriptionPt = "Cada criatura atingida tem 25% de chance de ficar paralisada por 1,5 segundo.",
			stun = {chance = 25, percent = 0.95, duration = 1500}},
		-- armor: % less damage taken by the caster for `duration` ms (buff in !buffs)
		B = {name = "Gravel Armor", description = "For 8 seconds you take 15% less physical and earth damage.",
			descriptionPt = "Por 8 segundos voce recebe 15% menos dano fisico e de terra.",
			armor = {duration = 8000, physical = 15, earth = 15}}
	}},
	{name = "Avalanche", key = "attack/avalanche", level = 30, vocation = 2, glyphs = {
		-- roll: a second impact `distance` sqm farther in the direction of the cast, `delay` ms later, with `percent`% of the damage
		A = {name = "Rolling Avalanche", description = "0.8 seconds later a second impact hits 2 sqm further in the direction of the cast, with 70% of the damage.",
			descriptionPt = "0,8 segundo depois um segundo impacto atinge 2 sqm mais longe na direcao do lancamento, com 70% do dano.",
			roll = {distance = 2, delay = 800, percent = 70}},
		B = {name = "Shatterfrost", description = "Monsters hit lose 15% ice resistance for 8 seconds.",
			descriptionPt = "Monstros atingidos perdem 15% de resistencia a gelo por 8 segundos.",
			resist = {percent = 15, duration = 8000}}
	}},
	{name = "Terra Wave", key = "attack/terra wave", level = 38, vocation = 2, glyphs = {
		-- zone: chance (%) of each tile hit to turn into thorns: `ticks` hits, one every `interval` ms, `percent`% of the damage in total
		A = {name = "Thorn Field", description = "Each tile hit has a 30% chance to turn into thorns for 5 seconds: 120% of the damage of the spell in total.",
			descriptionPt = "Cada tile atingido tem 30% de chance de virar espinhos por 5 segundos: 120% do dano da magia no total.",
			zone = {chance = 30, ticks = 5, interval = 1000, percent = 120}},
		-- regrowth: heals you and the party within `range` sqm for `percent`% of the average damage per enemy hit (up to `targets`)
		B = {name = "Regrowth", description = "For each enemy hit (up to 5) you and your party within 3 sqm recover 4% of the average damage of the wave as health.",
			descriptionPt = "Por cada inimigo atingido (ate 5) voce e sua party num raio de 3 sqm recuperam 4% do dano medio da onda em vida.",
			regrowth = {percent = 4, targets = 5, range = 3}}
	}},
	{name = "Wrath of Nature", key = "attack/wrath of nature", level = 55, vocation = 2, glyphs = {
		-- summon: one creature next to each enemy hit (up to `max`), for `duration` ms, that depends on the level of the caster
		A = {name = "Living Forest", description = "Every enemy hit gets a creature of the forest that fights for you for 8 seconds (up to 10). Its kind depends on your level.",
			descriptionPt = "Cada inimigo atingido ganha uma criatura da floresta que luta por voce por 8 segundos (ate 10). O tipo depende do seu nivel.",
			summon = {duration = 8000, max = 10, effect = CONST_ME_PLANTATTACK, tiers = {
				{0, "Spit Nettle"}, {70, "Carniphila"}, {110, "Haunted Treeling"}, {150, "Earth Elemental"},
				{220, "Massive Earth Elemental"}, {300, "Defiler"}}}},
		-- buff: after the blast, for `duration` ms: earth damage % (elemental amplification) and `regen`% of the maximum health per second
		B = {name = "Primal Fury", description = "After the blast you get, for 10 seconds: +25% earth damage and 1% of your health back every second.",
			descriptionPt = "Depois da explosao voce ganha, por 10 segundos: +25% de dano de terra e 1% da sua vida de volta a cada segundo.",
			buff = {duration = 10000, amp = 25, regen = 1}}
	}},
	{name = "Eternal Winter", key = "attack/eternal winter", level = 60, vocation = 2, glyphs = {
		-- rain: replaces the blast by ice shards that fall around the caster (see Rage of the Skies)
		A = {name = "Hailstorm", description = "Instead of the blast, 60 shards of ice fall at random around you for 5 seconds.",
			descriptionPt = "No lugar da explosao, 60 estilhacos de gelo caem aleatoriamente ao seu redor por 5 segundos.",
			rain = {radius = 5, drops = 60, duration = 5000, flight = 300, share = 0.4, combatType = COMBAT_ICEDAMAGE,
				animation = CONST_ANI_ICE, effect = CONST_ME_ICEAREA}},
		-- ring: replaces the blast by a full disc of ice (no hole in the middle) of `radius` sqm that sweeps around the caster tile by
		-- tile in `sweep` ms (RingAttack, data/lib/069-ringattack.lua), `turns` times in a row; damage = multiplier of EACH turn
		-- applied by SpellBalance: 2 turns of 0.7 = 140% of the original in total
		B = {name = "Glacial Cyclone", description = "Instead of the blast, a disc of ice with 5 sqm of radius sweeps around you twice (1.3 seconds each), tile by tile, for a total of 140% of the original damage.",
			descriptionPt = "No lugar da explosao, um disco de gelo de 5 sqm de raio varre ao seu redor duas vezes (1,3 segundo cada), tile a tile, num total de 140% do dano original.",
			ring = {radius = 5, sweep = 1300, turns = 2}, damage = 1.4 / 2}
	}},
	{name = "Heal Friend", key = "healing/heal friend", level = 18, vocation = 2, glyphs = {
		-- hot: `percent`% of the average healing of the spell again, spread in `ticks` heals, one every `interval` ms
		A = {name = "Rejuvenation", description = "The target heals 40% more, spread over 6 seconds.",
			descriptionPt = "O alvo cura 40% a mais, espalhado ao longo de 6 segundos.",
			hot = {percent = 40, ticks = 6, interval = 1000}},
		-- cleanse: removes every harmful condition of the target; haste: speed of the Haste spell for `duration` ms
		B = {name = "Swift Remedy", description = "Removes every harmful condition (poison, fire, curse...) of the target and gives it haste for 4 seconds.",
			descriptionPt = "Remove toda condicao ruim do alvo (veneno, fogo, maldicao...) e da haste a ele por 4 segundos.",
			cleanse = true, haste = {duration = 4000}}
	}},
	{name = "Mass Healing", key = "healing/mass healing", level = 36, vocation = 2, glyphs = {
		-- ward: every player healed takes `percent`% less damage for `duration` ms (buff in !buffs)
		A = {name = "Verdant Ward", description = "Every player healed takes 10% less damage for 6 seconds.",
			descriptionPt = "Todo jogador curado recebe 10% menos dano por 6 segundos.",
			ward = {percent = 10, duration = 6000}},
		-- wide: the area is 1 sqm bigger (radius 4); healing = multiplier applied by SpellBalance
		B = {name = "Blooming Circle", description = "The area is 1 sqm bigger and the healing is 15% higher.",
			descriptionPt = "A area fica 1 sqm maior e a cura e 15% maior.",
			wide = true, healing = 1.15}
	}},
	{name = "Undead Legion", key = "summon/undead legion", level = 30, vocation = 2, glyphs = {
		-- tiers: the kind of the raised creature depends on the level of the caster (the highest tier whose level you reached)
		A = {name = "Dread Legion", description = "The raised creatures are stronger as you level up: skeletons, then warriors, bone beasts, liches, blightwalkers and undead dragons.",
			descriptionPt = "As criaturas levantadas ficam mais fortes conforme seu nivel: esqueletos, guerreiros, bonebeasts, liches, blightwalkers e dragoes mortos-vivos.",
			tiers = {{0, "Skeleton"}, {60, "Skeleton Warrior"}, {100, "BoneBeast"}, {160, "Lich"}, {240, "Blightwalker"}, {300, "Undead Dragon"}}},
		-- harvest: each creature raised (up to `max`) gives back `percent`% of the maximum health and mana of the caster
		B = {name = "Soul Harvest", description = "Each skeleton raised (up to 5) gives you back 3% of your maximum health and mana.",
			descriptionPt = "Cada esqueleto levantado (ate 5) devolve 3% da sua vida e mana maximas.",
			harvest = {percent = 3, max = 5}}
	}},
	{name = "Wild Growth", key = "support/wild growth rune", level = 27, vocation = 2, glyphs = {
		-- thorns: the wild growth hurts the creatures next to it (3x3): `ticks` pulses, one every `interval` ms
		A = {name = "Thornwall", description = "The wild growth hurts the creatures next to it with earth damage, once per second for 10 seconds.",
			descriptionPt = "A vegetacao fere as criaturas ao lado dela com dano de terra, uma vez por segundo durante 10 segundos.",
			thorns = {ticks = 10, interval = 1000}},
		-- lasting: the wild growth is renewed once, so it lasts about twice as long
		B = {name = "Lasting Growth", description = "The wild growth lasts twice as long.",
			descriptionPt = "A vegetacao dura o dobro do tempo.",
			lasting = true}
	}},

	-- --- knight (vocation = 4). Names and numbers are provisional (designed by Claude, not by the owner) ---
	{name = "Whirlwind Throw", key = "attack/whirlwind throw", level = 15, vocation = 4, glyphs = {
		-- chain: the weapon ricochets to up to `bounces` creatures within `range` sqm of the last one hit (damage = share of the spell)
		A = {name = "Ricochet Throw", description = "The weapon ricochets to up to 2 more enemies within 3 sqm of the last one hit, each ricochet dealing 70% of the damage.",
			descriptionPt = "A arma ricocheteia para ate 2 inimigos a mais, a ate 3 sqm do ultimo atingido, e cada ricochete causa 70% do dano.",
			chain = {bounces = 2, damage = 0.7, range = 3, delay = 150, animation = CONST_ANI_WEAPONTYPE}},
		-- paralyze: slow in % for `duration` ms; resist: points of physical resistance taken from the monster (before the hit)
		B = {name = "Hamstring", description = "The target is slowed by 40% for 4 seconds and loses 10% physical resistance for 6 seconds.",
			descriptionPt = "O alvo fica 40% mais lento por 4 segundos e perde 10% de resistencia fisica por 6 segundos.",
			paralyze = {percent = 0.4, duration = 4000}, resist = {percent = 10, duration = 6000}}
	}},
	{name = "Brutal Strike", key = "attack/brutal strike", level = 16, vocation = 4, glyphs = {
		-- execute: the hit deals `damage` times more when the target has `below`% of its health or less
		A = {name = "Crushing Blow", description = "The strike deals 50% more damage to targets with 30% health or less.",
			descriptionPt = "O golpe causa 50% a mais de dano em alvos com 30% de vida ou menos.",
			execute = {below = 30, damage = 1.5}},
		-- resist: physical resistance taken from the monster; bleed: percent of the damage of the hit, paid in `ticks` hits, one every `interval` ms
		B = {name = "Sundering Strike", description = "The target loses 15% physical resistance for 8 seconds and bleeds for 50% of the damage of the strike, over 10 seconds.",
			descriptionPt = "O alvo perde 15% de resistencia fisica por 8 segundos e sangra por 50% do dano do golpe, ao longo de 10 segundos.",
			resist = {percent = 15, duration = 8000}, bleed = {percent = 50, ticks = 5, interval = 2000}}
	}},
	{name = "Groundshaker", key = "attack/groundshaker", level = 33, vocation = 4, glyphs = {
		-- stun: chance (%) of each creature hit to be slowed almost to a stop (percent 0.95) for `duration` ms
		A = {name = "Tremor", description = "Each creature hit has a 25% chance to be paralyzed for 1.5 seconds.",
			descriptionPt = "Cada criatura atingida tem 25% de chance de ficar paralisada por 1,5 segundo.",
			stun = {chance = 25, percent = 0.95, duration = 1500}},
		-- wide: the area is 1 sqm bigger (radius 4); push: every creature hit is pushed 1 sqm away from you
		B = {name = "Quake Wave", description = "The area is 1 sqm bigger and every creature hit is pushed 1 sqm away from you.",
			descriptionPt = "A area fica 1 sqm maior e toda criatura atingida e empurrada 1 sqm para longe de voce.",
			wide = true, push = {chance = 100}}
	}},
	{name = "Berserk", key = "attack/berserk", level = 35, vocation = 4, glyphs = {
		-- heal: percent of your maximum health back for each creature hit (up to `targets`)
		A = {name = "Bloodlust", description = "You recover 3% of your maximum health for each enemy hit (up to 5).",
			descriptionPt = "Voce recupera 3% da sua vida maxima por inimigo atingido (ate 5).",
			heal = {percent = 3, targets = 5}},
		-- damage = multiplier of EACH hit: 2 hits of 1.3 / 2 = 130% of the original in total
		B = {name = "Rampage", description = "Strikes twice, 0.3 seconds apart, for a total of 130% of the original damage.",
			descriptionPt = "Golpeia 2 vezes, com 0,3 segundo de intervalo, num total de 130% do dano original.",
			damage = 1.3 / 2, multi = {hits = 2, interval = 300}}
	}},
	{name = "Fierce Berserk", key = "attack/fierce berserk", level = 70, vocation = 4, glyphs = {
		-- buff: after the blow, for `duration` ms: physical damage % (elemental amplification) and critical chance %
		A = {name = "Savage Fury", description = "After the blow you get, for 8 seconds: +15% physical damage and +15% critical chance.",
			descriptionPt = "Depois do golpe voce ganha, por 8 segundos: +15% de dano fisico e +15% de chance de critico.",
			buff = {duration = 8000, amp = 15, critical = 15}},
		-- guard: % less damage taken for `duration` ms; resist: physical resistance taken from every creature hit
		B = {name = "Warlord's Roar", description = "After the blow you take 15% less damage for 6 seconds and every creature hit loses 10% physical resistance for 6 seconds.",
			descriptionPt = "Depois do golpe voce recebe 15% menos dano por 6 segundos e toda criatura atingida perde 10% de resistencia fisica por 6 segundos.",
			guard = {duration = 6000, percent = 15}, resist = {percent = 10, duration = 6000}}
	}},
	{name = "Bruise Bane", key = "healing/bruise bane", level = 8, vocation = 4, glyphs = {
		-- hot: `percent`% of the average healing of the spell again, spread in `ticks` heals, one every `interval` ms
		A = {name = "Second Wind", description = "You heal 40% more, spread over 4 seconds.",
			descriptionPt = "Voce cura 40% a mais, espalhado ao longo de 4 segundos.",
			hot = {percent = 40, ticks = 4, interval = 1000}},
		-- armor: % less physical damage taken for `duration` ms (buff in !buffs)
		B = {name = "Hardened Skin", description = "For 5 seconds you take 10% less physical damage.",
			descriptionPt = "Por 5 segundos voce recebe 10% menos dano fisico.",
			armor = {duration = 5000, physical = 10}}
	}},
	{name = "Wound Cleansing", key = "healing/wound cleasing", level = 30, vocation = 4, glyphs = {
		-- cleanse: removes every harmful condition; haste: speed of the Haste spell for `duration` ms
		A = {name = "Purifying Blood", description = "Removes every harmful condition (poison, fire, curse...) and gives you haste for 3 seconds.",
			descriptionPt = "Remove toda condicao ruim (veneno, fogo, maldicao...) e da haste a voce por 3 segundos.",
			cleanse = true, haste = {duration = 3000}},
		-- immune: no paralysis for `duration` ms
		B = {name = "Iron Will", description = "You cannot be paralyzed for 6 seconds.",
			descriptionPt = "Voce nao pode ser paralisado por 6 segundos.",
			immune = {duration = 6000}}
	}},
	{name = "Fair Wound Cleansing", key = "healing/fair wound cleansing", level = 40, vocation = 4, glyphs = {
		A = {name = "Soothing Rest", description = "+15% healing.",
			descriptionPt = "+15% de cura.", healing = 1.15},
		B = {name = "Battle Recovery", description = "Removes every harmful condition (poison, fire, curse...) besides healing.",
			descriptionPt = "Alem de curar, remove toda condicao ruim (veneno, fogo, maldicao...).",
			cleanse = true}
	}},
	{name = "Intense Wound Cleansing", key = "healing/intense wound cleansing", level = 60, vocation = 4, glyphs = {
		-- lastStand: the lower your health, the bigger the heal: up to `bonus`% more when you are almost dead
		A = {name = "Last Stand", description = "The lower your health, the stronger the heal: up to 50% more when you are almost dead.",
			descriptionPt = "Quanto menor a sua vida, mais forte a cura: ate 50% a mais quando voce esta quase morto.",
			lastStand = {bonus = 50}},
		-- shield: % less damage taken from every source for `duration` ms (buff in !buffs)
		B = {name = "Unyielding", description = "After the heal you take 20% less damage for 8 seconds.",
			descriptionPt = "Depois da cura voce recebe 20% menos dano por 8 segundos.",
			shield = {duration = 8000, percent = 20}}
	}},
	{name = "Charge", key = "support/charge", level = 25, vocation = 4, glyphs = {
		-- push: every enemy within `range` sqm of you is pushed 1 sqm away
		A = {name = "Shoulder Charge", description = "Every enemy next to you is pushed 1 sqm away when you charge.",
			descriptionPt = "Todo inimigo ao seu lado e empurrado 1 sqm quando voce avanca.",
			push = {chance = 100, range = 1}},
		-- longer: the speed lasts `duration` ms instead of 5000
		B = {name = "Long Rush", description = "The speed of the charge lasts 8 seconds instead of 5.",
			descriptionPt = "A velocidade da investida dura 8 segundos em vez de 5.",
			longer = {duration = 8000}}
	}},
	{name = "Protector", key = "support/protector", level = 55, vocation = 4, glyphs = {
		-- ward: % less damage taken from every source for `duration` ms (buff in !buffs)
		A = {name = "Iron Wall", description = "While the protector lasts you take 20% less damage from every source.",
			descriptionPt = "Enquanto o protetor durar voce recebe 20% menos dano de qualquer fonte.",
			ward = {percent = 20, duration = 10000}},
		-- regen: percent of the maximum health back every `interval` ms, `ticks` times
		B = {name = "Healing Aegis", description = "While the protector lasts you recover 1% of your maximum health every second.",
			descriptionPt = "Enquanto o protetor durar voce recupera 1% da sua vida maxima por segundo.",
			regen = {percent = 1, ticks = 10, interval = 1000}}
	}},
	{name = "Blood Rage", key = "support/blood rage", level = 60, vocation = 4, glyphs = {
		-- melee: the melee skill bonus (135 = +35%); regen: percent of the maximum health back every `interval` ms
		A = {name = "Berserker's Heart", description = "The melee bonus is +50% instead of +35% and you recover 1% of your maximum health every second.",
			descriptionPt = "O bonus de combate corpo a corpo e +50% em vez de +35% e voce recupera 1% da sua vida maxima por segundo.",
			melee = 150, regen = {percent = 1, ticks = 10, interval = 1000}},
		-- leech: life leech % while the rage lasts
		B = {name = "Frenzy", description = "While the rage lasts you also recover 5% of the damage you deal as health.",
			descriptionPt = "Enquanto a furia durar voce tambem recupera 5% do dano que causa em vida.",
			leech = 5}
	}},
	-- ===== Cleric (vocation 9; the Hierophant follows). Names are provisional, designed by Claude =====
	{name = "Holy Ray", key = "attack/holy ray", level = 8, vocation = 9, glyphs = {
		-- mend: the caster or party member (within `radius` sqm) with the lowest health is healed `percent`% of the average damage of the spell
		A = {name = "Mending Ray", description = "The ally (you or a party member within 7 sqm) with the lowest health is healed for 25% of the average damage of the spell.",
			descriptionPt = "O aliado (voce ou alguem da party a ate 7 sqm) com menos vida e curado em 25% do dano medio da magia.",
			mend = {percent = 25, radius = 7}},
		-- faith: stacks of Faith given by each cast (normally 1)
		B = {name = "Zealous Ray", description = "Each cast gives 2 stacks of Faith instead of 1.",
			descriptionPt = "Cada uso da magia da 2 stacks de Faith em vez de 1.",
			faith = 2}
	}},
	{name = "Divine Lance", key = "attack/divine lance", level = 23, vocation = 9, glyphs = {
		-- long: the beam reaches 7 sqm instead of 5
		A = {name = "Long Lance", description = "The beam reaches 7 sqm (instead of 5) and damage and healing are 10% higher.",
			descriptionPt = "O feixe alcanca 7 sqm (antes 5) e o dano e a cura sobem 10%.",
			damage = 1.1, healing = 1.1, long = true},
		-- haste: every player the beam heals gets the speed of Haste for `duration` ms
		B = {name = "Guiding Light", description = "Healing +25%, and every player healed by the beam gets haste for 3 seconds.",
			descriptionPt = "Cura +25% e todo jogador curado pelo feixe ganha haste por 3 segundos.",
			healing = 1.25, haste = {duration = 3000}}
	}},
	{name = "Holy Nova", key = "attack/holy nova", level = 18, vocation = 9, glyphs = {
		-- wide: radius 3 instead of 2 (damage and healing area)
		A = {name = "Wide Nova", description = "The nova has radius 3 (instead of 2) and heals 15% more.",
			descriptionPt = "A nova tem raio 3 (antes 2) e cura 15% a mais.",
			healing = 1.15, wide = true},
		-- echo: a second pulse `delay` ms later with `share` of the damage and of the healing
		B = {name = "Echoing Nova", description = "A second pulse 1 second later with 50% of the damage and of the healing (150% in total).",
			descriptionPt = "Um segundo pulso 1 segundo depois, com 50% do dano e da cura (150% no total).",
			echo = {delay = 1000, share = 0.5}}
	}},
	{name = "Rain of Light", key = "attack/rain of light", level = 30, vocation = 9, glyphs = {
		-- longer: `ticks` pulses, each one with `share` of the normal pulse (6 x 0.65 = 130% of the normal total)
		A = {name = "Downpour", description = "The rain lasts 6 pulses instead of 3 and deals 30% more damage and healing in total.",
			descriptionPt = "A chuva dura 6 pulsos em vez de 3 e causa 30% a mais de dano e cura no total.",
			longer = {ticks = 6, share = 0.65}},
		-- mana: players inside the rain recover `percent`% of their maximum mana on every pulse
		B = {name = "Rain of Mana", description = "You and your party inside the rain recover 1% of your maximum mana on every pulse.",
			descriptionPt = "Voce e sua party dentro da chuva recuperam 1% da mana maxima a cada pulso.",
			mana = {percent = 1}}
	}},
	{name = "Celestial Hammer", key = "attack/celestial hammer", level = 35, vocation = 9, glyphs = {
		-- cleave: the 4 sqm next to the target take `share` of the damage
		A = {name = "Cleaving Hammer", description = "The hammer also hits the 4 sqm around the target for 50% of the damage.",
			descriptionPt = "O martelo tambem atinge os 4 sqm ao redor do alvo com 50% do dano.",
			cleave = {share = 0.5}},
		-- stun: the paralysis lasts `duration` ms instead of 2000
		B = {name = "Heavy Hand", description = "+20% damage and the stun lasts 3 seconds instead of 2.",
			descriptionPt = "+20% de dano e o stun dura 3 segundos em vez de 2.",
			damage = 1.2, stun = {duration = 3000}}
	}},
	{name = "Judgment", key = "attack/judgment", level = 42, vocation = 9, glyphs = {
		-- delay: ms until the sentence falls (1500 normally)
		A = {name = "Swift Verdict", description = "The sentence falls after 0.75 second instead of 1.5.",
			descriptionPt = "A sentenca cai depois de 0,75 segundo em vez de 1,5.",
			delay = 750},
		-- mass: every other enemy within `radius` sqm of the target takes `share` of the damage
		B = {name = "Mass Verdict", description = "The sentence also falls on every other enemy within 2 sqm of the target, for 60% of the damage.",
			descriptionPt = "A sentenca tambem cai em todo outro inimigo a ate 2 sqm do alvo, com 60% do dano.",
			mass = {radius = 2, share = 0.6}}
	}},
	{name = "Pillar of Light", key = "attack/pillar of light", level = 38, vocation = 9, glyphs = {
		-- pulses: number of pulses of the circle (4 normally)
		A = {name = "Enduring Pillar", description = "The circle of light lasts 7 pulses instead of 4.",
			descriptionPt = "O circulo de luz dura 7 pulsos em vez de 4.",
			pulses = 7},
		-- mercy: the healing of the circle is multiplied by `heal` and players inside take `ward`% less damage from every element
		B = {name = "Pillar of Mercy", description = "The healing of the circle is doubled and players inside take 10% less damage.",
			descriptionPt = "A cura do circulo dobra e os jogadores dentro recebem 10% menos dano.",
			mercy = {heal = 2, ward = 10}}
	}},
	{name = "Sacred Wave", key = "attack/sacred wave", level = 58, vocation = 9, glyphs = {
		-- resist: holy resistance taken from the monsters for `duration` ms (instead of the normal -10% for 8s)
		A = {name = "Shattering Wave", description = "Monsters hit lose 20% holy resistance for 12 seconds instead of 10% for 8.",
			descriptionPt = "Monstros atingidos perdem 20% de resistencia sagrada por 12 segundos, em vez de 10% por 8.",
			resist = {percent = 20, duration = 12000}},
		-- paralyze: every enemy hit is slowed by `percent` (0.4 = 40%) for `duration` ms
		B = {name = "Slowing Light", description = "Every enemy hit is 40% slower for 4 seconds.",
			descriptionPt = "Todo inimigo atingido fica 40% mais lento por 4 segundos.",
			paralyze = {percent = 0.4, duration = 4000}}
	}},
	{name = "Divine Tempest", key = "attack/divine tempest", level = 64, vocation = 9, glyphs = {
		-- slow: the caster is only slowed by `percent` instead of paralyzed (0.9)
		A = {name = "Steady Footing", description = "You are only 50% slower during the tempest instead of paralyzed.",
			descriptionPt = "Voce fica so 50% mais lento durante a tempestade, em vez de paralisado.",
			slow = 0.5},
		-- grace: every `interval` ms (`ticks` times) you and your party within `radius` sqm recover `percent`% of the total average damage of the spell
		B = {name = "Tempest of Grace", description = "Every second of the tempest you and your party within 5 sqm recover 4% of the total average damage of the spell in health.",
			descriptionPt = "A cada segundo da tempestade voce e sua party a ate 5 sqm recuperam 4% do dano medio total da magia em vida.",
			grace = {percent = 4, ticks = 5, interval = 1000, radius = 5}}
	}},
	{name = "Soothing Touch", key = "healing/soothing touch", level = 10, vocation = 9, glyphs = {
		-- twin: when you heal someone else, you recover `percent`% of the average healing of the spell
		A = {name = "Twin Souls", description = "When you heal another player, you recover 50% of the average healing of the spell too.",
			descriptionPt = "Quando voce cura outro jogador, voce tambem recupera 50% da cura media da magia.",
			twin = {percent = 50}},
		-- cleanse + ward: removes every harmful condition of the target and gives it `percent`% less damage for `duration` ms
		B = {name = "Absolving Touch", description = "Removes every harmful condition of the target and gives it 15% less damage for 4 seconds.",
			descriptionPt = "Remove toda condicao ruim do alvo e da a ele 15% menos dano por 4 segundos.",
			cleanse = true, ward = {percent = 15, duration = 4000}}
	}},
	{name = "Group Blessing", key = "healing/group blessing", level = 26, vocation = 9, glyphs = {
		-- radius: instead of 2
		A = {name = "Wide Blessing", description = "Radius 4 (instead of 2) and +15% healing.",
			descriptionPt = "Raio 4 (antes 2) e +15% de cura.",
			healing = 1.15, radius = 4},
		-- regen: every blessed player recovers `percent`% of the maximum health every `interval` ms, `ticks` times
		B = {name = "Blessing of Renewal", description = "Everyone blessed recovers 1% of their maximum health every second for 8 seconds.",
			descriptionPt = "Todos os abencoados recuperam 1% da vida maxima por segundo durante 8 segundos.",
			regen = {percent = 1, ticks = 8, interval = 1000}}
	}},
	{name = "Purify", key = "healing/purify", level = 15, vocation = 9, glyphs = {
		-- radius 3 instead of 2, removes every harmful condition (also dazzle, freezing...) and +30% damage
		A = {name = "Wide Purification", description = "Radius 3 (instead of 2), cleans every harmful condition and deals 30% more damage.",
			descriptionPt = "Raio 3 (antes 2), limpa toda condicao ruim e causa 30% a mais de dano.",
			damage = 1.3, radius = 3, cleanse = true},
		-- immune: cleaned players cannot get poison, fire, energy, curse or paralysis for `duration` ms
		B = {name = "Warding Purification", description = "The players cleaned cannot be poisoned, burned, shocked, cursed or paralyzed for 6 seconds.",
			descriptionPt = "Os jogadores limpos nao podem ser envenenados, queimados, chocados, amaldicoados ou paralisados por 6 segundos.",
			immune = {duration = 6000}}
	}},
	{name = "Final Prayer", key = "healing/final prayer", level = 48, vocation = 9, glyphs = {
		-- ticks: pulses of the prayer (3 normally)
		A = {name = "Endless Prayer", description = "The prayer lasts 5 pulses (10 seconds) instead of 3.",
			descriptionPt = "A prece dura 5 pulsos (10 segundos) em vez de 3.",
			ticks = 5},
		-- salvation: on every pulse, players below `threshold`% of health receive `bonus`% of the healing again
		B = {name = "Prayer of Salvation", description = "On every pulse, players below 35% health are healed 100% more.",
			descriptionPt = "A cada pulso, jogadores abaixo de 35% de vida sao curados 100% a mais.",
			salvation = {threshold = 35, bonus = 100}}
	}},
	{name = "Shield of Faith", key = "support/shield of faith", level = 13, vocation = 9, glyphs = {
		-- reinforced: duration, armor and defense
		A = {name = "Reinforced Faith", description = "The shield lasts 10 seconds (instead of 6) and gives +12 armor and +9 defense.",
			descriptionPt = "O escudo dura 10 segundos (antes 6) e da +12 de armadura e +9 de defesa.",
			reinforced = {duration = 10000, armor = 12, defense = 9}},
		-- burst: when it ends, other allies within `radius` sqm are healed `share` of the heal and enemies take that much holy damage
		B = {name = "Burst of Faith", description = "When the shield ends it bursts: other allies within 2 sqm are healed and enemies take holy damage, 50% of the healing.",
			descriptionPt = "Quando o escudo acaba ele explode: outros aliados a ate 2 sqm sao curados e inimigos recebem dano sagrado, 50% da cura.",
			burst = {radius = 2, share = 0.5}}
	}},
	{name = "Holy Fury", key = "support/holy fury", level = 20, vocation = 9, glyphs = {
		-- critical: extra critical chance (buff in !buffs, subId 8832)
		A = {name = "Righteous Fury", description = "Also gives +10% critical chance for the 15 seconds.",
			descriptionPt = "Tambem da +10% de chance de critico pelos 15 segundos.",
			critical = 10},
		-- share: party members within `radius` sqm get `amp`% holy damage (buff in !buffs, subId 8833)
		B = {name = "Shared Fury", description = "The party within 3 sqm gets half of the fury: +10% holy damage for 15 seconds.",
			descriptionPt = "A party a ate 3 sqm recebe metade da furia: +10% de dano sagrado por 15 segundos.",
			share = {radius = 3, amp = 10}}
	}},
	{name = "Divine Grace", key = "support/divine grace", level = 28, vocation = 9, glyphs = {
		-- buff: key of a variant in Cleric.buffs (data/lib/372-cleric.lua)
		A = {name = "Radiant Grace", description = "+20% magic level instead of +10%.",
			descriptionPt = "+20% de magic level em vez de +10%.",
			buff = "divine_grace_radiant"},
		-- mana: percent of the maximum mana given at once
		B = {name = "Graceful Flow", description = "The grace lasts 25 seconds and restores 5% of the maximum mana at once.",
			descriptionPt = "A graca dura 25 segundos e restaura 5% da mana maxima na hora.",
			buff = "divine_grace_flow", mana = 5}
	}},
	{name = "Wall of Light", key = "support/wall of light", level = 32, vocation = 9, glyphs = {
		A = {name = "Reinforced Wall", description = "Armor and defense are doubled (+10 armor and +8 defense).",
			descriptionPt = "Armadura e defesa dobram (+10 de armadura e +8 de defesa).",
			buff = "wall_of_light_reinforced"},
		-- ward: % less damage from every element for `duration` ms (buff in !buffs, subId 8834)
		B = {name = "Wall of Reflection", description = "Also gives 15% less damage from every element for 10 seconds.",
			descriptionPt = "Tambem da 15% menos dano de todo elemento por 10 segundos.",
			ward = {percent = 15, duration = 10000}}
	}},
	{name = "Divine Vitality", key = "support/divine vitality", level = 54, vocation = 9, glyphs = {
		A = {name = "Greater Vitality", description = "+15% maximum health and mana instead of +10%.",
			descriptionPt = "+15% de vida e mana maximas em vez de +10%.",
			buff = "divine_vitality_greater"},
		-- heal: percent of the new maximum health restored at once
		B = {name = "Instant Reprieve", description = "Besides the buff, everyone affected recovers 15% of their maximum health at once.",
			descriptionPt = "Alem do bonus, todos os afetados recuperam 15% da vida maxima na hora.",
			heal = 15}
	}},
	{name = "Radiant Strikes", key = "support/radiant strikes", level = 51, vocation = 9, glyphs = {
		A = {name = "Piercing Radiance", description = "Basic attacks deal 25% of the damage as holy damage instead of 15%.",
			descriptionPt = "Os ataques basicos causam 25% do dano como dano sagrado em vez de 15%.",
			buff = "radiant_strikes_piercing"},
		-- radius: sqm around you whose party gets the buff (7 normally)
		B = {name = "Lasting Radiance", description = "The buff lasts 2 minutes instead of 1 and reaches the party within 10 sqm instead of 7.",
			descriptionPt = "O bonus dura 2 minutos em vez de 1 e alcanca a party a ate 10 sqm em vez de 7.",
			buff = "radiant_strikes_lasting", radius = 10}
	}},
	-- ===== Necromancer (vocation 11; the Lich follows). Names are provisional, designed by Claude =====
	-- summons (glyph fields read by Necro.summon, Necro.scale / Necro.applyGlyph and the attacks of the summons: data/lib/373-necromancer.lua)
	{name = "Summon Skeleton", key = "necromancer/summon skeleton", level = 8, vocation = 11, glyphs = {
		-- vitality: x times the health of the summon; summonDamage: x times the damage of every attack of the summon
		A = {name = "Bone Fencer", description = "The skeleton is raised with 30% more health and deals 20% more damage.",
			descriptionPt = "O esqueleto nasce com 30% mais vida e causa 20% mais dano.",
			vitality = 1.3, summonDamage = 1.2},
		-- soulSave: chance (%) of not spending the soul
		B = {name = "Frugal Soul", description = "25% chance of not spending the soul when you raise it.",
			descriptionPt = "25% de chance de nao gastar o soul ao invocar.",
			soulSave = 25}
	}},
	{name = "Summon Ghoul", key = "necromancer/summon ghoul", level = 18, vocation = 11, glyphs = {
		-- regen: % of the health back every second
		A = {name = "Rotten Flesh", description = "The ghoul has 30% more health and recovers 1% of it every second.",
			descriptionPt = "O ghoul tem 30% mais vida e recupera 1% dela por segundo.",
			vitality = 1.3, regen = 1},
		-- taunt: radius of the Taunt of the ghoul; the monsters challenged are slowed by `slow` (0.25 = 25%) for `duration` ms
		B = {name = "Stench of the Grave", description = "The taunt of the ghoul reaches 2 sqm and the monsters challenged are 25% slower for 4 seconds.",
			descriptionPt = "O taunt do ghoul alcanca 2 sqm e os monstros desafiados ficam 25% mais lentos por 4 segundos.",
			taunt = {radius = 2, slow = 0.25, duration = 4000}}
	}},
	{name = "Summon Banshee", key = "necromancer/summon banshee", level = 26, vocation = 11, glyphs = {
		-- pierce: the wail goes through the target and hits everything on the line, up to `length` sqm from the banshee
		A = {name = "Piercing Wail", description = "The wail of the banshee goes through the target and hits every enemy on its line, up to 5 sqm from her.",
			descriptionPt = "O grito da banshee atravessa o alvo e atinge todo inimigo na linha, ate 5 sqm dela.",
			pierce = {length = 5}},
		-- slow: the target is slowed by `percent` (0.3 = 30%) for `duration` ms
		B = {name = "Keening", description = "The wail slows the target by 30% for 3 seconds.",
			descriptionPt = "O grito deixa o alvo 30% mais lento por 3 segundos.",
			slow = {percent = 0.3, duration = 3000}}
	}},
	{name = "Summon Phantasm", key = "necromancer/summon phantasm", level = 35, vocation = 11, glyphs = {
		-- twin: `hits` strikes `interval` ms apart, each with `share` of the damage (2 x 0.65 = 130%)
		A = {name = "Twin Haunt", description = "The haunt strikes twice, 0.5 seconds apart, for a total of 130% of the damage.",
			descriptionPt = "A assombracao golpeia duas vezes, com 0,5 segundo de intervalo, num total de 130% do dano.",
			twin = {hits = 2, interval = 500, share = 0.65}},
		-- resist: death and poison resistance taken from the monsters hit for `duration` ms
		B = {name = "Withering Haunt", description = "Monsters hit lose 10% death and poison resistance for 6 seconds.",
			descriptionPt = "Monstros atingidos perdem 10% de resistencia a morte e a veneno por 6 segundos.",
			resist = {percent = 10, duration = 6000}}
	}},
	{name = "Summon Dragon Skeleton", key = "necromancer/summon dragon skeleton", level = 54, vocation = 11, glyphs = {
		-- drain: % of the maximum health the dragon loses per second (1.5 normally)
		A = {name = "Ancient Bones", description = "The dragon skeleton loses 0.75% of its health per second instead of 1.5%, so it lasts twice as long.",
			descriptionPt = "O dragon skeleton perde 0,75% da vida por segundo em vez de 1,5%, entao dura o dobro.",
			drain = 0.75},
		-- burst: Grave Burst deals `damage` times more and an extra one comes every `every` ms between the normal ones (every 10s)
		B = {name = "Dragon's Fury", description = "Grave Burst deals 20% more damage and happens twice as often (every 5 seconds).",
			descriptionPt = "O Grave Burst causa 20% mais dano e acontece o dobro de vezes (a cada 5 segundos).",
			burst = {damage = 1.2, every = 5000}}
	}},

	-- attacks
	{name = "Death Touch", key = "necromancer/death touch", level = 8, vocation = 11, glyphs = {
		-- mana: percent of the average damage of the spell given back as mana when it hits
		A = {name = "Soul Tap", description = "You recover mana equal to 10% of the average damage of the spell.",
			descriptionPt = "Voce recupera mana igual a 10% do dano medio da magia.",
			mana = {percent = 10}},
		B = {name = "Marked for Death", description = "Lowers the death resistance of the monster by 10% for 8 seconds.",
			descriptionPt = "Reduz em 10% a resistencia a morte do monstro por 8 segundos.",
			resist = {percent = 10, duration = 8000}}
	}},
	{name = "Venom Touch", key = "necromancer/venom touch", level = 12, vocation = 11, glyphs = {
		-- poison: ticks (1 per second) and mult (damage per tick, 1 = the normal poison)
		A = {name = "Festering Wound", description = "The poison lasts 15 seconds instead of 10 (150% of the poison damage).",
			descriptionPt = "O veneno dura 15 segundos em vez de 10 (150% do dano do veneno).",
			poison = {ticks = 15, mult = 1}},
		B = {name = "Crippling Venom", description = "The poisoned target is 30% slower for 4 seconds.",
			descriptionPt = "O alvo envenenado fica 30% mais lento por 4 segundos.",
			slow = {percent = 0.3, duration = 4000}}
	}},
	{name = "Dark Orb", key = "necromancer/dark orb", level = 20, vocation = 11, glyphs = {
		A = {name = "Grim Burst", description = "+20% damage.",
			descriptionPt = "+20% de dano.", damage = 1.2},
		-- feed: the summons around you recover `percent`% of their health for each enemy hit (up to `targets`)
		B = {name = "Feeding Orb", description = "Your summons recover 3% of their health for each enemy hit (up to 5).",
			descriptionPt = "Seus summons recuperam 3% da vida por inimigo atingido (ate 5).",
			feed = {percent = 3, targets = 5}}
	}},
	{name = "Venom Orb", key = "necromancer/venom orb", level = 20, vocation = 11, glyphs = {
		-- cloud: the spot stays poisoned: `ticks` pulses, one every `interval` ms, `percent`% of the damage of the spell in total
		A = {name = "Toxic Cloud", description = "The area stays poisoned for 5 seconds: 120% of the damage of the spell in total.",
			descriptionPt = "A area continua envenenada por 5 segundos: 120% do dano da magia no total.",
			cloud = {ticks = 5, interval = 1000, percent = 120}},
		-- resist: poison resistance taken from the monsters hit
		B = {name = "Plague Spores", description = "Monsters hit lose 15% poison resistance for 8 seconds.",
			descriptionPt = "Monstros atingidos perdem 15% de resistencia a veneno por 8 segundos.",
			resist = {percent = 15, duration = 8000}}
	}},
	{name = "Death Wave", key = "necromancer/death wave", level = 28, vocation = 11, glyphs = {
		A = {name = "Wide Wave", description = "A bigger wave: 5 sqm wide and 1 sqm longer.",
			descriptionPt = "Uma onda maior: 5 sqm de largura e 1 sqm a mais de alcance.",
			wide = true},
		-- reap: if the wave hits at least `targets` enemies there is a `chance`% chance of gaining `soul` soul
		B = {name = "Soul Reaper", description = "If the wave hits 3 or more enemies, 25% chance of gaining 1 soul.",
			descriptionPt = "Se a onda atingir 3 ou mais inimigos, 25% de chance de ganhar 1 soul.",
			reap = {targets = 3, chance = 25, soul = 1}}
	}},
	{name = "Venom Wave", key = "necromancer/venom wave", level = 28, vocation = 11, glyphs = {
		A = {name = "Virulent Wave", description = "The poison deals twice as much damage.",
			descriptionPt = "O veneno causa o dobro do dano.",
			poison = {ticks = 10, mult = 2}},
		B = {name = "Retching Gust", description = "Every creature hit is pushed 1 sqm away from you.",
			descriptionPt = "Toda criatura atingida e empurrada 1 sqm para longe de voce.",
			push = {chance = 100}}
	}},
	{name = "Rain of Poison", key = "necromancer/rain of poison", level = 40, vocation = 11, glyphs = {
		-- ticks: pulses of the rain (5 normally)
		A = {name = "Acid Rain", description = "The rain lasts 8 seconds (8 pulses) instead of 5.",
			descriptionPt = "A chuva dura 8 segundos (8 pulsos) em vez de 5.",
			ticks = 8},
		-- buff: version of the buff in Necro.buffs; party: radius in sqm whose party members get it too
		B = {name = "Corrosive Rain", description = "Venom Corrosion gives +40% poison penetration for 20 seconds, to you and your party within 7 sqm.",
			descriptionPt = "O Venom Corrosion da +40% de penetracao de veneno por 20 segundos, a voce e a sua party a ate 7 sqm.",
			buff = "venom_corrosion_strong", party = 7}
	}},
	{name = "Death Tornado", key = "necromancer/death tornado", level = 46, vocation = 11, glyphs = {
		-- turns: the disc sweeps this many times in a row; share: fraction of the damage of each turn (2 x 0.7 = 140%)
		A = {name = "Twin Gale", description = "The tornado sweeps around you twice (1.3 seconds each), for a total of 140% of the damage.",
			descriptionPt = "O tornado varre ao seu redor duas vezes (1,3 segundo cada), num total de 140% do dano.",
			turns = 2, share = 0.7},
		B = {name = "Dead Calm", description = "Every enemy hit is 35% slower for 4 seconds.",
			descriptionPt = "Todo inimigo atingido fica 35% mais lento por 4 segundos.",
			slow = {percent = 0.35, duration = 4000}}
	}},

	-- buffs and support
	{name = "Bone Armor", key = "necromancer/bone armor", level = 16, vocation = 11, glyphs = {
		-- armor: % of physical resistance; later: the summons raised while the buff lasts get it too
		A = {name = "Ossified Armor", description = "+40% physical resistance (instead of 25%), also on the summons you raise while it lasts.",
			descriptionPt = "+40% de resistencia fisica (em vez de 25%), tambem nos summons que voce invocar enquanto durar.",
			armor = 40, later = true},
		-- spikes: % of the damage that a monster hitting a summon takes back (event NecroSpikes)
		B = {name = "Spiked Bones", description = "While it lasts, monsters that hit your summons take 10% of the damage back.",
			descriptionPt = "Enquanto durar, monstros que atingem seus summons levam 10% do dano de volta.",
			spikes = 10}
	}},
	{name = "Unholy Frenzy", key = "necromancer/unholy frenzy", level = 23, vocation = 11, glyphs = {
		-- buff: version of the buff in Necro.buffs; frenzy: damage multiplier
		A = {name = "Dire Frenzy", description = "+45% damage on the summons, but only for 12 seconds.",
			descriptionPt = "+45% de dano nos summons, mas so por 12 segundos.",
			buff = "unholy_frenzy_dire", frenzy = 1.45},
		-- leech: % of the damage of each attack that the summon recovers as health
		B = {name = "Bloodthirsty Dead", description = "While it lasts, your summons recover 5% of the damage of each attack as health.",
			descriptionPt = "Enquanto durar, seus summons recuperam 5% do dano de cada ataque em vida.",
			leech = 5}
	}},
	{name = "Soul Sacrifice", key = "necromancer/soul sacrifice", level = 31, vocation = 11, glyphs = {
		-- refund: soul given back (3 normally)
		A = {name = "Mercy of the Fallen", description = "Gives back 5 soul instead of 3.",
			descriptionPt = "Devolve 5 soul em vez de 3.",
			refund = 5},
		-- buff: version of the buff; heal: % of your maximum health recovered at once
		B = {name = "Dark Pact", description = "The bonus is +60% death and poison damage (instead of 40%) and you recover 10% of your health.",
			descriptionPt = "O bonus e +60% de dano de morte e veneno (em vez de 40%) e voce recupera 10% da vida.",
			buff = "soul_sacrifice_pact", heal = 10}
	}},
	{name = "Bone Shell", key = "necromancer/bone shell", level = 31, vocation = 11, glyphs = {
		A = {name = "Reinforced Shell", description = "+24 armor and +18 defense instead of +14 and +10.",
			descriptionPt = "+24 de armadura e +18 de defesa em vez de +14 e +10.",
			buff = "bone_shell_reinforced"},
		B = {name = "Shell Burst", description = "When the shell ends it explodes in death around you (radius 2).",
			descriptionPt = "Quando a casca acaba ela explode em morte ao seu redor (raio 2).",
			buff = "bone_shell_burst"}
	}},
	{name = "Bone Mend", key = "necromancer/bone mend", level = 14, vocation = 11, glyphs = {
		A = {name = "Greater Mend", description = "+30% healing and 9 sqm of range (instead of 7).",
			descriptionPt = "+30% de cura e 9 sqm de alcance (em vez de 7).",
			healing = 1.3, radius = 9},
		-- link: you recover `percent`% of the average healing of the spell too
		B = {name = "Marrow Link", description = "You recover 25% of the average healing of the spell as well.",
			descriptionPt = "Voce tambem recupera 25% da cura media da magia.",
			link = {percent = 25}}
	}},
	{name = "Recall", key = "necromancer/recall", level = 11, vocation = 11, glyphs = {
		A = {name = "Swift Recall", description = "You and your summons gain haste (+30% speed) for 3 seconds.",
			descriptionPt = "Voce e seus summons ganham haste (+30% de velocidade) por 3 segundos.",
			haste = {duration = 3000}},
		-- guard: % less damage taken by the summons that were recalled
		B = {name = "Bone Barrier", description = "The summons arrive with 15% less damage from every element for 6 seconds.",
			descriptionPt = "Os summons chegam com 15% menos dano de todo elemento por 6 segundos.",
			guard = {percent = 15, duration = 6000}}
	}},

	-- Lich (premium)
	{name = "Soul Siphon", key = "necromancer/soul siphon", level = 58, vocation = 11, glyphs = {
		-- selfHeal / summonHeal: share of the damage dealt that heals you / your summons (0.40 / 0.10 normally)
		A = {name = "Greater Siphon", description = "Heals you for 55% of the damage (instead of 40%) and your summons for 15% (instead of 10%).",
			descriptionPt = "Cura voce em 55% do dano (em vez de 40%) e seus summons em 15% (em vez de 10%).",
			selfHeal = 0.55, summonHeal = 0.15},
		-- execute: the hit deals `damage` times more against a target with `below`% of its health or less; soul: soul for a kill (1 normally)
		B = {name = "Reaping Siphon", description = "+50% damage against targets with 30% health or less, and a kill gives 2 soul instead of 1.",
			descriptionPt = "+50% de dano em alvos com 30% de vida ou menos, e a morte da 2 soul em vez de 1.",
			execute = {below = 30, damage = 1.5}, soul = 2}
	}},
	{name = "Summon Bone Abomination", key = "necromancer/summon bone abomination", level = 62, vocation = 11, glyphs = {
		-- tauntRadius: radius (sqm) of the Taunt of the abomination (1 normally)
		A = {name = "Colossal Bones", description = "The abomination has 40% more health and its taunt reaches 5 sqm.",
			descriptionPt = "A abomination tem 40% mais vida e o taunt dela alcanca 5 sqm.",
			vitality = 1.4, tauntRadius = 5},
		-- blast: the explosion when it dies has a bigger area (radius 3, 7x7) and `damage` times the damage
		B = {name = "Volatile Marrow", description = "The explosion when it dies is bigger (7x7) and deals 50% more damage.",
			descriptionPt = "A explosao quando ela morre e maior (7x7) e causa 50% mais dano.",
			blast = {damage = 1.5}}
	}},
	{name = "Corpse Explosion", key = "necromancer/corpse explosion", level = 66, vocation = 11, glyphs = {
		-- chain: up to `corpses` other corpses within `radius` sqm of the explosion explode too, with `share` of the damage
		A = {name = "Chain Detonation", description = "Up to 2 other corpses in the area explode too, for 50% of the damage each.",
			descriptionPt = "Ate 2 outros corpos na area tambem explodem, com 50% do dano cada.",
			chain = {corpses = 2, share = 0.5, radius = 2}},
		B = {name = "Shattering Blast", description = "Every enemy hit is 50% slower for 3 seconds.",
			descriptionPt = "Todo inimigo atingido fica 50% mais lento por 3 segundos.",
			slow = {percent = 0.5, duration = 3000}}
	}},
	{name = "Army of the Dead", key = "necromancer/army of the dead", level = 70, vocation = 11, glyphs = {
		-- count / duration: soldiers raised and how long they last (3 and 20s normally)
		A = {name = "Legion", description = "Raises 5 bone soldiers for 15 seconds instead of 3 for 20.",
			descriptionPt = "Levanta 5 bone soldiers por 15 segundos em vez de 3 por 20.",
			count = 5, duration = 15000},
		-- taunt: the soldiers challenge the monsters within `radius` sqm every `every` ms; slow: every hit of a soldier slows the target
		B = {name = "Undying Vanguard", description = "The 3 soldiers last 30 seconds, challenge the monsters around them and every hit slows the target by 20% for 2 seconds.",
			descriptionPt = "Os 3 soldados duram 30 segundos, desafiam os monstros em volta e cada golpe deixa o alvo 20% mais lento por 2 segundos.",
			duration = 30000, taunt = {radius = 3, every = 6000}, slow = {percent = 0.2, duration = 2000}}
	}},

	-- ===== Assassin (vocation 13; the Nightblade follows). Names are provisional, designed by Claude =====
	-- The assassin spells do not go through the SpellBalance: every field is read by the script in data/spells/scripts/assassin/
	-- (and Assassin.* in data/lib/374-assassin.lua). Each spell has two glyphs of different kinds.
	{name = "Quick Slash", key = "assassin/quick slash", level = 8, vocation = 13, glyphs = {
		-- flurry: chance (%) of a second cut at once, with `percent`% of the damage
		A = {name = "Rapid Flurry", description = "20% chance to cut again at once, for 60% of the damage.",
			descriptionPt = "20% de chance de cortar de novo na hora, com 60% do dano.",
			flurry = {chance = 20, percent = 60}},
		-- momentum: chance (%) of giving `amount` Momentum stacks instead of 1
		B = {name = "Opening Cut", description = "25% chance to give 2 Momentum stacks instead of 1.",
			descriptionPt = "25% de chance de dar 2 stacks de Momentum em vez de 1.",
			momentum = {chance = 25, amount = 2}}
	}},
	{name = "Shadow Step", key = "assassin/shadow step", level = 12, vocation = 13, glyphs = {
		-- longDodge: the dodge buff becomes +40% for 3s (Assassin.buffs.shadow_dodge_long)
		A = {name = "Fleeting Shade", description = "The dodge after the step is +40% instead of +25% and lasts 3 seconds.",
			descriptionPt = "A esquiva depois do passo e de +40% em vez de +25% e dura 3 segundos.",
			longDodge = true},
		-- paralyze: slow in % for `duration` ms on the target
		B = {name = "Lingering Fear", description = "The target is slowed by 40% for 3 seconds after the step.",
			descriptionPt = "O alvo fica 40% mais lento por 3 segundos depois do passo.",
			paralyze = {percent = 0.4, duration = 3000}}
	}},
	{name = "Twin Fang", key = "assassin/twin fang", level = 16, vocation = 13, glyphs = {
		-- bleed: every cut makes the target bleed for `percent`% of its average damage, paid in `ticks` hits, one every `interval` ms
		A = {name = "Serrated Fangs", description = "Every cut makes the target bleed for 40% of its damage, over 4 seconds.",
			descriptionPt = "Cada corte faz o alvo sangrar por 40% do dano dele, ao longo de 4 segundos.",
			bleed = {percent = 40, ticks = 4, interval = 1000}},
		-- leech: every cut that hits heals `percent`% of your maximum health
		B = {name = "Hungry Fangs", description = "You recover 3% of your maximum health for every cut that hits.",
			descriptionPt = "Voce recupera 3% da sua vida maxima por corte que acertar.",
			leech = {percent = 3}}
	}},
	{name = "Venom Edge", key = "assassin/venom edge", level = 20, vocation = 13, glyphs = {
		-- poison: the poison hits `multiplier` times harder and lasts `ticks` seconds
		A = {name = "Lethal Dose", description = "The poison deals double damage per second and lasts 10 seconds.",
			descriptionPt = "O veneno causa o dobro de dano por segundo e dura 10 segundos.",
			poison = {multiplier = 2, ticks = 10}},
		-- paralyze: slow on the target; resist: earth resistance taken from the monster (before the hit)
		B = {name = "Creeping Toxin", description = "The target is slowed by 30% for 4 seconds and loses 10% earth resistance for 8 seconds.",
			descriptionPt = "O alvo fica 30% mais lento por 4 segundos e perde 10% de resistencia a terra por 8 segundos.",
			paralyze = {percent = 0.3, duration = 4000}, resist = {percent = 10, duration = 8000}}
	}},
	{name = "Bleeding Cut", key = "assassin/bleeding cut", level = 25, vocation = 13, glyphs = {
		-- cutDamage: multiplier of the cut; ticks: seconds of bleeding
		A = {name = "Open Wound", description = "The cut deals 30% more damage and the bleeding lasts 8 seconds instead of 6.",
			descriptionPt = "O corte causa 30% a mais de dano e o sangramento dura 8 segundos em vez de 6.",
			cutDamage = 1.3, ticks = 8},
		-- spread: the bleeding also starts on the enemies within `range` sqm of the target, with `percent`% per tick
		B = {name = "Hemorrhage", description = "The bleeding also spreads to the enemies within 2 sqm of the target, with 50% of the damage.",
			descriptionPt = "O sangramento tambem se espalha para os inimigos a ate 2 sqm do alvo, com 50% do dano.",
			spread = {range = 2, percent = 50}}
	}},
	{name = "Backstab", key = "assassin/backstab", level = 28, vocation = 13, glyphs = {
		-- buff: after the hit, +15% critical chance for 6s (Assassin.buffs.assassins_prey)
		A = {name = "Assassin's Prey", description = "After the blow you get +15% critical chance for 6 seconds.",
			descriptionPt = "Depois do golpe voce ganha +15% de chance de critico por 6 segundos.",
			buff = true},
		-- side: the sides of the target count too, only its front is refused
		B = {name = "Shadowed Strike", description = "The blow also works from the sides of the target, not only from behind.",
			descriptionPt = "O golpe tambem funciona pelos lados do alvo, nao so pelas costas.",
			side = true}
	}},
	{name = "Smoke Bomb", key = "assassin/smoke bomb", level = 30, vocation = 13, glyphs = {
		-- paralyze: slow on every enemy hit
		A = {name = "Choking Smoke", description = "Every enemy hit is slowed by 40% for 4 seconds.",
			descriptionPt = "Todo inimigo atingido fica 40% mais lento por 4 segundos.",
			paralyze = {percent = 0.4, duration = 4000}},
		-- linger: `pulses` more pulses of the smoke, one every `interval` ms, each with `percent`% of the damage
		B = {name = "Lingering Haze", description = "The smoke stays for 4 more seconds: 4 more pulses, each with 25% of the damage.",
			descriptionPt = "A fumaca fica por mais 4 segundos: 4 pulsos a mais, cada um com 25% do dano.",
			linger = {pulses = 4, percent = 25, interval = 1000}}
	}},
	{name = "Blade Dance", key = "assassin/blade dance", level = 35, vocation = 13, glyphs = {
		-- wide: the area is a circle of radius 2 (5x5) instead of 3x3
		A = {name = "Whirling Blades", description = "The area is 1 sqm bigger (radius 2 instead of 3x3).",
			descriptionPt = "A area fica 1 sqm maior (raio 2 em vez de 3x3).",
			wide = true},
		-- heal: percent of your maximum health back for each enemy hit (up to `targets`)
		B = {name = "Dance of Steel", description = "You recover 2% of your maximum health for each enemy hit (up to 5).",
			descriptionPt = "Voce recupera 2% da sua vida maxima por inimigo atingido (ate 5).",
			heal = {percent = 2, targets = 5}}
	}},
	{name = "Bloodthirst", key = "assassin/bloodthirst", level = 40, vocation = 13, glyphs = {
		-- buff: key of the buff of Assassin.buffs (data/lib/374-assassin.lua) that replaces the normal one
		A = {name = "Crimson Thirst", description = "The life leech is 20% instead of 12%.",
			descriptionPt = "O life leech e de 20% em vez de 12%.",
			buff = "bloodthirst_crimson"},
		B = {name = "Predator's Edge", description = "+15% critical chance (instead of 5%) and +10% physical damage, and the buff lasts 15 seconds.",
			descriptionPt = "+15% de chance de critico (em vez de 5%) e +10% de dano fisico, e o buff dura 15 segundos.",
			buff = "bloodthirst_predator"}
	}},
	{name = "Execute", key = "assassin/execute", level = 46, vocation = 13, glyphs = {
		-- execute: the knife deals `damage` times more when the target has less than `below`% of its health (replaces 30% / x1.75)
		A = {name = "Merciless", description = "The bonus applies to targets below 40% health (instead of 30%) and is x2.0 instead of x1.75.",
			descriptionPt = "O bonus vale para alvos abaixo de 40% de vida (em vez de 30%) e e x2,0 em vez de x1,75.",
			execute = {below = 40, damage = 2.0}},
		-- bounty: if the knife kills the target you get the Momentum stacks back and `mana`% of your maximum mana
		B = {name = "Bounty", description = "If the knife kills the target you get the Momentum stacks it spent back and recover 10% of your maximum mana.",
			descriptionPt = "Se a faca matar o alvo voce recebe de volta os stacks de Momentum gastos e recupera 10% da sua mana maxima.",
			bounty = {mana = 10}}
	}},
	{name = "Deathblow", key = "assassin/deathblow", level = 50, vocation = 13, glyphs = {
		-- below: the target may have up to this % of its health (instead of 25%)
		A = {name = "Final Mercy", description = "The target can have up to 35% of its health (instead of 25%).",
			descriptionPt = "O alvo pode ter ate 35% de vida (em vez de 25%).",
			below = 35},
		-- reaper: if the blow kills the target, haste (+30%) and invisibility for the given ms
		B = {name = "Reaper's Rush", description = "If the blow kills the target you gain haste for 5 seconds and invisibility for 2 seconds.",
			descriptionPt = "Se o golpe matar o alvo voce ganha haste por 5 segundos e invisibilidade por 2 segundos.",
			reaper = {haste = 5000, invisible = 2000}}
	}},
	{name = "Vanish", key = "assassin/vanish", level = 54, vocation = 13, glyphs = {
		-- haste: speed of the Haste spell (+30%) for that many ms
		A = {name = "Ghost Walk", description = "You also gain haste (+30% speed) for 5 seconds.",
			descriptionPt = "Voce tambem ganha haste (+30% de velocidade) por 5 segundos.",
			haste = 5000},
		-- lethal: the first spell hit within `duration` ms deals `damage` times more
		B = {name = "Lethal Shadow", description = "The first spell hit within 5 seconds deals 40% more damage.",
			descriptionPt = "O primeiro golpe de magia em ate 5 segundos causa 40% a mais de dano.",
			lethal = {damage = 1.4, duration = 5000}}
	}},
	{name = "Thousand Cuts", key = "assassin/thousand cuts", level = 58, vocation = 13, glyphs = {
		-- bleed: every cut makes the target bleed for `percent`% of its average damage, in `ticks` hits
		A = {name = "Rending Flurry", description = "Every cut makes the target bleed for 25% of its damage, over 5 seconds.",
			descriptionPt = "Cada corte faz o alvo sangrar por 25% do dano dele, ao longo de 5 segundos.",
			bleed = {percent = 25, ticks = 5, interval = 1000}},
		-- splash: every cut also hits the other enemies within `range` sqm of the target, with `percent`% of the damage
		B = {name = "Whirling Cuts", description = "Every cut also hits the other enemies within 1 sqm of the target, with 40% of the damage.",
			descriptionPt = "Cada corte tambem atinge os outros inimigos a ate 1 sqm do alvo, com 40% do dano.",
			splash = {range = 1, percent = 40}}
	}},
	{name = "Death Mark", key = "assassin/death mark", level = 62, vocation = 13, glyphs = {
		-- resist: death resistance taken from the marked monster while the mark lasts
		A = {name = "Marked for Ruin", description = "The marked monster loses 15% death resistance for 6 seconds.",
			descriptionPt = "O monstro marcado perde 15% de resistencia a morte por 6 segundos.",
			resist = {percent = 15, duration = 6000}},
		-- wide: the detonation is a circle of radius 2 (5x5) instead of 3x3
		B = {name = "Spreading Doom", description = "The detonation is 1 sqm bigger (radius 2 instead of 3x3).",
			descriptionPt = "A detonacao fica 1 sqm maior (raio 2 em vez de 3x3).",
			wide = true}
	}},
	{name = "Phantom Clones", key = "assassin/phantom clones", level = 66, vocation = 13, glyphs = {
		-- count: number of clones
		A = {name = "Legion of Shadows", description = "3 clones instead of 2.",
			descriptionPt = "3 clones em vez de 2.",
			count = 3},
		-- duration: ms the clones last; challenge: radius (sqm) of the monsters that the clones challenge when they appear
		B = {name = "Enduring Illusion", description = "The clones last 18 seconds and challenge the monsters within 3 sqm when they appear.",
			descriptionPt = "Os clones duram 18 segundos e desafiam os monstros a ate 3 sqm quando aparecem.",
			duration = 18000, challenge = 3}
	}},
	{name = "Night Veil", key = "assassin/night veil", level = 70, vocation = 13, glyphs = {
		-- swift: the buff lasts 15s and you also gain haste (+30%) for the same time
		A = {name = "Veil of Swiftness", description = "The veil lasts 15 seconds and also gives haste (+30% speed) while it lasts.",
			descriptionPt = "O veu dura 15 segundos e tambem da haste (+30% de velocidade) enquanto durar.",
			swift = true},
		-- guard: besides the veil, `percent`% less damage of every element for `duration` ms (buff in !buffs, subId 8407)
		B = {name = "Veil of Reflection", description = "Besides the veil, you take 15% less damage from every element for 10 seconds.",
			descriptionPt = "Alem do veu, voce recebe 15% menos dano de todo elemento por 10 segundos.",
			guard = {percent = 15, duration = 10000}}
	}},

	-- ===== Berserker (vocation 15; the Warlord follows). Names and numbers are provisional, designed by Claude =====
	-- The Berserker spells do not go through the SpellBalance, so every field is read by the script in data/spells/scripts/berserker/
	-- (`damage` is only used by Cleave). Each spell has two glyphs of different kinds.
	{name = "Cleave", key = "berserker/cleave", level = 8, vocation = 15, glyphs = {
		-- wide: the swing also hits the 3 tiles in front of you
		A = {name = "Wide Cleave", description = "The swing also hits the 3 tiles in front of you and deals 10% more damage.",
			descriptionPt = "O golpe tambem atinge os 3 tiles a sua frente e causa 10% a mais de dano.",
			wide = true, damage = 1.1},
		-- fury: chance (%) of 1 extra stack of Fury
		B = {name = "Fury Surge", description = "30% chance to gain 1 extra stack of Fury.",
			descriptionPt = "30% de chance de ganhar 1 stack extra de Furia.",
			fury = {chance = 30}}
	}},
	{name = "Savage Leap", key = "berserker/savage leap", level = 12, vocation = 15, glyphs = {
		-- stun: every enemy hit by the landing is paralyzed (percent 0.95 = almost stopped) for `duration` ms
		A = {name = "Quaking Landing", description = "Every enemy hit by the landing is paralyzed for 1.5 seconds.",
			descriptionPt = "Todo inimigo atingido pela aterrissagem fica paralisado por 1,5 segundo.",
			stun = {percent = 0.95, duration = 1500}},
		-- range: sqm the leap reaches (4 normally); haste: speed of the Haste spell for `duration` ms after the leap
		B = {name = "Long Leap", description = "The leap reaches 6 sqm (instead of 4) and you gain haste (+30% speed) for 3 seconds after it.",
			descriptionPt = "O pulo alcanca 6 sqm (antes 4) e voce ganha haste (+30% de velocidade) por 3 segundos depois dele.",
			range = 6, haste = {duration = 3000}}
	}},
	{name = "Rending Blow", key = "berserker/rending blow", level = 16, vocation = 15, glyphs = {
		-- bleed: ticks of 1s (6 normally) and the damage of each tick times `multiplier`
		A = {name = "Deep Wound", description = "The bleeding lasts 10 seconds (instead of 6) and hurts 40% more each second.",
			descriptionPt = "O sangramento dura 10 segundos (antes 6) e causa 40% a mais de dano por segundo.",
			bleed = {ticks = 10, multiplier = 1.4}},
		-- resist: physical resistance taken from the monster for `duration` ms (before the hit, so the hit already benefits)
		B = {name = "Sundering Blow", description = "The target loses 15% physical resistance for 8 seconds (monsters only).",
			descriptionPt = "O alvo perde 15% de resistencia fisica por 8 segundos (so monstros).",
			resist = {percent = 15, duration = 8000}}
	}},
	{name = "Warcry", key = "berserker/warcry", level = 20, vocation = 15, glyphs = {
		-- guard: % less damage from every element for `duration` ms (buff Iron Cry in !buffs, subId 8452)
		A = {name = "Iron Cry", description = "You take 10% less damage from every element for 8 seconds.",
			descriptionPt = "Voce recebe 10% menos dano de todo elemento por 8 segundos.",
			guard = {percent = 10, duration = 8000}},
		-- rally: the party within `radius` sqm gets the armor and defense of the Warcry and haste for `haste` ms
		B = {name = "Rallying Cry", description = "Your party within 5 sqm also gets the armor and defense of the Warcry, and haste (+30% speed) for 4 seconds.",
			descriptionPt = "Sua party a ate 5 sqm tambem ganha o armor e a defense do Warcry, e haste (+30% de velocidade) por 4 segundos.",
			rally = {radius = 5, haste = 4000}}
	}},
	{name = "Whirlwind", key = "berserker/whirlwind", level = 25, vocation = 15, glyphs = {
		-- wide: a circle of radius 2 (AREA_CIRCLE2X2) instead of 3x3
		A = {name = "Hurricane", description = "The area is a circle of 2 sqm of radius (5x5) instead of 3x3.",
			descriptionPt = "A area e um circulo de 2 sqm de raio (5x5) em vez de 3x3.",
			wide = true},
		-- heal: percent of the maximum health back for each enemy hit (up to `targets`)
		B = {name = "Bloodspin", description = "You recover 2% of your maximum health for each enemy hit (up to 5).",
			descriptionPt = "Voce recupera 2% da sua vida maxima por inimigo atingido (ate 5).",
			heal = {percent = 2, targets = 5}}
	}},
	{name = "Ground Slam", key = "berserker/ground slam", level = 30, vocation = 15, glyphs = {
		-- long: a bigger wave (one more sqm of range and two more of width at the far end)
		A = {name = "Seismic Reach", description = "A bigger wave: 1 more sqm of range and 2 more sqm of width at the far end.",
			descriptionPt = "Uma onda maior: 1 sqm a mais de alcance e 2 sqm a mais de largura na ponta.",
			long = true},
		-- stun: chance (%) of each creature hit to be paralyzed; slow: the normal slow of the spell, longer
		B = {name = "Tectonic Shock", description = "Each creature hit has a 30% chance to be paralyzed for 2 seconds, and the slow lasts 5 seconds instead of 3.",
			descriptionPt = "Cada criatura atingida tem 30% de chance de ficar paralisada por 2 segundos, e a lentidao dura 5 segundos em vez de 3.",
			stun = {chance = 30, percent = 0.95, duration = 2000, slow = {percent = 0.6, duration = 5000}}}
	}},
	{name = "Blood Pact", key = "berserker/blood pact", level = 35, vocation = 15, glyphs = {
		-- flesh: the leech of the pact is +14% instead of +8%
		A = {name = "Pact of Flesh", description = "The pact gives +14% life leech instead of +8%.",
			descriptionPt = "O pacto da +14% de life leech em vez de +8%.",
			flesh = true},
		-- vengeance: physical damage % (elemental amplification) and critical chance % while the pact lasts (buff in !buffs, subId 8454)
		B = {name = "Pact of Vengeance", description = "While the pact lasts you get +15% physical damage and +10% critical chance.",
			descriptionPt = "Enquanto o pacto durar voce ganha +15% de dano fisico e +10% de chance de critico.",
			vengeance = {amp = 15, critical = 10}}
	}},
	{name = "Rampage", key = "berserker/rampage", level = 40, vocation = 15, glyphs = {
		-- blows: number of blows in the same 1.2s; damage = multiplier of EACH blow: 6 blows of 1.3 * 4 / 6 = 130% of the original in total
		A = {name = "Relentless Rampage", description = "6 blows instead of 4 in the same time, for a total of 130% of the original damage.",
			descriptionPt = "6 golpes em vez de 4 no mesmo tempo, num total de 130% do dano original.",
			blows = {count = 6, damage = 1.3 * 4 / 6}},
		-- slow: percent (0.4 = 40% slower) for `duration` ms
		B = {name = "Hamstring", description = "The target is slowed by 40% for 4 seconds.",
			descriptionPt = "O alvo fica 40% mais lento por 4 segundos.",
			slow = {percent = 0.4, duration = 4000}}
	}},
	{name = "Skullsplitter", key = "berserker/skullsplitter", level = 46, vocation = 15, glyphs = {
		-- execute: the blow deals `damage` times more when the target has `below`% of its health or less
		A = {name = "Cranium Crusher", description = "The blow deals 50% more damage to targets with 30% health or less.",
			descriptionPt = "O golpe causa 50% a mais de dano em alvos com 30% de vida ou menos.",
			execute = {below = 30, damage = 1.5}},
		-- bounty: if the blow kills the target the health the spell cost comes back (15%) and `fury` stacks of Fury are given
		B = {name = "Bounty of Blood", description = "If the blow kills the target you get back the health the spell cost and gain 3 stacks of Fury.",
			descriptionPt = "Se o golpe matar o alvo voce recupera a vida que a magia custou e ganha 3 stacks de Furia.",
			bounty = {fury = 3}}
	}},
	{name = "Roar of Fury", key = "berserker/roar of fury", level = 54, vocation = 15, glyphs = {
		-- stacks: stacks of Fury given (5 normally)
		A = {name = "Berserk Roar", description = "Gives 7 stacks of Fury instead of 5.",
			descriptionPt = "Da 7 stacks de Furia em vez de 5.",
			stacks = 7},
		-- slow: every enemy within `radius` sqm is slowed by `percent` for `duration` ms
		B = {name = "Dreadful Roar", description = "Every enemy within 3 sqm is slowed by 40% for 4 seconds.",
			descriptionPt = "Todo inimigo a ate 3 sqm fica 40% mais lento por 4 segundos.",
			slow = {radius = 3, percent = 0.4, duration = 4000}}
	}},
	{name = "Earthshatter", key = "berserker/earthshatter", level = 58, vocation = 15, glyphs = {
		-- echo: a second wave `delay` ms later with `share` of the damage
		A = {name = "Aftershock", description = "A second wave shakes the ground 1.2 seconds later, with 60% of the damage.",
			descriptionPt = "Uma segunda onda sacode o chao 1,2 segundo depois, com 60% do dano.",
			echo = {delay = 1200, share = 0.6}},
		-- guard: % less damage from every element for `duration` ms (buff Stonehide in !buffs, subId 8451)
		B = {name = "Stonehide", description = "After the blow you take 20% less damage from every element for 8 seconds.",
			descriptionPt = "Depois do golpe voce recebe 20% menos dano de todo elemento por 8 segundos.",
			guard = {percent = 20, duration = 8000}}
	}},
	{name = "Blood Frenzy", key = "berserker/blood frenzy", level = 62, vocation = 15, glyphs = {
		-- haste: speed of the Haste spell while the frenzy lasts
		A = {name = "Hunting Frenzy", description = "You gain haste (+30% speed) while the frenzy lasts.",
			descriptionPt = "Voce ganha haste (+30% de velocidade) enquanto o frenzy durar.",
			haste = true},
		-- guard: % less damage from every element (buff Unbroken Frenzy in !buffs, subId 8453); immune: no paralysis
		B = {name = "Unbroken Frenzy", description = "While the frenzy lasts you take 15% less damage from every element and cannot be paralyzed.",
			descriptionPt = "Enquanto o frenzy durar voce recebe 15% menos dano de todo elemento e nao pode ser paralisado.",
			guard = {percent = 15}, immune = true}
	}},
	{name = "Titan's Wrath", key = "berserker/titans wrath", level = 66, vocation = 15, glyphs = {
		-- finale: the last blow hits a circle of radius 2 (5x5) and deals `damage` times more
		A = {name = "Cataclysm", description = "The last blow hits a circle of 2 sqm of radius (5x5) and deals 20% more damage.",
			descriptionPt = "O ultimo golpe atinge um circulo de 2 sqm de raio (5x5) e causa 20% a mais de dano.",
			finale = {damage = 1.2}},
		-- grip: every blow slows the enemies hit; the last one stuns them for `stun` ms instead
		B = {name = "Titan's Grip", description = "Every blow slows the enemies hit by 40% for 4 seconds, and the last one paralyzes them for 2 seconds.",
			descriptionPt = "Cada golpe deixa os inimigos atingidos 40% mais lentos por 4 segundos, e o ultimo os paralisa por 2 segundos.",
			grip = {percent = 0.4, duration = 4000, stun = 2000}}
	}},
	{name = "Undying Rage", key = "berserker/undying rage", level = 70, vocation = 15, glyphs = {
		-- heal: percent of the maximum health back when the rage ends
		A = {name = "Second Life", description = "When the rage ends you recover 30% of your maximum health.",
			descriptionPt = "Quando a furia acaba voce recupera 30% da sua vida maxima.",
			heal = {percent = 30}},
		-- vengeance: physical damage % (elemental amplification) and critical chance % while the rage lasts (buff in !buffs, subId 8455)
		B = {name = "Vengeful Rage", description = "While the rage lasts you get +30% physical damage and +15% critical chance.",
			descriptionPt = "Enquanto a furia durar voce ganha +30% de dano fisico e +15% de chance de critico.",
			vengeance = {amp = 30, critical = 15}}
	}},

	-- ===== Archer (vocation 17; the Ranger follows). Names and numbers are provisional, designed by Claude =====
	-- The 4 Enchant spells have no glyphs. The Archer spells do not go through the SpellBalance, so every field is read by the script in
	-- data/spells/scripts/archer/. The glyphs work with any enchantment (they do not repeat what the element already does).
	{name = "Elemental Shot", key = "archer/elemental shot", level = 8, vocation = 17, glyphs = {
		-- refund: chance (%) of getting the mana of the shot back
		A = {name = "Frugal Quiver", description = "25% chance to get the mana of the shot back.",
			descriptionPt = "25% de chance de recuperar a mana do tiro.",
			refund = {chance = 25}},
		-- far: damage multiplier when the target is `distance` sqm away or farther
		B = {name = "Sharpshot", description = "The shot deals 25% more damage to targets 5 sqm away or farther.",
			descriptionPt = "O tiro causa 25% a mais de dano em alvos a 5 sqm ou mais.",
			far = {distance = 5, damage = 1.25}}
	}},
	{name = "Piercing Arrow", key = "archer/piercing arrow", level = 14, vocation = 17, glyphs = {
		-- long: the line is `length` tiles long (the range in spells.xml is 9) and the damage is multiplied
		A = {name = "Longbow Pierce", description = "The arrow reaches 9 sqm (instead of 6) and deals 10% more damage.",
			descriptionPt = "A flecha alcanca 9 sqm (antes 6) e causa 10% a mais de dano.",
			long = {length = 9, damage = 1.1}},
		-- tempo: after the shot +`amp`% damage and +`critical`% critical chance for `duration` ms (buff in !buffs, subId 8710)
		B = {name = "Hunter's Tempo", description = "After the shot you get +10% damage and +15% critical chance for 6 seconds.",
			descriptionPt = "Depois do tiro voce ganha +10% de dano e +15% de chance de critico por 6 segundos.",
			tempo = {amp = 10, critical = 15, duration = 6000}}
	}},
	{name = "Twin Shot", key = "archer/twin shot", level = 18, vocation = 17, glyphs = {
		-- triple: a third arrow; damage = multiplier of EACH arrow: 3 arrows of 1.3 * 2 / 3 = 130% of the original in total
		A = {name = "Triple Shot", description = "Fires 3 arrows instead of 2, for a total of 130% of the original damage.",
			descriptionPt = "Dispara 3 flechas em vez de 2, num total de 130% do dano original.",
			triple = {damage = 1.3 * 2 / 3}},
		-- leech: percent of the maximum health back for each arrow that hits
		B = {name = "Leeching Arrow", description = "You recover 2% of your maximum health for each arrow that hits.",
			descriptionPt = "Voce recupera 2% da sua vida maxima por flecha que acertar.",
			leech = {percent = 2}}
	}},
	{name = "Elemental Trap", key = "archer/elemental trap", level = 22, vocation = 17, glyphs = {
		-- lasting: the trap lasts `duration` seconds and hurts `damage` times more
		A = {name = "Lasting Trap", description = "The trap lasts 10 seconds (instead of 6) and hurts 30% more each second.",
			descriptionPt = "A armadilha dura 10 segundos (antes 6) e causa 30% a mais de dano por segundo.",
			lasting = {duration = 10, damage = 1.3}},
		-- net: whoever steps in is slowed (0.5 = 50%) for `duration` ms (after the root or stun of ice and energy)
		B = {name = "Sticky Net", description = "Whoever steps into the trap is slowed by 50% for 4 seconds (after the root or stun of ice and energy).",
			descriptionPt = "Quem pisa na armadilha fica 50% mais lento por 4 segundos (depois da prisao ou do stun de gelo e raio).",
			net = {percent = 0.5, duration = 4000}}
	}},
	{name = "Disengage", key = "archer/disengage", level = 26, vocation = 17, glyphs = {
		-- retreat: the jump reaches `distance` tiles and gives haste (+30%) for `haste` ms
		A = {name = "Rolling Retreat", description = "You jump up to 5 tiles back (instead of 3) and gain haste (+30% speed) for 3 seconds.",
			descriptionPt = "Voce salta ate 5 tiles para tras (antes 3) e ganha haste (+30% de velocidade) por 3 segundos.",
			retreat = {distance = 5, haste = 3000}},
		-- veil: % less damage from every element for `duration` ms (buff in !buffs, subId 8711)
		B = {name = "Smoke Veil", description = "After the jump you take 20% less damage from every element for 5 seconds.",
			descriptionPt = "Depois do salto voce recebe 20% menos dano de todo elemento por 5 segundos.",
			veil = {percent = 20, duration = 5000}}
	}},
	{name = "Arrow Fan", key = "archer/arrow fan", level = 30, vocation = 17, glyphs = {
		-- wide: a bigger cone (`length` long, `halfWidth` tiles to each side)
		A = {name = "Wide Fan", description = "A bigger cone: 6 sqm long and 5 sqm wide.",
			descriptionPt = "Um cone maior: 6 sqm de comprimento e 5 sqm de largura.",
			wide = {length = 6, halfWidth = 2}},
		-- scatter: every creature hit is pushed 1 sqm away from you
		B = {name = "Scatter Shot", description = "Every creature hit is pushed 1 sqm away from you.",
			descriptionPt = "Toda criatura atingida e empurrada 1 sqm para longe de voce.",
			scatter = {chance = 100}}
	}},
	{name = "Rain of Arrows", key = "archer/rain of arrows", level = 36, vocation = 17, glyphs = {
		-- storm: more hits in the same 1.5s; damage = multiplier of EACH hit: 9 hits of 1.3 * 6 / 9 = 130% of the original in total
		A = {name = "Storm of Arrows", description = "9 hits instead of 6 in the same time, for a total of 130% of the original damage.",
			descriptionPt = "9 acertos em vez de 6 no mesmo tempo, num total de 130% do dano original.",
			storm = {ticks = 9, damage = 1.3 * 6 / 9}},
		-- pierce: monsters in the area lose resistance to physical, fire, earth, ice and energy
		B = {name = "Armor-Piercing Rain", description = "Monsters in the area lose 10% resistance to physical, fire, earth, ice and energy for 6 seconds.",
			descriptionPt = "Monstros na area perdem 10% de resistencia a fisico, fogo, terra, gelo e energia por 6 segundos.",
			pierce = {percent = 10, duration = 6000}}
	}},
	{name = "Elemental Surge", key = "archer/elemental surge", level = 40, vocation = 17, glyphs = {
		-- haste: speed of the Haste spell while the surge lasts
		A = {name = "Swift Surge", description = "You gain haste (+30% speed) while the surge lasts.",
			descriptionPt = "Voce ganha haste (+30% de velocidade) enquanto o surge durar.",
			haste = true},
		-- ward: % less damage from every element while the surge lasts (buff in !buffs, subId 8712)
		B = {name = "Warding Surge", description = "While the surge lasts you take 15% less damage from every element.",
			descriptionPt = "Enquanto o surge durar voce recebe 15% menos dano de todo elemento.",
			ward = {percent = 15}}
	}},
	{name = "Overcharge Shot", key = "archer/overcharge shot", level = 46, vocation = 17, glyphs = {
		-- steady: while charging, % less damage from every element and no paralysis (buff in !buffs, subId 8713)
		A = {name = "Unflinching Charge", description = "While charging you take 25% less damage from every element and cannot be paralyzed.",
			descriptionPt = "Enquanto carrega voce recebe 25% menos dano de todo elemento e nao pode ser paralisado.",
			steady = {percent = 25}},
		-- quick: the charge takes `charge` ms (1200 normally)
		B = {name = "Quick Charge", description = "The charge takes 0.6 second instead of 1.2.",
			descriptionPt = "A carga leva 0,6 segundo em vez de 1,2.",
			quick = {charge = 600}}
	}},
	{name = "Convergence", key = "archer/convergence", level = 52, vocation = 17, glyphs = {
		-- burst: every arrow also explodes in 3x3 around the target; the others take `share` of the damage
		A = {name = "Prismatic Burst", description = "Every arrow also explodes in 3x3 around the target, hurting the others for 30% of the damage.",
			descriptionPt = "Cada flecha tambem explode em 3x3 ao redor do alvo, ferindo os outros com 30% do dano.",
			burst = {share = 0.3}},
		-- mark: the target loses resistance to physical, fire, earth, ice and energy before the arrows (monsters only)
		B = {name = "Harmonic Mark", description = "The target loses 10% resistance to physical, fire, earth, ice and energy for 8 seconds (monsters only).",
			descriptionPt = "O alvo perde 10% de resistencia a fisico, fogo, terra, gelo e energia por 8 segundos (so monstros).",
			mark = {percent = 10, duration = 8000}}
	}},
	{name = "Arrow Tempest", key = "archer/arrow tempest", level = 58, vocation = 17, glyphs = {
		-- relentless: more bounces and less damage lost on each one
		A = {name = "Relentless Tempest", description = "The arrow bounces 7 times (instead of 5) and loses only 7% of the damage on each bounce.",
			descriptionPt = "A flecha ricocheteia 7 vezes (antes 5) e perde so 7% do dano a cada ricochete.",
			relentless = {bounces = 7, falloff = 0.93}},
		-- rising: after the cast +`amp`% damage and +`critical`% critical chance for `duration` ms (buff in !buffs, subId 8714)
		B = {name = "Rising Gale", description = "After the cast you get +15% damage and +15% critical chance for 8 seconds.",
			descriptionPt = "Depois do tiro voce ganha +15% de dano e +15% de chance de critico por 8 segundos.",
			rising = {amp = 15, critical = 15, duration = 8000}}
	}},
	{name = "Elemental Avatar", key = "archer/elemental avatar", level = 62, vocation = 17, glyphs = {
		-- radiant: +`amp`% damage and +`critical`% critical chance while the avatar lasts (buff in !buffs, subId 8715)
		A = {name = "Radiant Avatar", description = "While the avatar lasts you get +15% damage and +15% critical chance.",
			descriptionPt = "Enquanto o avatar durar voce ganha +15% de dano e +15% de chance de critico.",
			radiant = {amp = 15, critical = 15}},
		-- regen: percent of the maximum health back every second while the avatar lasts
		B = {name = "Living Element", description = "While the avatar lasts you recover 1% of your maximum health every second.",
			descriptionPt = "Enquanto o avatar durar voce recupera 1% da sua vida maxima por segundo.",
			regen = {percent = 1}}
	}},
	{name = "Spirit Falcon", key = "archer/spirit falcon", level = 66, vocation = 17, glyphs = {
		-- fast: the falcon strikes every `interval` ms (1500 normally)
		A = {name = "Twin Falcons", description = "The falcon strikes every 1 second instead of every 1.5.",
			descriptionPt = "O falcao ataca a cada 1 segundo em vez de 1,5.",
			fast = {interval = 1000}},
		-- focus: +`amp`% damage and +`critical`% critical chance while the falcon lasts (buff in !buffs, subId 8716)
		B = {name = "Falcon's Focus", description = "While the falcon lasts you get +10% damage and +10% critical chance.",
			descriptionPt = "Enquanto o falcao durar voce ganha +10% de dano e +10% de chance de critico.",
			focus = {amp = 10, critical = 10}}
	}},
	{name = "Perfect Shot", key = "archer/perfect shot", level = 70, vocation = 17, glyphs = {
		-- execute: the shot deals `damage` times more when the target has `below`% of its health or less
		A = {name = "Deadeye", description = "The shot deals 50% more damage to targets with 30% health or less.",
			descriptionPt = "O tiro causa 50% a mais de dano em alvos com 30% de vida ou menos.",
			execute = {below = 30, damage = 1.5}},
		-- rush: if the shot kills the target you get back `mana`% of its cost and haste for `haste` ms
		B = {name = "Hunter's Rush", description = "If the shot kills the target you get back 50% of the mana cost of the spell and gain haste (+30% speed) for 3 seconds.",
			descriptionPt = "Se o tiro matar o alvo voce recupera 50% da mana da magia e ganha haste (+30% de velocidade) por 3 segundos.",
			rush = {mana = 50, haste = 3000}}
	}},

	-- ===== Geomancer (vocation 19; the Colossus follows). Names and numbers are provisional, designed by Claude =====
	-- Every spell has two glyphs of DIFFERENT kinds (single target damage, area, control, damage over time, debuff, sustain, defense, utility, buff).
	-- The Geomancer spells do not go through the SpellBalance, so every field is read by the script in data/spells/scripts/geomancer/.
	{name = "Stone Strike", key = "geomancer/stone strike", level = 8, vocation = 19, glyphs = {
		-- crush (single target damage): the strike deals `damage` times more
		A = {name = "Crushing Stone", description = "The strike deals 25% more damage.",
			descriptionPt = "O golpe causa 25% a mais de dano.",
			crush = {damage = 1.25}},
		-- cracked (debuff): the monster loses `percent` resistance to every element for `duration` ms
		B = {name = "Cracked Armor", description = "The monster loses 15% resistance to every element for 6 seconds.",
			descriptionPt = "O monstro perde 15% de resistencia a todo elemento por 6 segundos.",
			cracked = {percent = 15, duration = 6000}}
	}},
	{name = "Stone Skin", key = "geomancer/stone skin", level = 12, vocation = 19, glyphs = {
		-- bastion (defense): stronger numbers for the same duration
		A = {name = "Bastion Skin", description = "+12 armor, +9 defense, 15% less physical damage and 35% less damage of the element of the gem.",
			descriptionPt = "+12 de armor, +9 de defense, 15% menos dano fisico e 35% menos dano do elemento da gema.",
			bastion = {armor = 12, defense = 9, physical = 15, element = 35}},
		-- living (sustain): % of the maximum health back every second while the buff lasts
		B = {name = "Living Stone", description = "While the buff lasts you recover 1.5% of your maximum health every second.",
			descriptionPt = "Enquanto o buff durar voce recupera 1,5% da sua vida maxima por segundo.",
			living = {percent = 1.5}}
	}},
	{name = "Earthen Mend", key = "geomancer/earthen mend", level = 14, vocation = 19, glyphs = {
		-- deep (healing): the heal is `heal` times bigger
		A = {name = "Deep Mend", description = "The heal is 30% bigger.",
			descriptionPt = "A cura e 30% maior.",
			deep = {heal = 1.3}},
		-- purify (utility): removes harmful conditions and gives % less damage from every element for `duration` ms (buff in !buffs, subId 8910)
		B = {name = "Purifying Stone", description = "Removes every harmful condition and you take 10% less damage from every element for 5 seconds.",
			descriptionPt = "Remove toda condicao nociva e voce recebe 10% menos dano de todo elemento por 5 segundos.",
			purify = {percent = 10, duration = 5000}}
	}},
	{name = "Crystal Wall", key = "geomancer/crystal wall", level = 20, vocation = 19, glyphs = {
		-- grand (control): a longer wall that holds longer
		A = {name = "Grand Wall", description = "The wall has 7 crystals (instead of 5) and holds for 12 seconds (instead of 8).",
			descriptionPt = "A parede tem 7 cristais (antes 5) e dura 12 segundos (antes 8).",
			grand = {length = 7, duration = 12000}},
		-- volatile (area): every crystal explodes when it vanishes (power x damage[1] to damage[2], 1 tile around)
		B = {name = "Volatile Wall", description = "Every crystal explodes when it vanishes, hurting everyone within 1 tile.",
			descriptionPt = "Cada cristal explode ao sumir, ferindo todos a ate 1 tile.",
			volatile = {damage = {0.4, 0.6}}}
	}},
	{name = "Crystal Pillar", key = "geomancer/crystal pillar", level = 20, vocation = 19, glyphs = {
		-- stunning (control): a longer lane and an enemy under a rising crystal is stunned for `stun` ms
		A = {name = "Stunning Lane", description = "The lane has 7 crystals (instead of 5) and an enemy under a rising crystal is stunned for 1.5 seconds.",
			descriptionPt = "O corredor tem 7 cristais (antes 5) e um inimigo sob um cristal que nasce fica atordoado por 1,5 segundo.",
			stunning = {length = 7, stun = 1500}},
		-- shelter (defense): % less damage from every element while the crystals stand (buff in !buffs, subId 8911)
		B = {name = "Shelter Lane", description = "While the crystals stand you take 15% less damage from every element.",
			descriptionPt = "Enquanto os cristais estiverem de pe voce recebe 15% menos dano de todo elemento.",
			shelter = {percent = 15}}
	}},
	{name = "Stone Roar", key = "geomancer/stone roar", level = 22, vocation = 19, glyphs = {
		-- shatter (debuff): the monsters lose `percent` resistance to every element for `duration` ms
		A = {name = "Shattering Roar", description = "The monsters lose 20% resistance to every element for 6 seconds.",
			descriptionPt = "Os monstros perdem 20% de resistencia a todo elemento por 6 segundos.",
			shatter = {percent = 20, duration = 6000}},
		-- feed (sustain): % of the maximum health back for each monster challenged, at most `max` monsters
		B = {name = "Feeding Roar", description = "You recover 2% of your maximum health for each monster challenged (up to 10).",
			descriptionPt = "Voce recupera 2% da sua vida maxima por monstro provocado (ate 10).",
			feed = {percent = 2, max = 10}}
	}},
	{name = "Tremor Wave", key = "geomancer/tremor wave", level = 26, vocation = 19, glyphs = {
		-- epicenter (single target damage): the center line deals `bonus` times more (1.35 normally)
		A = {name = "Epicenter", description = "The center line of the wave deals 70% more damage (instead of 35%).",
			descriptionPt = "A linha do centro da onda causa 70% a mais de dano (antes 35%).",
			epicenter = {bonus = 1.7}},
		-- sluggish (control): every creature hit is slowed (0.3 = 30%) for `duration` ms
		B = {name = "Sluggish Wave", description = "Every creature hit is slowed by 30% for 3 seconds.",
			descriptionPt = "Toda criatura atingida fica 30% mais lenta por 3 segundos.",
			sluggish = {percent = 0.3, duration = 3000}}
	}},
	{name = "Fissure", key = "geomancer/fissure", level = 30, vocation = 19, glyphs = {
		-- festering (damage over time): the first hit on each creature keeps hurting for `percent`% of its damage, `ticks` times, every `interval` ms
		A = {name = "Festering Fissure", description = "The first hit on each creature keeps hurting for 25% of its damage, 3 more times, once a second.",
			descriptionPt = "O primeiro golpe em cada criatura continua ferindo com 25% do seu dano, mais 3 vezes, uma por segundo.",
			festering = {percent = 25, ticks = 3, interval = 1000}},
		-- deep (area): 6 or 7 walks of 10 tiles
		B = {name = "Deep Fissure", description = "The fissure opens 6 or 7 cracks (instead of 4 or 5) of 10 tiles each (instead of 7).",
			descriptionPt = "A fenda abre 6 ou 7 rachaduras (antes 4 ou 5) de 10 tiles cada (antes 7).",
			deep = {walks = {6, 7}, steps = 10}}
	}},
	{name = "Gem Resonance", key = "geomancer/gem resonance", level = 34, vocation = 19, glyphs = {
		-- amplify (buff): a bigger elemental amplification that lasts longer
		A = {name = "Amplified Resonance", description = "The elemental amplification is 40% (instead of 25%) and lasts 18 seconds (instead of 12).",
			descriptionPt = "A amplificacao elemental e de 40% (antes 25%) e dura 18 segundos (antes 12).",
			amplify = {amp = 40, duration = 18000}},
		-- soothing (sustain): more heals (one per second), each `heal` times bigger
		B = {name = "Soothing Resonance", description = "8 heals (instead of 5), each one 60% bigger.",
			descriptionPt = "8 curas (antes 5), cada uma 60% maior.",
			soothing = {ticks = 8, heal = 1.6}}
	}},
	{name = "Crystal Storm", key = "geomancer/crystal storm", level = 40, vocation = 19, glyphs = {
		-- shatter (area): the eruption of each crystal deals `damage` times more and reaches `blast` tiles
		A = {name = "Shattering Storm", description = "The eruption of each crystal deals 40% more damage and reaches 3 tiles (instead of 2).",
			descriptionPt = "A erupcao de cada cristal causa 40% a mais de dano e alcanca 3 tiles (antes 2).",
			shatter = {damage = 1.4, blast = 3}},
		-- bind (control): everyone within 1 tile of a crystal that rises is stunned for `ms`
		B = {name = "Binding Storm", description = "Everyone within 1 tile of a crystal that rises is stunned for 1 second.",
			descriptionPt = "Todos a ate 1 tile de um cristal que nasce ficam atordoados por 1 segundo.",
			bind = {ms = 1000}}
	}},
	{name = "Crystal Bulwark", key = "geomancer/crystal bulwark", level = 58, vocation = 19, glyphs = {
		-- fortified (defense): % less damage from every element
		A = {name = "Fortified Bulwark", description = "You take 35% less damage from every element (instead of 20%).",
			descriptionPt = "Voce recebe 35% menos dano de todo elemento (antes 20%).",
			fortified = {percent = 35}},
		-- explosive (area): the explosion of each crystal deals `damage` times more and reaches `radius` tiles
		B = {name = "Explosive Bulwark", description = "The explosion of each crystal deals 60% more damage and reaches 2 tiles (instead of 1).",
			descriptionPt = "A explosao de cada cristal causa 60% a mais de dano e alcanca 2 tiles (antes 1).",
			explosive = {damage = 1.6, radius = 2}}
	}},
	{name = "Seismic Slam", key = "geomancer/seismic slam", level = 62, vocation = 19, glyphs = {
		-- titanic (single target damage): the blow deals `damage` times more and the rooted bonus is `rooted` (1.3 normally)
		A = {name = "Titanic Slam", description = "The blow deals 35% more damage and 60% more (instead of 30%) to a rooted target.",
			descriptionPt = "O golpe causa 35% a mais de dano e 60% a mais (antes 30%) em um alvo preso.",
			titanic = {damage = 1.35, rooted = 1.6}},
		-- shockwave (area): the enemies next to the target take `damage` of the blow and are stunned for `stun` ms
		B = {name = "Shockwave Slam", description = "The enemies next to the target take 50% of the damage and are stunned for 1 second.",
			descriptionPt = "Os inimigos ao lado do alvo recebem 50% do dano e ficam atordoados por 1 segundo.",
			shockwave = {damage = 0.5, stun = 1000}}
	}},
	{name = "Titan's Resonance", key = "geomancer/titan resonance", level = 66, vocation = 19, glyphs = {
		-- storm (damage): the bolt reaches `bounces` enemies with `share` of the damage of the hit
		A = {name = "Storm of Stone", description = "The bolt reaches 4 enemies (instead of 2) and deals 50% of the damage of the hit (instead of 35%).",
			descriptionPt = "O raio atinge 4 inimigos (antes 2) e causa 50% do dano do golpe (antes 35%).",
			storm = {bounces = 4, share = 0.5}},
		-- ward (defense): more resistance to every element and every bolt heals you
		B = {name = "Healing Stone", description = "You take 10% less damage from every element and every bolt heals you for 2% of your maximum health.",
			descriptionPt = "Voce recebe 10% menos dano de todo elemento e cada raio cura 2% da sua vida maxima.",
			ward = {percent = 10, heal = 2}}
	}},
	{name = "Tectonic Fury", key = "geomancer/tectonic fury", level = 70, vocation = 19, glyphs = {
		-- cataclysm (damage): the rings deal `damage` times more and every ring sends `walks` random walks
		A = {name = "Cataclysm", description = "The rings deal 30% more damage and every ring sends 2 random walks (instead of 1).",
			descriptionPt = "Os aneis causam 30% a mais de dano e cada anel solta 2 random walks (antes 1).",
			cataclysm = {damage = 1.3, walks = 2}},
		-- gravity (control): every creature hit by a ring is slowed (0.4 = 40%) for `duration` ms
		B = {name = "Gravity Fury", description = "Every creature hit is slowed by 40% for 4 seconds.",
			descriptionPt = "Toda criatura atingida fica 40% mais lenta por 4 segundos.",
			gravity = {percent = 0.4, duration = 4000}}
	}},
	{name = "Stone Aura", key = "geomancer/stone aura", level = 48, vocation = 19, glyphs = {
		-- lean (efficiency): the mana cost per second is `percent`% smaller
		A = {name = "Lean Stone", description = "The aura costs 35% less mana per second.",
			descriptionPt = "A aura custa 35% menos mana por segundo.",
			lean = {percent = 35}},
		-- crushing (damage): the area does not grow with the stacks, every stack makes the hits `damage` times bigger instead (x stacks beyond the first)
		B = {name = "Crushing Stone", description = "The area no longer grows with each stack. Instead, every stack beyond the first makes the aura deal 35% more damage.",
			descriptionPt = "A area nao cresce mais a cada stack. Em vez disso, cada stack alem do primeiro faz a aura causar 35% a mais de dano.",
			crushing = {damage = 0.35}}
	}},
	-- Blood Mage (vocation 21; the Sanguinarch uses them too). Each spell has two glyphs with DIFFERENT purposes. Spell scripts: data/spells/scripts/bloodmage/*
	{name = "Blood Bolt", key = "bloodmage/blood bolt", level = 8, vocation = 21, glyphs = {
		-- leech: the bolt heals `percent`% of the damage instead of 25% (sustain)
		A = {name = "Hungry Bolt", description = "The bolt heals you for 45% of the damage it deals (instead of 25%).",
			descriptionPt = "O raio cura voce em 45% do dano que causa (em vez de 25%).",
			leech = {percent = 45}},
		-- bleed: stacks of Bleeding given by the bolt (damage over time)
		B = {name = "Rending Bolt", description = "The bolt also opens a wound: 1 stack of Bleeding on the target.",
			descriptionPt = "O raio tambem abre uma ferida: 1 stack de Sangramento no alvo.",
			bleed = {stacks = 1}}
	}},
	{name = "Hemorrhage", key = "bloodmage/hemorrhage", level = 14, vocation = 21, glyphs = {
		-- stacks: stacks of Bleeding given instead of 1 (damage over time)
		A = {name = "Deep Wound", description = "The wound gives 2 stacks of Bleeding instead of 1.",
			descriptionPt = "A ferida da 2 stacks de Sangramento em vez de 1.",
			stacks = 2},
		-- mark: the monster takes `percent`% more physical damage for `duration` ms (vulnerability)
		B = {name = "Crimson Mark", description = "The monster takes 12% more physical damage for 8 seconds.",
			descriptionPt = "O monstro recebe 12% a mais de dano fisico por 8 segundos.",
			mark = {percent = 12, duration = 8000}}
	}},
	{name = "Blood Lance", key = "bloodmage/blood lance", level = 22, vocation = 21, glyphs = {
		-- long: 7 sqm instead of 5 (reach)
		A = {name = "Long Lance", description = "The lance is 7 sqm long instead of 5.",
			descriptionPt = "A lanca tem 7 sqm em vez de 5.",
			long = true},
		-- siphon: you heal `percent`% of your max health for each enemy hit, up to `targets` enemies (sustain)
		B = {name = "Siphon Lance", description = "You heal 4% of your maximum health for each enemy hit (up to 3 enemies).",
			descriptionPt = "Voce cura 4% da sua vida maxima por inimigo atingido (ate 3 inimigos).",
			siphon = {percent = 4, targets = 3}}
	}},
	{name = "Crimson Pact", key = "bloodmage/crimson pact", level = 26, vocation = 21, glyphs = {
		-- haste: +20% speed for the duration of the pact (mobility)
		A = {name = "Pact of Swiftness", description = "You also get +20% speed while the pact lasts.",
			descriptionPt = "Voce tambem ganha +20% de velocidade enquanto o pacto durar.",
			haste = {factor = 0.2}},
		-- ward: percent less damage from every element for the duration (defense), buff "Pact Ward" (subId 8953)
		B = {name = "Pact of Warding", description = "You also take 10% less damage from every element while the pact lasts.",
			descriptionPt = "Voce tambem recebe 10% menos dano de todo elemento enquanto o pacto durar.",
			ward = {percent = 10}}
	}},
	{name = "Sanguine Burst", key = "bloodmage/sanguine burst", level = 30, vocation = 21, glyphs = {
		-- wide: 5x5 instead of 3x3 (area)
		A = {name = "Wide Burst", description = "The explosion is 5x5 instead of 3x3.",
			descriptionPt = "A explosao e 5x5 em vez de 3x3.",
			wide = true},
		-- pools: puddles left (instead of 1 to 3) and Satiety gained at once (resource)
		B = {name = "Pooling Burst", description = "Leaves 4 blood puddles (instead of 1 to 3) and gives 3 points of Satiety.",
			descriptionPt = "Deixa 4 pocas de sangue (em vez de 1 a 3) e da 3 pontos de Saciedade.",
			pools = {count = 4, satiety = 3}}
	}},
	{name = "Sanguine Shield", key = "bloodmage/sanguine shield", level = 34, vocation = 21, glyphs = {
		-- guard: damage reduction of the shield (mitigation)
		A = {name = "Scarlet Aegis", description = "The shield reduces damage by 30% instead of 20%.",
			descriptionPt = "O escudo reduz o dano em 30% em vez de 20%.",
			guard = {percent = 30}},
		-- mend: you heal this % of your max health over the duration (recovery)
		B = {name = "Mending Aegis", description = "You also heal 12% of your maximum health over the 8 seconds of the shield.",
			descriptionPt = "Voce tambem cura 12% da sua vida maxima ao longo dos 8 segundos do escudo.",
			mend = {percent = 12}}
	}},
	{name = "Bloodletting", key = "bloodmage/bloodletting", level = 42, vocation = 21, glyphs = {
		-- slow: speed taken from the target (control)
		A = {name = "Crippling Letting", description = "The target is 25% slower (instead of 10%).",
			descriptionPt = "O alvo fica 25% mais lento (em vez de 10%).",
			slow = {percent = 0.25}},
		-- weak: extra physical damage taken by the monster (vulnerability)
		B = {name = "Open Veins", description = "The monster takes 18% more physical damage (instead of 8%).",
			descriptionPt = "O monstro recebe 18% a mais de dano fisico (em vez de 8%).",
			weak = {percent = 18}}
	}},
	{name = "Blood Wave", key = "bloodmage/blood wave", level = 46, vocation = 21, glyphs = {
		-- wide: bigger wave (area)
		A = {name = "Great Blood Wave", description = "A bigger wave: 1 more sqm of range and 2 more sqm of width at the far end.",
			descriptionPt = "Uma onda maior: 1 sqm a mais de alcance e 2 sqm a mais de largura na ponta.",
			wide = true},
		-- pools: puddles left under the enemies hit (resource)
		B = {name = "Pooling Wave", description = "Leaves up to 6 blood puddles under the enemies hit (instead of 2).",
			descriptionPt = "Deixa ate 6 pocas de sangue sob os inimigos atingidos (em vez de 2).",
			pools = {count = 6}}
	}},
	{name = "Blood Feast", key = "bloodmage/blood feast", level = 55, vocation = 21, glyphs = {
		-- reach: extra sqm of range (reach)
		A = {name = "Far Feast", description = "The feast reaches 2 more sqm.",
			descriptionPt = "O banquete alcanca 2 sqm a mais.",
			reach = {radius = 2}},
		-- sated: the puddles are worth more Satiety (resource)
		B = {name = "Sating Feast", description = "Every puddle is worth 50% more Satiety.",
			descriptionPt = "Cada poca vale 50% a mais de Saciedade.",
			sated = {multiplier = 1.5}}
	}},
	{name = "Blood Rain", key = "bloodmage/blood rain", level = 60, vocation = 21, glyphs = {
		-- light: how much slower you are while it rains (mobility)
		A = {name = "Heavy Rain", description = "You are only 10% slower while it rains (instead of 30%).",
			descriptionPt = "Voce fica apenas 10% mais lento durante a chuva (em vez de 30%).",
			light = {percent = 0.1}},
		-- pools: chance (%) that each drop leaves a puddle where it lands (resource)
		B = {name = "Rain of Pools", description = "40% of the drops leave a blood puddle where they land (instead of 20%).",
			descriptionPt = "40% das gotas deixam uma poca de sangue onde caem (em vez de 20%).",
			pools = {chance = 40}}
	}},
	{name = "Last Rite", key = "bloodmage/last rite", level = 100, vocation = 21, glyphs = {
		-- damage: multiplier of the damage (damage)
		A = {name = "Merciless Rite", description = "+25% damage.",
			descriptionPt = "+25% de dano.",
			damage = 1.25},
		-- heal: % of the max health recovered (recovery)
		B = {name = "Rite of Renewal", description = "You heal 30% of your maximum health instead of 15%.",
			descriptionPt = "Voce cura 30% da sua vida maxima em vez de 15%.",
			heal = {percent = 30}}
	}},
	-- --- Dragon Knight (vocation 23; the Dragon Sovereign uses them too). Each spell has two glyphs with DIFFERENT purposes. Spell scripts: data/spells/scripts/dragonknight/*. They work with any bond (and without one) ---
	{name = "Draconic Strike", key = "dragonknight/draconic strike", level = 8, vocation = 23, glyphs = {
		-- execute: more damage against wounded targets (damage)
		A = {name = "Wyrm's Fang", description = "+20% damage; against a target below 30% health, +40% damage.",
			descriptionPt = "+20% de dano; contra um alvo abaixo de 30% de vida, +40% de dano.",
			fang = {damage = 1.2, execute = {percent = 30, damage = 1.4}}},
		-- sustain and resource
		B = {name = "Hungry Maw", description = "You heal 6% of the damage as a heal over 3s and gain +3 fury.",
			descriptionPt = "Voce cura 6% do dano ao longo de 3s e ganha +3 de furia.",
			maw = {leech = 6, fury = 3}}
	}},
	{name = "Dragon Mend", key = "dragonknight/dragon mend", level = 8, vocation = 23, glyphs = {
		-- speed of the heal
		A = {name = "Swift Scales", description = "The heal comes in 4 ticks instead of 6 (the same total, in 4s).",
			descriptionPt = "A cura vem em 4 ticks em vez de 6 (o mesmo total, em 4s).",
			swift = {ticks = 4}},
		-- defense
		B = {name = "Thick Scales", description = "While the heal lasts you take 10% less physical damage.",
			descriptionPt = "Enquanto a cura dura voce recebe 10% menos dano fisico.",
			guard = {physical = 10}}
	}},
	{name = "Wyrm Cleave", key = "dragonknight/wyrm cleave", level = 12, vocation = 23, glyphs = {
		-- area
		A = {name = "Wide Swing", description = "The sweep reaches 2 sqm in front of you (a wider arc).",
			descriptionPt = "O golpe alcanca 2 sqm a frente (um arco maior).",
			wide = {radius = 2}},
		-- status
		B = {name = "Rending Edge", description = "Your target gets one extra stack of the status of the bond.",
			descriptionPt = "Seu alvo recebe 1 stack extra do status do vinculo.",
			rend = {stacks = 1}}
	}},
	{name = "Scale Bash", key = "dragonknight/scale bash", level = 14, vocation = 23, glyphs = {
		-- damage
		A = {name = "Tower Bash", description = "The defense of the shield counts double in the damage.",
			descriptionPt = "A defesa do escudo conta o dobro no dano.",
			tower = {shield = 2}},
		-- defense
		B = {name = "Shield Wall", description = "After the blow you take 25% less damage from every element for 4s.",
			descriptionPt = "Depois do golpe voce recebe 25% menos dano de todos os elementos por 4s.",
			wall = {percent = 25, duration = 4000}}
	}},
	{name = "Tail Sweep", key = "dragonknight/tail sweep", level = 18, vocation = 23, glyphs = {
		-- area
		A = {name = "Whiplash", description = "The spin hits everyone within 2 sqm (5x5).",
			descriptionPt = "O giro acerta todos em ate 2 sqm (5x5).",
			whip = {radius = 2}},
		-- control
		B = {name = "Coiling Tail", description = "The enemies hit are 40% slower for 3s.",
			descriptionPt = "Os inimigos atingidos ficam 40% mais lentos por 3s.",
			coil = {slow = 0.4, duration = 3000}}
	}},
	{name = "Draconic Charge", key = "dragonknight/draconic charge", level = 22, vocation = 23, glyphs = {
		-- range
		A = {name = "Long Leap", description = "The leap reaches 6 sqm (instead of 5) and the landing deals 15% more damage.",
			descriptionPt = "O salto alcanca 6 sqm (em vez de 5) e o pouso causa 15% a mais de dano.",
			leap = {range = 6, damage = 1.15}},
		-- defense and resource
		B = {name = "Landing Guard", description = "On landing you take 20% less damage from every element for 3s and gain 5 fury.",
			descriptionPt = "Ao pousar voce recebe 20% menos dano de todos os elementos por 3s e ganha 5 de furia.",
			guard = {percent = 20, duration = 3000, fury = 5}}
	}},
	{name = "Dragon Breath", key = "dragonknight/dragon breath", level = 26, vocation = 23, glyphs = {
		-- reach and damage
		A = {name = "Deep Breath", description = "The breath reaches 1 sqm farther and deals 15% more damage.",
			descriptionPt = "O sopro alcanca 1 sqm a mais e causa 15% a mais de dano.",
			deep = {reach = 1, damage = 1.15}},
		-- status
		B = {name = "Lingering Breath", description = "Everyone hit gets one extra stack of the status of the bond.",
			descriptionPt = "Todos os atingidos recebem 1 stack extra do status do vinculo.",
			linger = {stacks = 1}}
	}},
	{name = "Roar", key = "dragonknight/roar", level = 30, vocation = 23, glyphs = {
		-- area
		A = {name = "Tyrant's Roar", description = "The roar reaches 3 sqm around you (7x7).",
			descriptionPt = "O rugido alcanca 3 sqm ao seu redor (7x7).",
			tyrant = {radius = 3}},
		-- personal buff
		B = {name = "Battle Cry", description = "The roar gives you +10% damage for 8s.",
			descriptionPt = "O rugido da a voce +10% de dano por 8s.",
			cry = {percent = 10, duration = 8000}}
	}},
	{name = "Greater Dragon Mend", key = "dragonknight/greater dragon mend", level = 34, vocation = 23, glyphs = {
		-- potency
		A = {name = "Dragon's Blood", description = "The heal is 20% bigger.",
			descriptionPt = "A cura e 20% maior.",
			blood = {heal = 1.2}},
		-- utility
		B = {name = "Purifying Flame", description = "The first tick cleans the harmful conditions and you are immune to paralysis for 4s.",
			descriptionPt = "O primeiro tick limpa as condicoes nocivas e voce fica imune a paralisia por 4s.",
			purify = {immune = 4000}}
	}},
	{name = "Dragon Scales", key = "dragonknight/dragon scales", level = 38, vocation = 23, glyphs = {
		-- reflected damage
		A = {name = "Spiked Scales", description = "The reflected damage is 35% (instead of 20%).",
			descriptionPt = "O dano refletido e 35% (em vez de 20%).",
			spiked = {reflect = 35}},
		-- duration
		B = {name = "Enduring Scales", description = "The scales last 15s instead of 10s.",
			descriptionPt = "As escamas duram 15s em vez de 10s.",
			enduring = {duration = 15000}}
	}},
	{name = "Dragonrage", key = "dragonknight/dragonrage", level = 44, vocation = 23, glyphs = {
		-- damage
		A = {name = "Furious Rage", description = "The bonus damage is +30% (instead of +20%).",
			descriptionPt = "O bonus de dano e +30% (em vez de +20%).",
			furious = {amplify = 30}},
		-- resource
		B = {name = "Burning Rage", description = "The fury gained is doubled while it lasts (instead of +50%).",
			descriptionPt = "A furia ganha e dobrada enquanto durar (em vez de +50%).",
			burning = {fury = 2}}
	}},
	{name = "Dragon Hide", key = "dragonknight/dragon hide", level = 50, vocation = 23, glyphs = {
		-- mitigation
		A = {name = "Thick Hide", description = "It stores 50% of the damage taken (instead of 35%).",
			descriptionPt = "Guarda 50% do dano recebido (em vez de 35%).",
			thick = {stored = 50}},
		-- speed of the heal
		B = {name = "Quick Recovery", description = "The stored damage comes back in 4 ticks instead of 8.",
			descriptionPt = "O dano guardado volta em 4 ticks em vez de 8.",
			quick = {ticks = 4}}
	}},
	{name = "Wing Gust", key = "dragonknight/wing gust", level = 50, vocation = 23, glyphs = {
		-- area and control
		A = {name = "Hurricane Wings", description = "The gust reaches 3 sqm (7x7) and pushes 3 sqm.",
			descriptionPt = "A rajada alcanca 3 sqm (7x7) e empurra 3 sqm.",
			hurricane = {radius = 3, push = 3}},
		-- damage and resource
		B = {name = "Draconic Gale", description = "The gust deals 30% more damage and gives you 8 fury.",
			descriptionPt = "A rajada causa 30% a mais de dano e da 8 de furia.",
			gale = {damage = 1.3, fury = 8}}
	}},
	{name = "Wyrmfang Finisher", key = "dragonknight/wyrmfang finisher", level = 55, vocation = 23, glyphs = {
		-- damage
		A = {name = "Heart Piercer", description = "+35% damage.",
			descriptionPt = "+35% de dano.",
			heart = {damage = 1.35}},
		-- cost
		B = {name = "Soulfang", description = "It costs 35 fury instead of 50.",
			descriptionPt = "Custa 35 de furia em vez de 50.",
			soulfang = {cost = 35}}
	}},
	{name = "Draconic Cataclysm", key = "dragonknight/draconic cataclysm", level = 60, vocation = 23, glyphs = {
		-- duration
		A = {name = "Endless Storm", description = "6 pulses instead of 4.",
			descriptionPt = "6 pulsos em vez de 4.",
			storm = {ticks = 6}},
		-- damage
		B = {name = "Dragon's Wrath", description = "The pulses deal 45% more damage.",
			descriptionPt = "Os pulsos causam 45% a mais de dano.",
			wrath = {damage = 1.45}}
	}},
	-- --- Hydromancer (vocation 25; the Tidecaller uses them too). Each spell has two glyphs with DIFFERENT purposes. Spell scripts: data/spells/scripts/hydromancer/* ---
	{name = "Tidal Lash", key = "hydromancer/tidal lash", level = 8, vocation = 25, glyphs = {
		-- damage and stacks
		A = {name = "Riptide Lash", description = "+25% damage; against a target that already has 2 or more stacks of Drowning, +1 extra stack.",
			descriptionPt = "+25% de dano; contra um alvo que ja tem 2 ou mais cargas de afogamento, +1 carga extra.",
			lash = {damage = 1.25, from = 2, extra = 1}},
		-- resource
		B = {name = "Mana Tide", description = "Half of the mana of the spell comes back.",
			descriptionPt = "Metade da mana da magia volta.",
			tide = {percent = 50}}
	}},
	{name = "Soothing Tide", key = "hydromancer/soothing tide", level = 8, vocation = 25, glyphs = {
		-- emergency
		A = {name = "Lifeline", description = "+30% heal on a target below 50% health.",
			descriptionPt = "+30% de cura em um alvo abaixo de 50% de vida.",
			lifeline = {percent = 50, heal = 1.3}},
		-- support
		B = {name = "Shared Tide", description = "When you heal an ally, you also heal yourself for 50% of it.",
			descriptionPt = "Quando voce cura um aliado, tambem cura a si mesmo em 50% do valor.",
			shared = {self = 0.5}}
	}},
	{name = "Tidal Shove", key = "hydromancer/tidal shove", level = 10, vocation = 25, glyphs = {
		-- distance
		A = {name = "Strong Tide", description = "The wave pushes 4 sqm instead of 3.",
			descriptionPt = "A onda empurra 4 sqm em vez de 3.",
			strong = {sqm = 4}},
		-- area
		B = {name = "Splash Wave", description = "The enemies next to the target are pushed 1 sqm away from you too.",
			descriptionPt = "Os inimigos ao lado do alvo tambem sao empurrados 1 sqm para longe de voce.",
			splash = {sqm = 1}}
	}},
	{name = "Drag Down", key = "hydromancer/drag down", level = 15, vocation = 25, glyphs = {
		-- control
		A = {name = "Heavy Drag", description = "The target dragged is slowed by 30% for 3s.",
			descriptionPt = "O alvo puxado fica 30% mais lento por 3s.",
			heavy = {slow = 0.3, ms = 3000}},
		-- reach
		B = {name = "Long Current", description = "The range goes from 6 to 8 sqm.",
			descriptionPt = "O alcance vai de 6 para 8 sqm.",
			long = {range = 8, sqm = 7}}
	}},
	{name = "Undertow Wave", key = "hydromancer/undertow wave", level = 20, vocation = 25, glyphs = {
		-- area
		A = {name = "Deep Current", description = "The cone reaches 6 sqm instead of 4.",
			descriptionPt = "O cone alcanca 6 sqm em vez de 4.",
			deep = {length = 6}},
		-- stacks
		B = {name = "Double Drown", description = "Each enemy gets 2 stacks of Drowning instead of 1.",
			descriptionPt = "Cada inimigo recebe 2 cargas de afogamento em vez de 1.",
			double = {stacks = 2}}
	}},
	{name = "Ebb and Flow", key = "hydromancer/ebb and flow", level = 25, vocation = 25, glyphs = {
		-- support
		A = {name = "Rising Tide", description = "The ally you swap with is hasted for 3s.",
			descriptionPt = "O aliado com quem voce troca de lugar ganha haste por 3s.",
			rising = {ms = 3000}},
		-- control
		B = {name = "Undertow Snare", description = "The enemy you swap with is slowed by 30% for 3s.",
			descriptionPt = "O inimigo com quem voce troca de lugar fica 30% mais lento por 3s.",
			snare = {slow = 0.3, ms = 3000}}
	}},
	{name = "Crashing Surge", key = "hydromancer/crashing surge", level = 28, vocation = 25, glyphs = {
		-- control
		A = {name = "Mighty Surge", description = "The enemies are pushed 3 sqm instead of 2.",
			descriptionPt = "Os inimigos sao empurrados 3 sqm em vez de 2.",
			mighty = {push = 3}},
		-- reach
		B = {name = "Long Surge", description = "The wave runs 8 sqm instead of 6.",
			descriptionPt = "A onda corre 8 sqm em vez de 6.",
			long = {length = 8}}
	}},
	{name = "Silencing Brine", key = "hydromancer/silencing brine", level = 30, vocation = 25, glyphs = {
		-- duration
		A = {name = "Lingering Brine", description = "The exhaust or the slow lasts 2s longer.",
			descriptionPt = "O exhaust ou a lentidao dura 2s a mais.",
			linger = {ms = 2000}},
		-- reach of the exhaust
		B = {name = "Deep Brine", description = "Exhausts all the spell groups of a player; a monster is slowed by 70% instead of 50%.",
			descriptionPt = "Exausta todos os grupos de magia de um jogador; um monstro fica 70% mais lento em vez de 50%.",
			deep = {slow = 0.7}}
	}},
	{name = "Riptide Burst", key = "hydromancer/riptide burst", level = 35, vocation = 25, glyphs = {
		-- area
		A = {name = "Wide Burst", description = "The burst covers 5x5 around the target instead of 3x3.",
			descriptionPt = "A explosao cobre 5x5 ao redor do alvo em vez de 3x3.",
			wide = {radius = 2}},
		-- damage with stacks
		B = {name = "Heavy Burst", description = "+40% damage for each stack of Drowning instead of +25%.",
			descriptionPt = "+40% de dano por carga de afogamento em vez de +25%.",
			heavy = {perStack = 0.4}}
	}},
	{name = "Healing Rain", key = "hydromancer/healing rain", level = 38, vocation = 25, glyphs = {
		-- area
		A = {name = "Great Rain", description = "The rain reaches 6 sqm instead of 4.",
			descriptionPt = "A chuva alcanca 6 sqm em vez de 4.",
			great = {radius = 6}},
		-- sustain
		B = {name = "Gentle Rain", description = "The heal comes in 3 ticks (the same total) and the healed take 10% less drown damage for 4s.",
			descriptionPt = "A cura vem em 3 ticks (o mesmo total) e os curados recebem 10% menos dano drown por 4s.",
			gentle = {ticks = 3, absorb = 10, duration = 4000}}
	}},
	{name = "Current Rush", key = "hydromancer/current rush", level = 40, vocation = 25, glyphs = {
		-- speed
		A = {name = "Long Haste", description = "The haste lasts 5s instead of 3s.",
			descriptionPt = "A haste dura 5s em vez de 3s.",
			haste = {ms = 5000}},
		-- support
		B = {name = "Healing Wake", description = "You leave a wake where you were: for 4s it heals the allies within 1 sqm of it.",
			descriptionPt = "Voce deixa uma esteira onde estava: por 4s ela cura os aliados a ate 1 sqm.",
			wake = {ticks = 4, radius = 1, heal = {0.3, 0.5}}}
	}},
	{name = "Maelstrom", key = "hydromancer/maelstrom", level = 45, vocation = 25, glyphs = {
		-- duration
		A = {name = "Long Vortex", description = "The whirlpool lasts 6s instead of 4s.",
			descriptionPt = "O redemoinho dura 6s em vez de 4s.",
			long = {ticks = 6}},
		-- control
		B = {name = "Crushing Vortex", description = "It pulls the enemies 2 sqm per second instead of 1.",
			descriptionPt = "Puxa os inimigos 2 sqm por segundo em vez de 1.",
			crush = {sqm = 2}}
	}},
	{name = "Waterlogged", key = "hydromancer/waterlogged", level = 50, vocation = 25, glyphs = {
		-- area
		A = {name = "Vast Flood", description = "The wave reaches 5 sqm instead of 3.",
			descriptionPt = "A onda alcanca 5 sqm em vez de 3.",
			vast = {radius = 5}},
		-- support
		B = {name = "Cleansing Flood", description = "It also cleanses you and the allies within 3 sqm of every harmful condition.",
			descriptionPt = "Tambem limpa voce e os aliados a ate 3 sqm de toda condicao ruim.",
			cleanse = {radius = 3}}
	}},
	{name = "Tide Veil", key = "hydromancer/tide veil", level = 55, vocation = 25, glyphs = {
		-- protection
		A = {name = "Deep Veil", description = "The veil blocks 25% instead of 15%.",
			descriptionPt = "O veu bloqueia 25% em vez de 15%.",
			deep = {percent = 25}},
		-- cleanse
		B = {name = "Purifying Veil", description = "Casting it also cleanses you and the allies of every harmful condition.",
			descriptionPt = "Lancar a magia tambem limpa voce e os aliados de toda condicao ruim.",
			purify = {}}
	}},
	{name = "Abyssal Torrent", key = "hydromancer/abyssal torrent", level = 60, vocation = 25, glyphs = {
		-- damage
		A = {name = "Crushing Depths", description = "+35% damage.",
			descriptionPt = "+35% de dano.",
			crush = {damage = 1.35}},
		-- stacks
		B = {name = "Lingering Depths", description = "Half of the stacks of Drowning stay on the enemy.",
			descriptionPt = "Metade das cargas de afogamento permanece no inimigo.",
			linger = {keep = 0.5}}
	}},
	-- --- paladin rework (vocation = 3, Royal Paladin included). Names and numbers are provisional (designed by Claude, not by the owner) ---
	{name = "Radiant Strike", key = "paladin/radiant strike", level = 8, vocation = 3, glyphs = {
		-- damage = multiplier of EACH hit: 2 hits of 1.3 / 2 = 130% of the original in total
		A = {name = "Twin Radiance", description = "Strikes twice, 0.25 seconds apart, for a total of 130% of the original damage (1 Fervor per hit).",
			descriptionPt = "Golpeia duas vezes, com 0,25 segundo de intervalo, num total de 130% do dano original (1 de Fervor por golpe).",
			damage = 1.3 / 2, multi = {hits = 2, interval = 250}},
		B = {name = "Branding Light", description = "Lowers the holy resistance of the monster by 10% for 8 seconds.",
			descriptionPt = "Reduz em 10% a resistencia a sagrado do monstro por 8 segundos.",
			resist = {percent = 10, duration = 8000}}
	}},
	{name = "Sacred Weapon", key = "paladin/sacred weapon", level = 12, vocation = 3, glyphs = {
		A = {name = "Blazing Blessing", description = "The blessing gives +10% more holy damage on hit (25% instead of 15%).",
			descriptionPt = "A bencao da +10% de dano sagrado no golpe (25% em vez de 15%).",
			bonus = 10},
		B = {name = "Shared Blessing", description = "The party within 3 sqm gets a lighter blessing (+7% holy damage on hit) for the same time.",
			descriptionPt = "A party a ate 3 sqm recebe uma bencao mais leve (+7% de dano sagrado no golpe) pelo mesmo tempo.",
			share = {radius = 3, percent = 7}}
	}},
	{name = "Shield of Dawn", key = "paladin/shield of dawn", level = 30, vocation = 3, glyphs = {
		A = {name = "Lasting Dawn", description = "The shield lasts 9 seconds instead of 6.",
			descriptionPt = "O escudo dura 9 segundos em vez de 6.",
			lasting = {duration = 9000}},
		B = {name = "Dawn's Zeal", description = "Gives 2 more Fervor (3 in total).",
			descriptionPt = "Da mais 2 de Fervor (3 no total).",
			fervor = 2}
	}},
	{name = "Aura of Devotion", key = "paladin/aura of devotion", level = 60, vocation = 3, glyphs = {
		A = {name = "Wide Devotion", description = "The aura reaches 7 sqm instead of 4.",
			descriptionPt = "A aura alcanca 7 sqm em vez de 4.",
			radius = 7},
		B = {name = "Vengeful Aura", description = "The allies in the aura also get +10% critical chance for 12 seconds.",
			descriptionPt = "Os aliados na aura tambem recebem +10% de chance de critico por 12 segundos.",
			critical = 10}
	}},
	{name = "Wrath of Heaven", key = "paladin/wrath of heaven", level = 75, vocation = 3, glyphs = {
		-- echo: a second fall of light on the same area `delay` ms later, with `percent`% of the damage
		A = {name = "Judgment Rain", description = "A second fall of light hits the same area 1 second later, for 50% of the damage.",
			descriptionPt = "Uma segunda queda de luz atinge a mesma area 1 segundo depois, com 50% do dano.",
			echo = {delay = 1000, percent = 50}},
		B = {name = "Smiting Light", description = "Monsters hit lose 12% holy resistance for 8 seconds (before the hit).",
			descriptionPt = "Monstros atingidos perdem 12% de resistencia a sagrado por 8 segundos (antes do golpe).",
			resist = {percent = 12, duration = 8000}}
	}},
	{name = "Avenging Wrath", key = "paladin/avenging wrath", level = 85, vocation = 3, glyphs = {
		A = {name = "Prolonged Wrath", description = "The wrath lasts 18 seconds instead of 12.",
			descriptionPt = "A furia dura 18 segundos em vez de 12.",
			lasting = {duration = 18000}},
		B = {name = "Healing Wrath", description = "Casting it also heals you for 15% of your maximum health.",
			descriptionPt = "Lancar a magia tambem cura voce em 15% da vida maxima.",
			heal = {percent = 15}}
	}},
	{name = "Divine Bulwark", key = "paladin/divine bulwark", level = 90, vocation = 3, glyphs = {
		A = {name = "Lasting Bulwark", description = "The bulwark lasts 8 seconds instead of 5.",
			descriptionPt = "O baluarte dura 8 segundos em vez de 5.",
			lasting = {duration = 8000}},
		-- retaliate: when the bulwark ends, holy light bursts around you (radius `radius`) for power * min to power * max
		B = {name = "Retaliating Bulwark", description = "When the bulwark ends, a burst of holy light hits every enemy within 2 sqm of you.",
			descriptionPt = "Quando o baluarte termina, uma explosao de luz sagrada atinge todo inimigo a ate 2 sqm de voce.",
			retaliate = {radius = 2, min = 1.5, max = 2.2}}
	}},
	-- --- Monk (vocation 27; the Grandmaster uses them too). Each spell has two glyphs with DIFFERENT purposes. Spell scripts: data/spells/scripts/monk/* ---
	{name = "Jab", key = "monk/jab", level = 8, vocation = 27, glyphs = {
		A = {name = "Rapid Jab", description = "20% chance of a second punch right after, for 60% of the damage.",
			descriptionPt = "20% de chance de um segundo soco logo em seguida, com 60% do dano.",
			rapid = {chance = 20, mult = 0.6}},
		B = {name = "Steady Breath", description = "Half of the mana of the spell comes back.",
			descriptionPt = "Metade da mana da magia volta.",
			breath = {percent = 50}}
	}},
	{name = "Cross", key = "monk/cross", level = 12, vocation = 27, glyphs = {
		A = {name = "Piercing Cross", description = "The punch goes through: the enemy right behind the target takes 60% of the damage.",
			descriptionPt = "O soco atravessa: o inimigo logo atras do alvo leva 60% do dano.",
			through = {mult = 0.6}},
		B = {name = "Dizzying Cross", description = "The target is slowed by 30% for 3 seconds (not bosses).",
			descriptionPt = "O alvo fica 30% mais lento por 3 segundos (nao vale para bosses).",
			dizzy = {percent = 30, duration = 3000}}
	}},
	{name = "Rising Uppercut", key = "monk/rising uppercut", level = 18, vocation = 27, glyphs = {
		A = {name = "Skyward", description = "+50% damage against a target below 40% of its health.",
			descriptionPt = "+50% de dano contra um alvo abaixo de 40% da vida.",
			skyward = {below = 40, mult = 1.5}},
		B = {name = "Juggle", description = "The target is stunned (80% slower) for 1.5 seconds (not bosses).",
			descriptionPt = "O alvo fica atordoado (80% mais lento) por 1,5 segundo (nao vale para bosses).",
			juggle = {percent = 80, duration = 1500}}
	}},
	{name = "Palm Wave", key = "monk/palm wave", level = 22, vocation = 27, glyphs = {
		A = {name = "Thunder Palm", description = "+25% damage and every enemy hit is pushed 1 sqm (not bosses).",
			descriptionPt = "+25% de dano e todo inimigo atingido e empurrado 1 sqm (nao vale para bosses).",
			thunder = {damage = 1.25}},
		B = {name = "Wide Palm", description = "The wave is 5 sqm wide.",
			descriptionPt = "A onda tem 5 sqm de largura.",
			wide = true}
	}},
	{name = "Whirling Kick", key = "monk/whirling kick", level = 28, vocation = 27, glyphs = {
		A = {name = "Spinning Wind", description = "The kick reaches 2 sqm around you instead of 1.",
			descriptionPt = "O chute alcanca 2 sqm ao seu redor em vez de 1.",
			wind = {radius = 2}},
		B = {name = "Hurricane Kick", description = "3 kicks, 0.3 seconds apart, each for 50% of the damage.",
			descriptionPt = "3 chutes, com 0,3 segundo de intervalo, cada um com 50% do dano.",
			hurricane = {hits = 3, mult = 0.5, interval = 300}}
	}},
	{name = "Pressure Point", key = "monk/pressure point", level = 32, vocation = 27, glyphs = {
		A = {name = "Deep Point", description = "The target takes 20% more physical damage for 10 seconds (instead of 15% for 6).",
			descriptionPt = "O alvo recebe 20% a mais de dano fisico por 10 segundos (em vez de 15% por 6).",
			deep = {percent = 20, duration = 10000}},
		B = {name = "Nerve Strike", description = "The target is also slowed by 40% for 4 seconds (not bosses).",
			descriptionPt = "O alvo tambem fica 40% mais lento por 4 segundos (nao vale para bosses).",
			nerve = {percent = 40, duration = 4000}}
	}},
	{name = "Meditation", key = "monk/meditation", level = 14, vocation = 27, glyphs = {
		A = {name = "Deep Breath", description = "+40% healing.",
			descriptionPt = "+40% de cura.",
			deep = {heal = 1.4}},
		B = {name = "Still Mind", description = "Also gives back 5% of your maximum mana and removes harmful conditions.",
			descriptionPt = "Tambem devolve 5% da sua mana maxima e remove condicoes ruins.",
			still = {mana = 5, cleanse = true}}
	}},
	{name = "Flying Step", key = "monk/flying step", level = 20, vocation = 27, glyphs = {
		A = {name = "Long Stride", description = "The step reaches 7 sqm instead of 5.",
			descriptionPt = "O salto alcanca 7 sqm em vez de 5.",
			stride = {range = 7}},
		B = {name = "Swift Landing", description = "Haste for 3 seconds after landing.",
			descriptionPt = "Haste por 3 segundos ao aterrissar.",
			swift = {duration = 3000}}
	}},
	{name = "Inner Focus", key = "monk/inner focus", level = 36, vocation = 27, glyphs = {
		A = {name = "Lasting Focus", description = "The focus lasts 18 seconds instead of 12.",
			descriptionPt = "O foco dura 18 segundos em vez de 12.",
			lasting = {duration = 18000}},
		B = {name = "Ki Surge", description = "You start with 4 Combo points instead of 2.",
			descriptionPt = "Voce comeca com 4 pontos de Combo em vez de 2.",
			surge = {points = 4}}
	}},
	{name = "Dragon Fist", key = "monk/dragon fist", level = 40, vocation = 27, glyphs = {
		A = {name = "Roaring Fist", description = "The punch also hits the enemy right behind the target for 50% of the damage.",
			descriptionPt = "O soco tambem atinge o inimigo logo atras do alvo com 50% do dano.",
			roar = {mult = 0.5}},
		B = {name = "Final Blow", description = "+50% damage against a target below 30% of its health.",
			descriptionPt = "+50% de dano contra um alvo abaixo de 30% da vida.",
			final = {below = 30, mult = 1.5}}
	}},
	{name = "Hundred Fists", key = "monk/hundred fists", level = 55, vocation = 27, glyphs = {
		A = {name = "Endless Flurry", description = "9 punches instead of 6, in the same time.",
			descriptionPt = "9 socos em vez de 6, no mesmo tempo.",
			endless = {hits = 9}},
		B = {name = "Iron Rain", description = "The flurry reaches 2 sqm around you instead of 1.",
			descriptionPt = "A saraivada alcanca 2 sqm ao seu redor em vez de 1.",
			rain = {radius = 2}}
	}},
	-- --- Bard (vocation 29; the Maestro uses them too). The songs and the Requiem have no glyphs. Spell scripts: data/spells/scripts/bard/* ---
	{name = "Discordant Note", key = "bard/discordant note", level = 8, vocation = 29, glyphs = {
		A = {name = "Piercing Note", description = "30% chance that the note also hits another enemy within 2 sqm of the target, for 50% of the damage.",
			descriptionPt = "30% de chance de a nota tambem atingir outro inimigo a ate 2 sqm do alvo, com 50% do dano.",
			pierce = {chance = 30, mult = 0.5}},
		B = {name = "Tempo Note", description = "With a song playing, the note gives 2 points of Tempo instead of 1.",
			descriptionPt = "Com uma cancao tocando, a nota da 2 pontos de Tempo em vez de 1.",
			tempo = {points = 2}}
	}},
	{name = "Resonance", key = "bard/resonance", level = 26, vocation = 29, glyphs = {
		A = {name = "Wide Chord", description = "The wave is 5 sqm wide.",
			descriptionPt = "A onda tem 5 sqm de largura.",
			wide = true},
		B = {name = "Shockwave", description = "Every enemy hit is pushed 1 sqm (not bosses).",
			descriptionPt = "Todo inimigo atingido e empurrado 1 sqm (nao vale para bosses).",
			shock = true}
	}},
	{name = "Radiant Hymn", key = "bard/radiant hymn", level = 16, vocation = 29, glyphs = {
		A = {name = "Healing Hymn", description = "The ally (or you) with the lowest health within 5 sqm is healed for 30% of the damage dealt.",
			descriptionPt = "O aliado (ou voce) com menos vida em 5 sqm e curado em 30% do dano causado.",
			mend = {percent = 30}},
		B = {name = "Twin Hymn", description = "A second hymn on the same enemy 0.3 seconds later, for 50% of the damage.",
			descriptionPt = "Um segundo hino no mesmo inimigo 0,3 segundo depois, com 50% do dano.",
			twin = {mult = 0.5, delay = 300}}
	}},
	{name = "Choir of Light", key = "bard/choir of light", level = 34, vocation = 29, glyphs = {
		A = {name = "Grand Choir", description = "The choir reaches 3 sqm instead of 2.",
			descriptionPt = "O coro alcanca 3 sqm em vez de 2.",
			grand = true},
		B = {name = "Healing Choir", description = "You and the allies within the radius are healed for 35% of the damage of the choir.",
			descriptionPt = "Voce e os aliados no raio sao curados em 35% do dano do coro.",
			heal = {percent = 35}}
	}},
	{name = "Dirge", key = "bard/dirge", level = 22, vocation = 29, glyphs = {
		A = {name = "Lingering Dirge", description = "The lingering damage is 70% of the hit, over 6 seconds (instead of 40% over 4).",
			descriptionPt = "O dano que fica e 70% do golpe, em 6 segundos (em vez de 40% em 4).",
			linger = {percent = 70, ticks = 6}},
		B = {name = "Soul Siphon", description = "You are healed for 20% of the damage of the hit.",
			descriptionPt = "Voce e curado em 20% do dano do golpe.",
			siphon = {percent = 20}}
	}},
	{name = "Funeral March", key = "bard/funeral march", level = 42, vocation = 29, glyphs = {
		A = {name = "Mournful March", description = "The slow is 40% for 4 seconds (instead of 20% for 3).",
			descriptionPt = "A lentidao e de 40% por 4 segundos (em vez de 20% por 3).",
			mournful = {percent = 40, duration = 4000}},
		B = {name = "Grave Echo", description = "The march reaches 3 sqm instead of 2.",
			descriptionPt = "A marcha alcanca 3 sqm em vez de 2.",
			echo = true}
	}},
	{name = "Soothing Verse", key = "bard/soothing verse", level = 10, vocation = 29, glyphs = {
		A = {name = "Lifeline Verse", description = "+30% healing on a target below 50% health.",
			descriptionPt = "+30% de cura em um alvo abaixo de 50% de vida.",
			lifeline = {percent = 50, heal = 1.3}},
		B = {name = "Shared Verse", description = "When you heal an ally, you also heal yourself for 50% of it.",
			descriptionPt = "Quando voce cura um aliado, tambem cura a si mesmo em 50%.",
			shared = {self = 0.5}}
	}},
	{name = "Grand Verse", key = "bard/grand verse", level = 40, vocation = 29, glyphs = {
		A = {name = "Lifeline Grand Verse", description = "+30% healing on a target below 50% health.",
			descriptionPt = "+30% de cura em um alvo abaixo de 50% de vida.",
			lifeline = {percent = 50, heal = 1.3}},
		B = {name = "Shared Grand Verse", description = "When you heal an ally, you also heal yourself for 50% of it.",
			descriptionPt = "Quando voce cura um aliado, tambem cura a si mesmo em 50%.",
			shared = {self = 0.5}}
	}},
	{name = "Rally", key = "bard/rally", level = 30, vocation = 29, glyphs = {
		A = {name = "Long Rally", description = "The shield lasts 8 seconds instead of 4.",
			descriptionPt = "O escudo dura 8 segundos em vez de 4.",
			long = {duration = 8000}},
		B = {name = "Rally Cry", description = "It reaches you and every ally within the radius of your songs.",
			descriptionPt = "Alcanca voce e todo aliado no raio das suas cancoes.",
			cry = true}
	}},
	{name = "Quickstep", key = "bard/quickstep", level = 38, vocation = 29, glyphs = {
		A = {name = "Long Step", description = "The haste lasts 6 seconds instead of 4.",
			descriptionPt = "O haste dura 6 segundos em vez de 4.",
			long = {duration = 6000}},
		B = {name = "Gust", description = "It also removes the paralysis of you and the allies.",
			descriptionPt = "Tambem remove a paralisia de voce e dos aliados.",
			gust = true}
	}},
	{name = "Silencing Chord", key = "bard/silencing chord", level = 46, vocation = 29, glyphs = {
		A = {name = "Lingering Chord", description = "The chord lasts 6 seconds instead of 4.",
			descriptionPt = "O acorde dura 6 segundos em vez de 4.",
			linger = {duration = 6000}},
		B = {name = "Heavy Chord", description = "Range 6 sqm and a slow of 70% on monsters.",
			descriptionPt = "Alcance de 6 sqm e lentidao de 70% em monstros.",
			heavy = {range = 6, percent = 70}}
	}},
	{name = "Encore", key = "bard/encore", level = 50, vocation = 29, glyphs = {
		A = {name = "Strong Encore", description = "The repeat has 80% of the effect instead of 60%.",
			descriptionPt = "A repeticao tem 80% do efeito em vez de 60%.",
			strong = {mult = 0.8}},
		B = {name = "Double Encore", description = "The verse is repeated twice (0.5 seconds apart), each with 40% of the effect.",
			descriptionPt = "O verso e repetido duas vezes (0,5 segundo de intervalo), cada uma com 40% do efeito.",
			double = {mult = 0.4, delay = 500}}
	}},
	{name = "Crescendo", key = "bard/crescendo", level = 55, vocation = 29, glyphs = {
		A = {name = "Grand Finale", description = "+30% damage and healing.",
			descriptionPt = "+30% de dano e de cura.",
			grand = {mult = 1.3}},
		B = {name = "Echoing Finale", description = "Half of your Tempo stays after the Crescendo.",
			descriptionPt = "Metade do seu Tempo permanece depois do Crescendo.",
			echo = {keep = 0.5}}
	}},
	-- --- Spiritblade (vocation 31; the Soulsworn uses them too). Bind Blade, Soulbind and Spectral Legion have no glyphs. Spell scripts: data/spells/scripts/spiritblade/* ---
	{name = "Spirit Slash", key = "spiritblade/spirit slash", level = 8, vocation = 31, glyphs = {
		A = {name = "Echo Slash", description = "30% chance of a second slash right after, for 60% of the damage.",
			descriptionPt = "30% de chance de um segundo golpe logo em seguida, com 60% do dano.",
			echo = {chance = 30, mult = 0.6}},
		B = {name = "Blade Burst", description = "Every blade strikes the enemy at once, each for 70% of its damage (instead of one blade).",
			descriptionPt = "Todas as laminas golpeiam o inimigo de uma vez, cada uma com 70% do dano (em vez de uma lamina).",
			burst = {mult = 0.7}}
	}},
	{name = "Blade Volley", key = "spiritblade/blade volley", level = 16, vocation = 31, glyphs = {
		A = {name = "Seeking Volley", description = "The volley reaches 6 sqm instead of 4.",
			descriptionPt = "A saraivada alcanca 6 sqm em vez de 4.",
			seeking = {range = 6}},
		B = {name = "Returning Volley", description = "The blades hit again on the way back, each for 50% of the damage.",
			descriptionPt = "As laminas atingem de novo na volta, cada uma com 50% do dano.",
			return_ = {mult = 0.5}}
	}},
	{name = "Orbit Guard", key = "spiritblade/orbit guard", level = 20, vocation = 31, glyphs = {
		A = {name = "Long Guard", description = "The guard lasts 12 seconds instead of 8.",
			descriptionPt = "A guarda dura 12 segundos em vez de 8.",
			long = {duration = 12000}},
		B = {name = "Heavy Guard", description = "Each blade gives 5% less damage instead of 3% (at most 30%).",
			descriptionPt = "Cada lamina da 5% de reducao em vez de 3% (maximo 30%).",
			heavy = {percent = 5}}
	}},
	{name = "Spirit Lance", key = "spiritblade/spirit lance", level = 24, vocation = 31, glyphs = {
		A = {name = "Long Lance", description = "The lance reaches 7 sqm instead of 5.",
			descriptionPt = "A lanca alcanca 7 sqm em vez de 5.",
			long = {length = 7}},
		B = {name = "Heavy Lance", description = "+30% damage.",
			descriptionPt = "+30% de dano.",
			heavy = {mult = 1.3}}
	}},
	{name = "Cleaving Arc", key = "spiritblade/cleaving arc", level = 26, vocation = 31, glyphs = {
		A = {name = "Wide Arc", description = "The arc is 5 sqm wide.",
			descriptionPt = "O arco tem 5 sqm de largura.",
			wide = true},
		B = {name = "Shock Arc", description = "Every enemy hit is pushed 1 sqm (not bosses).",
			descriptionPt = "Todo inimigo atingido e empurrado 1 sqm (nao vale para bosses).",
			shock = true}
	}},
	{name = "Blade Dance", key = "spiritblade/blade dance", level = 30, vocation = 31, glyphs = {
		A = {name = "Long Dance", description = "The dance lasts 6 seconds instead of 4.",
			descriptionPt = "A danca dura 6 segundos em vez de 4.",
			long = {seconds = 6}},
		B = {name = "Wide Dance", description = "The dance reaches 2 sqm around you instead of 1.",
			descriptionPt = "A danca alcanca 2 sqm ao seu redor em vez de 1.",
			wide = true}
	}},
	{name = "Consecrate", key = "spiritblade/consecrate", level = 34, vocation = 31, glyphs = {
		A = {name = "Lasting Blessing", description = "The blessing lasts 20 seconds instead of 12.",
			descriptionPt = "A bencao dura 20 segundos em vez de 12.",
			lasting = {duration = 20}},
		B = {name = "Radiant Blades", description = "+25% damage while the blades are blessed.",
			descriptionPt = "+25% de dano enquanto as laminas estao abencoadas.",
			radiant = {mult = 1.25}}
	}},
	{name = "Sheathe", key = "spiritblade/sheathe", level = 38, vocation = 31, glyphs = {
		A = {name = "Deep Sheathe", description = "You are healed 8% of your maximum health for each blade (instead of 5%).",
			descriptionPt = "Voce e curado em 8% da vida maxima por lamina (em vez de 5%).",
			deep = {percent = 8}},
		B = {name = "Quick Return", description = "The blades come back every 3 seconds instead of every 8.",
			descriptionPt = "As laminas voltam a cada 3 segundos em vez de 8.",
			quick = true}
	}},
	{name = "Piercing Flurry", key = "spiritblade/piercing flurry", level = 42, vocation = 31, glyphs = {
		A = {name = "Wide Flurry", description = "Each blade strike also hits an enemy within 1 sqm of the target, for 50% of the damage.",
			descriptionPt = "Cada golpe de lamina tambem atinge um inimigo a ate 1 sqm do alvo, com 50% do dano.",
			wide = {mult = 0.5}},
		B = {name = "Finishing Flurry", description = "+40% damage against a target below 40% of its health.",
			descriptionPt = "+40% de dano contra um alvo abaixo de 40% da vida.",
			finish = {below = 40, mult = 1.4}}
	}},
	{name = "Spirit Surge", key = "spiritblade/spirit surge", level = 50, vocation = 31, glyphs = {
		A = {name = "Long Surge", description = "The surge lasts 12 seconds instead of 8.",
			descriptionPt = "A investida dura 12 segundos em vez de 8.",
			long = {duration = 12}},
		B = {name = "Frenzied Blades", description = "The blades strike 3 times as fast instead of 2.",
			descriptionPt = "As laminas golpeiam 3 vezes mais rapido em vez de 2.",
			frenzy = {rate = 3}}
	}},
	{name = "Shatter", key = "spiritblade/shatter", level = 60, vocation = 31, glyphs = {
		A = {name = "Grand Shatter", description = "+50% damage for each blade spent (instead of 35%).",
			descriptionPt = "+50% de dano por lamina gasta (em vez de 35%).",
			grand = {perBlade = 0.5}},
		B = {name = "Mending Shatter", description = "You are healed 3% of your maximum health for each blade spent.",
			descriptionPt = "Voce e curado em 3% da vida maxima por lamina gasta.",
			mend = {percent = 3}}
	}},
	-- Geomancer, second batch (ids 375 to 380)
	{name = "Pebble Orbit", key = "geomancer/pebble orbit", level = 10, vocation = 19, glyphs = {
		-- area: more pebbles
		A = {name = "Twin Pebbles", description = "Two pebbles circle you instead of one.",
			descriptionPt = "Duas pedrinhas giram ao seu redor em vez de uma.",
			twin = {pebbles = 2}},
		-- control: damage and slow
		B = {name = "Heavy Pebble", description = "Each hit deals 60% more damage and slows the enemy by 30% for 1.5 seconds.",
			descriptionPt = "Cada golpe causa 60% a mais de dano e deixa o inimigo 30% mais lento por 1,5 segundo.",
			heavy = {damage = 1.6, slow = 0.3}}
	}},
	{name = "Gravity Pull", key = "geomancer/gravity pull", level = 28, vocation = 19, glyphs = {
		-- control: stun
		A = {name = "Binding Pull", description = "Every monster pulled is stunned for 1.5 seconds when it arrives.",
			descriptionPt = "Todo monstro puxado fica atordoado por 1,5 segundo ao chegar.",
			bind = {ms = 1500}},
		-- damage
		B = {name = "Crushing Pull", description = "The pull deals 120% more damage.",
			descriptionPt = "A puxada causa 120% a mais de dano.",
			crush = {damage = 2.2}}
	}},
	{name = "Entomb", key = "geomancer/entomb", level = 32, vocation = 19, glyphs = {
		-- utility: duration
		A = {name = "Deep Tomb", description = "The monster stays locked for 8 seconds instead of 5.",
			descriptionPt = "O monstro fica preso por 8 segundos em vez de 5.",
			deep = {duration = 8000}},
		-- damage: collapse
		B = {name = "Collapsing Tomb", description = "When the time ends the tomb collapses on the monster, dealing power x 1.5 to 2.1.",
			descriptionPt = "Quando o tempo acaba a tumba desaba sobre o monstro e causa poder x 1,5 a 2,1.",
			crush = {damage = 1.5}}
	}},
	{name = "Boulder Throw", key = "geomancer/boulder throw", level = 36, vocation = 19, glyphs = {
		-- single target damage
		A = {name = "Heavy Boulder", description = "The boulder deals 35% more damage.",
			descriptionPt = "A pedra causa 35% a mais de dano.",
			heavy = {damage = 1.35}},
		-- debuff
		B = {name = "Shattering Boulder", description = "The monster loses 15% resistance to every element for 8 seconds.",
			descriptionPt = "O monstro perde 15% de resistencia a todos os elementos por 8 segundos.",
			shatter = {percent = 15, duration = 8000}}
	}},
	{name = "Rock Barrage", key = "geomancer/rock barrage", level = 44, vocation = 19, glyphs = {
		-- area
		A = {name = "Wide Barrage", description = "The rocks fall on a 5x5 area, each hit dealing 80% of the normal damage.",
			descriptionPt = "As pedras caem numa area 5x5 e cada golpe causa 80% do dano normal.",
			wide = {radius = 2, damage = 0.8}},
		-- control: stun
		B = {name = "Dazing Barrage", description = "Every enemy hit is stunned for 1.5 seconds.",
			descriptionPt = "Todo inimigo atingido fica atordoado por 1,5 segundo.",
			daze = {ms = 1500}}
	}},
	{name = "Stone Golem", key = "geomancer/stone golem", level = 50, vocation = 19, glyphs = {
		-- tank: health
		A = {name = "Bulwark Golem", description = "The golem has 60% more health.",
			descriptionPt = "O golem tem 60% a mais de vida.",
			bulwark = {vitality = 1.6}},
		-- damage: area slam
		B = {name = "Quaking Golem", description = "The slam of the golem deals 80% more damage and also hits the enemies next to the target.",
			descriptionPt = "O golpe do golem causa 80% a mais de dano e tambem atinge os inimigos ao lado do alvo.",
			quake = {damage = 1.8}}
	}},
	-- --- Hunter (vocation 33; the Wildmaster uses them too). Call Pet, Pet: Attack and Pet: Heel have no glyphs. Spell scripts: data/spells/scripts/hunter/* ---
	{name = "Swift Shot", key = "hunter/swift shot", level = 8, vocation = 33, glyphs = {
		A = {name = "Twin Shot", description = "A second shot 0.25 s later for 50% of the damage.",
			descriptionPt = "Um segundo tiro 0,25 s depois com 50% do dano.",
			twin = {mult = 0.5}},
		B = {name = "Marking Shot", description = "The shot marks a prey that is not marked yet, for 8 seconds.",
			descriptionPt = "O tiro marca uma presa que ainda nao esta marcada, por 8 segundos.",
			mark = {seconds = 8}}
	}},
	{name = "Mark Prey", key = "hunter/mark prey", level = 10, vocation = 33, glyphs = {
		A = {name = "Lingering Mark", description = "The mark lasts 25 seconds instead of 15.",
			descriptionPt = "A marca dura 25 segundos em vez de 15.",
			long = {seconds = 25}},
		B = {name = "Deep Mark", description = "The prey takes 15% more damage instead of 10%.",
			descriptionPt = "A presa recebe 15% a mais de dano em vez de 10%.",
			deep = {percent = 15}}
	}},
	{name = "Snare Trap", key = "hunter/snare trap", level = 12, vocation = 33, glyphs = {
		A = {name = "Wide Net", description = "The net snares every monster within 1 sqm of the trap.",
			descriptionPt = "A rede prende todo monstro a ate 1 sqm da armadilha.",
			wide = {radius = 1}},
		B = {name = "Barbed Net", description = "The monster also bleeds for 60% of the hit over 4 seconds.",
			descriptionPt = "O monstro tambem sangra por 60% do golpe ao longo de 4 segundos.",
			barbs = {percent = 60}}
	}},
	{name = "Tame", key = "hunter/tame", level = 12, vocation = 33, glyphs = {
		A = {name = "Patient Hand", description = "+15 points of chance to tame.",
			descriptionPt = "+15 pontos de chance de domar.",
			patient = {chance = 15}},
		B = {name = "Calming Voice", description = "+25 points of chance to tame.",
			descriptionPt = "+25 pontos de chance de domar.",
			patient = {chance = 25}}
	}},
	{name = "Eagle Eye", key = "hunter/eagle eye", level = 14, vocation = 33, glyphs = {
		A = {name = "Far Sight", description = "+4 sqm of reach instead of +2.",
			descriptionPt = "+4 sqm de alcance em vez de +2.",
			far = {range = 4}},
		B = {name = "Keen Eye", description = "+15% critical chance instead of 8%.",
			descriptionPt = "+15% de chance de critico em vez de 8%.",
			keen = {critical = 15}}
	}},
	{name = "Spike Trap", key = "hunter/spike trap", level = 16, vocation = 33, glyphs = {
		A = {name = "Deep Spikes", description = "The hit deals 30% more damage.",
			descriptionPt = "O golpe causa 30% a mais de dano.",
			deep = {damage = 1.3}},
		B = {name = "Venom Spikes", description = "The monster also takes poison for 60% of the hit over 5 seconds.",
			descriptionPt = "O monstro tambem recebe veneno de 60% do golpe ao longo de 5 segundos.",
			venom = {percent = 60}}
	}},
	{name = "Pet Skill 1", key = "hunter/pet skill 1", level = 16, vocation = 33, glyphs = {
		A = {name = "Empowered Ability", description = "The ability is 25% stronger.",
			descriptionPt = "A habilidade e 25% mais forte.",
			power = {mult = 1.25}},
		B = {name = "Bonded Strike", description = "You recover 25% of the damage the ability does.",
			descriptionPt = "Voce recupera 25% do dano que a habilidade causa.",
			leech = {percent = 25}}
	}},
	{name = "Pet Heal", key = "hunter/pet heal", level = 20, vocation = 33, glyphs = {
		A = {name = "Greater Heal", description = "Heals 90% of the maximum health of the pet instead of 60%.",
			descriptionPt = "Cura 90% da vida maxima do pet em vez de 60%.",
			great = {percent = 90}},
		B = {name = "Shared Heal", description = "You are healed 15% of the maximum health of the pet too.",
			descriptionPt = "Voce tambem e curado em 15% da vida maxima do pet.",
			share = {percent = 15}}
	}},
	{name = "Impaling Shot", key = "hunter/impaling shot", level = 20, vocation = 33, glyphs = {
		A = {name = "Long Impale", description = "The line is 8 sqm long instead of 6.",
			descriptionPt = "A linha tem 8 sqm em vez de 6.",
			long = {length = 8}},
		B = {name = "Deep Impale", description = "The shot deals 25% more damage.",
			descriptionPt = "O tiro causa 25% a mais de dano.",
			deep = {damage = 1.25}}
	}},
	{name = "Frost Trap", key = "hunter/frost trap", level = 24, vocation = 33, glyphs = {
		A = {name = "Deep Frost", description = "The frost covers 2 sqm instead of 1.",
			descriptionPt = "O gelo cobre 2 sqm em vez de 1.",
			deep = {radius = 2}},
		B = {name = "Brittle Frost", description = "The monsters take 15% more damage for 8 seconds.",
			descriptionPt = "Os monstros recebem 15% a mais de dano por 8 segundos.",
			brittle = {percent = 15}}
	}},
	{name = "Hail of Bolts", key = "hunter/hail of bolts", level = 26, vocation = 33, glyphs = {
		A = {name = "Wide Hail", description = "The area is 3 sqm instead of 2.",
			descriptionPt = "A area e de 3 sqm em vez de 2.",
			wide = {radius = 3}},
		B = {name = "Barrage", description = "Three waves, 0.4 seconds apart, each for 50% of the damage.",
			descriptionPt = "Tres ondas, com 0,4 segundo de intervalo, cada uma com 50% do dano.",
			barrage = {hits = 3, mult = 0.5}}
	}},
	{name = "Pet Skill 2", key = "hunter/pet skill 2", level = 28, vocation = 33, glyphs = {
		A = {name = "Empowered Ability", description = "The ability is 25% stronger.",
			descriptionPt = "A habilidade e 25% mais forte.",
			power = {mult = 1.25}},
		B = {name = "Echo", description = "The ability is repeated 1.5 seconds later for 50% of the strength.",
			descriptionPt = "A habilidade se repete 1,5 segundo depois com 50% da forca.",
			echo = {mult = 0.5}}
	}},
	{name = "Fire Trap", key = "hunter/fire trap", level = 30, vocation = 33, glyphs = {
		A = {name = "Wide Blaze", description = "The fire covers 2 sqm instead of 1.",
			descriptionPt = "O fogo cobre 2 sqm em vez de 1.",
			wide = {radius = 2}},
		B = {name = "Long Blaze", description = "The ground burns for 7 seconds instead of 4.",
			descriptionPt = "O chao queima por 7 segundos em vez de 4.",
			long = {pulses = 7}}
	}},
	{name = "Poison Trap", key = "hunter/poison trap", level = 34, vocation = 33, glyphs = {
		A = {name = "Thick Cloud", description = "The cloud covers 2 sqm instead of 1.",
			descriptionPt = "A nuvem cobre 2 sqm em vez de 1.",
			thick = {radius = 2}},
		B = {name = "Corrosive Cloud", description = "The monsters take 12% more damage for 8 seconds.",
			descriptionPt = "Os monstros recebem 12% a mais de dano por 8 segundos.",
			corrosive = {percent = 12}}
	}},
	{name = "Pack Tactics", key = "hunter/pack tactics", level = 36, vocation = 33, glyphs = {
		A = {name = "Long Pact", description = "Lasts 12 seconds instead of 8.",
			descriptionPt = "Dura 12 segundos em vez de 8.",
			long = {ms = 12000}},
		B = {name = "Deep Pact", description = "30% less damage instead of 20%.",
			descriptionPt = "30% menos dano em vez de 20%.",
			deep = {percent = 30}}
	}},
	{name = "Shock Trap", key = "hunter/shock trap", level = 38, vocation = 33, glyphs = {
		A = {name = "Static Web", description = "The paralysis lasts 2.5 seconds instead of 1.5.",
			descriptionPt = "A paralisia dura 2,5 segundos em vez de 1,5.",
			web = {ms = 2500}},
		B = {name = "Forked Shock", description = "The discharge jumps to 4 enemies instead of 2.",
			descriptionPt = "A descarga salta para 4 inimigos em vez de 2.",
			forked = {jumps = 4}}
	}},
	{name = "Kill Shot", key = "hunter/kill shot", level = 40, vocation = 33, glyphs = {
		A = {name = "Execution", description = "The damage doubles below 45% of the health instead of 30%.",
			descriptionPt = "O dano dobra abaixo de 45% da vida em vez de 30%.",
			execute = {threshold = 45}},
		B = {name = "Bounty", description = "If the shot kills, you recover 15% of your maximum mana.",
			descriptionPt = "Se o tiro matar, voce recupera 15% da sua mana maxima.",
			bounty = {percent = 15}}
	}},
	{name = "Lure Trap", key = "hunter/lure trap", level = 42, vocation = 33, glyphs = {
		A = {name = "Far Lure", description = "The lure reaches 7 sqm instead of 5.",
			descriptionPt = "O chamariz alcanca 7 sqm em vez de 5.",
			long = {radius = 7}},
		B = {name = "Armored Lure", description = "Your pet takes 30% less damage for 6 seconds.",
			descriptionPt = "Seu pet recebe 30% menos dano por 6 segundos.",
			armor = {percent = 30}}
	}},
	{name = "Pet Skill 3", key = "hunter/pet skill 3", level = 45, vocation = 33, glyphs = {
		A = {name = "Empowered Ability", description = "The ability is 25% stronger.",
			descriptionPt = "A habilidade e 25% mais forte.",
			power = {mult = 1.25}},
		B = {name = "Echo", description = "The ability is repeated 1.5 seconds later for 50% of the strength.",
			descriptionPt = "A habilidade se repete 1,5 segundo depois com 50% da forca.",
			echo = {mult = 0.5}}
	}},
	{name = "Wild Bond", key = "hunter/wild bond", level = 48, vocation = 33, glyphs = {
		A = {name = "Long Bond", description = "Lasts 12 seconds instead of 8.",
			descriptionPt = "Dura 12 segundos em vez de 8.",
			long = {ms = 12000}},
		B = {name = "Savage Bond", description = "+10% critical chance for you while it lasts.",
			descriptionPt = "+10% de chance de critico para voce enquanto durar.",
			savage = {critical = 10}}
	}},
	{name = "Blast Trap", key = "hunter/blast trap", level = 50, vocation = 33, glyphs = {
		A = {name = "Big Blast", description = "The explosion covers 3 sqm instead of 2.",
			descriptionPt = "A explosao cobre 3 sqm em vez de 2.",
			big = {radius = 3}},
		B = {name = "Chain Reaction", description = "The traps it sets off also deal 60% more damage.",
			descriptionPt = "As armadilhas que ela detona tambem causam 60% a mais de dano.",
			chain = {damage = 0.6}}
	}},
}

local byName, byKey = {}, {}
for index, spell in ipairs(Glyphs.spells) do
	spell.index = index
	spell.vocation = spell.vocation or 1
	byName[spell.name:lower()] = spell
	byKey[spell.key] = spell
end

local function cfg(key, default)
	local value = getConfigValue(key)
	if(value == nil or value == "") then
		return default
	end

	return value
end

local function cfgNumber(key, default)
	return tonumber(cfg(key, default)) or default
end

function Glyphs.enabled()
	return getBooleanFromString(cfg("glyphsEnabled", true))
end

function Glyphs.spell(name)
	return byName[tostring(name or ""):lower()]
end

function Glyphs.spellByKey(key)
	return byKey[key]
end

-- --- storages ----------------------------------------------------------------------------------------------------

local function base()
	return cfgNumber("glyphStorageBase", 56200)
end

function Glyphs.spentPoints(cid)
	return math.max(0, getPlayerStorageValue(cid, base()))
end

-- points given by the staff command /glyph (tests): storage glyphStorageBase + 400 (the spells use +1 to +210; it was +200 before the monk and +99 before the berserker)
function Glyphs.bonusPoints(cid)
	return math.max(0, getPlayerStorageValue(cid, base() + 400))
end

function Glyphs.earnedPoints(cid)
	return (getPlayerBestiaryPoints(cid) or 0) + Glyphs.bonusPoints(cid)
end

-- staff: forces a glyph (no cost, no requirements). letter nil/"" removes it
function Glyphs.force(cid, spell, letter)
	local number = letter == "A" and 1 or (letter == "B" and 2 or 0)
	setPlayerStorageValue(cid, base() + spell.index, number)
end

-- staff: back to the start (no glyphs, nothing spent, no bonus points)
function Glyphs.resetAll(cid)
	for _, spell in ipairs(Glyphs.spells) do
		setPlayerStorageValue(cid, base() + spell.index, 0)
	end

	setPlayerStorageValue(cid, base(), 0)
	setPlayerStorageValue(cid, base() + 400, 0)
end

function Glyphs.freePoints(cid)
	return math.max(0, Glyphs.earnedPoints(cid) - Glyphs.spentPoints(cid))
end

-- 0 = none, 1 = glyph A, 2 = glyph B
local function chosen(cid, spell)
	return math.max(0, getPlayerStorageValue(cid, base() + spell.index))
end

local letters = {[1] = "A", [2] = "B"}

function Glyphs.chosenLetter(cid, spell)
	return letters[chosen(cid, spell)]
end

-- --- prices ------------------------------------------------------------------------------------------------------

local function overrides()
	local result = {}
	for name, value in tostring(cfg("glyphCostOverrides", "")):gmatch("%s*([^=,]+)%s*=%s*(%d+)") do
		result[name:gsub("%s+$", ""):lower()] = tonumber(value)
	end

	return result
end

-- sum of the levels of the spells of one vocation (the budget of each vocation is shared among its own spells)
function Glyphs.totalLevels(vocation)
	local total = 0
	for _, spell in ipairs(Glyphs.spells) do
		if(not vocation or spell.vocation == vocation) then
			total = total + spell.level
		end
	end

	return total
end

-- points of a glyph: the override of config.lua, or the share of the budget (glyphBudgetPercent of all the bestiary
-- points) that belongs to the spell, proportional to the spell level
function Glyphs.cost(spell)
	local fixed = overrides()[spell.name:lower()]
	if(fixed) then
		return fixed
	end

	return math.max(1, math.floor(cfgNumber("glyphPointCost", 100)))
end

function Glyphs.requiredLevel(spell)
	return math.floor(spell.level * cfgNumber("glyphLevelMultiplier", 4))
end

function Glyphs.swapGold(spell)
	return math.floor(spell.level * cfgNumber("glyphSwapGoldPerSpellLevel", 50000))
end

-- --- use in the spells -------------------------------------------------------------------------------------------

local function baseVocation(cid)
	local voc = getPlayerVocation(cid)
	local info = getVocationInfo(voc)
	if(info and info.fromVocation and info.fromVocation ~= voc) then
		return info.fromVocation
	end

	return voc
end

-- the staff (access 4+, to test the glyphs with any character) and the vocation of the spell (any glyph vocation when no spell)
function Glyphs.canUse(cid, spell)
	if(getPlayerAccess(cid) >= 4) then
		return true
	end

	if(spell) then
		return baseVocation(cid) == spell.vocation
	end

	return isInArray(Glyphs.vocations, baseVocation(cid))
end

-- the spells whose glyphs the player can use (the staff sees all of them)
function Glyphs.spellsOf(cid)
	local list = {}
	for _, spell in ipairs(Glyphs.spells) do
		if(Glyphs.canUse(cid, spell)) then
			table.insert(list, spell)
		end
	end

	return list
end

-- active glyph of the player for a spell key: glyph table and "A" | "B" (nothing when there is none)
function Glyphs.get(cid, key)
	local spell = byKey[key]
	if(not spell or not Glyphs.enabled() or not isPlayer(cid) or not Glyphs.canUse(cid, spell)) then
		return nil
	end

	local letter = Glyphs.chosenLetter(cid, spell)
	local glyph = letter and spell.glyphs[letter]
	if(not glyph) then
		return nil
	end

	return glyph, letter
end

-- the creature a target spell was aimed at: the selected target, or whoever is on the tile in front of the caster (0 if none)
function Glyphs.aimed(var)
	local target = variantToNumber(var)
	if(target and target > 0) then
		return target
	end

	local pos = variantToPosition(var)
	if(pos and pos.x and pos.x > 0) then
		pos.stackpos = STACKPOS_TOP_CREATURE
		local creature = getThingFromPos(pos)
		if(creature and creature.uid and creature.uid > 0 and isCreature(creature.uid)) then
			return creature.uid
		end
	end

	return 0
end

-- tiles of the line that starts next to `from` and goes through `aim`, up to `length` sqm. Stops at walls (blocked sight) and at
-- tiles that do not exist (used by the piercing glyphs)
function Glyphs.linePositions(from, aim, length)
	local dx, dy = aim.x - from.x, aim.y - from.y
	local steps = math.max(math.abs(dx), math.abs(dy))
	if(steps == 0) then
		return {}
	end

	local list = {}
	for i = 1, length do
		local pos = {x = from.x + math.floor(dx * i / steps + 0.5), y = from.y + math.floor(dy * i / steps + 0.5), z = from.z}
		if(not getTileInfo(pos) or not isSightClear(from, pos, false)) then
			break
		end

		table.insert(list, pos)
	end

	return list
end

-- true if the creature is something the caster can hit with a glyph effect that picks targets by itself (ricochets...):
-- no npcs, party members, own summons or creatures in protection zones
function Glyphs.isEnemy(cid, tid)
	return Archer.valid(cid, tid)
end

-- --- effects shared by the glyphs ------------------------------------------------------------------------------------

-- setCombatCallback with a function (local, closure...). The server forgets a global function once it is registered as a
-- callback, so every registration needs its own global name: this creates one and registers it
local callbackCount = 0
function Glyphs.setCallback(combat, callbackKey, handler)
	callbackCount = callbackCount + 1
	local name = "__glyphCallback" .. callbackCount
	_G[name] = handler
	return setCombatCallback(combat, callbackKey, name)
end

-- rain of projectiles around the caster (meteors, lightning...): `drops` projectiles fall at random moments of `duration` ms, each
-- on a random tile within `radius` sqm that exists, is outside protection zones and is in sight of the caster, and hits `area`
-- (a combat area id the spell script creates, such as createCombatArea(AREA_CROSS1X1)) after `flight` ms.
-- config = {radius, drops, duration, flight, share, combatType, animation, effect [, offset, height]}
--   share   fraction of the damage of the spell (its formula) that each projectile deals
-- values(cid) gives the min and max of the formula of the spell (positive); SpellBalance is applied on top
local function rainLand(cid, key, values, config, area, pos)
	if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	local min, max = values(cid)
	doAreaCombatHealth(cid, config.combatType, pos, area, SpellBalance.scale(cid, key, -min * config.share),
		SpellBalance.scale(cid, key, -max * config.share), config.effect)

	-- optional: config.landed(cid, pos) runs after each bolt lands (the area engine of data/lib/403-wave.lua uses it for the nodes)
	if(config.landed) then
		config.landed(cid, pos)
	end
end

local function rainDrop(cid, key, values, config, area)
	if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	local from, radius = getCreaturePosition(cid), config.radius
	for attempt = 1, 6 do
		local dx, dy = math.random(-radius, radius), math.random(-radius, radius)
		if(dx * dx + dy * dy <= radius * radius + 1) then
			local pos = {x = from.x + dx, y = from.y + dy, z = from.z}
			local info = getTileInfo(pos)
			if(type(info) == "table" and not info.protection and isSightClear(from, pos, false)) then
				VFX.SkyFall(pos, config.animation, {offsetX = config.offset or -4, height = config.height or 4})
				addEvent(rainLand, config.flight, cid, key, values, config, area, pos)
				return
			end
		end
	end
end

function Glyphs.rain(cid, key, values, config, area)
	for i = 1, config.drops do
		addEvent(rainDrop, math.random(0, config.duration), cid, key, values, config, area)
	end
end

-- creatures that fight for the caster for `duration` ms: one at each of the positions (up to `max`), whose kind depends on the
-- level of the caster. config = {duration, max, tiers = {{minimum level, "Monster Name"}, ...} (ascending levels), effect}
function Glyphs.summonTier(cid, tiers)
	local level, name = getPlayerLevel(cid), tiers[1][2]
	for _, tier in ipairs(tiers) do
		if(level >= tier[1]) then
			name = tier[2]
		end
	end

	return name
end

local function dismiss(id)
	if(isCreature(id)) then
		doSendMagicEffect(getCreaturePosition(id), CONST_ME_POFF)
		doRemoveCreature(id)
	end
end

function Glyphs.summonAt(cid, positions, config)
	local name, created = Glyphs.summonTier(cid, config.tiers), 0
	for _, pos in ipairs(positions) do
		if(created >= config.max or not isCreature(cid)) then
			break
		end

		local summon = doCreateMonster(name, pos, true, false)
		if(summon) then
			if(doConvinceCreature(cid, summon)) then
				created = created + 1
				doSendMagicEffect(getCreaturePosition(summon), config.effect or CONST_ME_FIREAREA)
				addEvent(dismiss, config.duration, summon)
			else
				doRemoveCreature(summon)
			end
		end
	end

	return created
end

-- chain lightning: from `fromPos` it jumps to the closest enemy that is not in the set `hit` (creature id -> true, filled as the
-- chain goes), within config.range sqm and in sight, hits it with `chainCombat` (a combat object of the script with the damage
-- of the ricochet already scaled), draws the jump, and goes on from there until `left` jumps are used. config = {range, delay,
-- animation}. Use it with addEvent(Glyphs.ricochet, config.delay, cid, fromPos, hit, bounces, config, chainCombat)
function Glyphs.ricochet(cid, fromPos, hit, left, config, chainCombat)
	if(left <= 0 or not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	local range = config.range or 3
	local best, bestDistance
	for _, tid in ipairs(getSpectators(fromPos, range, range, false) or {}) do
		if(not hit[tid] and isCreature(tid) and Glyphs.isEnemy(cid, tid)) then
			local pos = getCreaturePosition(tid)
			local distance = getDistanceBetween(fromPos, pos)
			if(distance <= range and isSightClear(fromPos, pos, true) and (not best or distance < bestDistance)) then
				best, bestDistance = tid, distance
			end
		end
	end

	if(not best) then
		return
	end

	hit[best] = true
	local toPos = getCreaturePosition(best)
	if(not doCombat(cid, chainCombat, numberToVariant(best))) then
		-- not allowed to hit this one (pvp rules...): try the next closest without using a jump
		return Glyphs.ricochet(cid, fromPos, hit, left, config, chainCombat)
	end

	doSendDistanceShoot(fromPos, toPos, config.animation or CONST_ANI_ENERGY)
	addEvent(Glyphs.ricochet, config.delay or 150, cid, toPos, hit, left - 1, config, chainCombat)
end

-- damage over time (CONDITION_POISON, CONDITION_CURSED...) that deals `total` damage in `ticks` hits, one every `interval` ms.
-- Returns false if the target is not allowed/immune
function Glyphs.dot(cid, target, conditionType, total, ticks, interval)
	local condition = createConditionObject(conditionType)
	setConditionParam(condition, CONDITION_PARAM_DELAYED, 1)
	addDamageCondition(condition, ticks, interval, -math.max(1, math.ceil(total / ticks)))
	return doTargetCombatCondition(cid, target, condition, CONST_ME_NONE)
end

function Glyphs.poison(cid, target, total, ticks, interval)
	return Glyphs.dot(cid, target, CONDITION_POISON, total, ticks, interval)
end

function Glyphs.curse(cid, target, total, ticks, interval)
	return Glyphs.dot(cid, target, CONDITION_CURSED, total, ticks, interval)
end

-- "rolled" damage, for glyphs that need to know how much the hit did (a dot that is a percent of it...).
-- Glyphs.defineRoll("globalFunctionName", "attack/some spell", "glyphField") creates the level/magic callback of a strike
-- (same formula as setCombatFormula(-1, -10, -1, -20, 5, 5, 1.4, 2.1)) that rolls the damage by itself while the player has a
-- glyph with that field; the script uses it with setCombatCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, "globalFunctionName")
-- and, after doCombat, Glyphs.takeRoll(cid, key) gives the damage dealt (positive, with SpellBalance applied) or nil.
local rolls = {}
function Glyphs.defineRoll(name, key, field)
	_G[name] = function(cid, level, maglevel)
		local min = -(level / 5 + maglevel * 1.4) - 10
		local max = -(level / 5 + maglevel * 2.1) - 20

		local glyph = Glyphs.get(cid, key)
		if(glyph and glyph[field]) then
			local value = math.random(math.floor(math.min(min, max)), math.floor(math.max(min, max)))
			rolls[cid] = value
			return value, value
		end

		return min, max
	end
end

function Glyphs.takeRoll(cid, key)
	local value = rolls[cid]
	rolls[cid] = nil
	if(not value) then
		return nil
	end

	return math.abs(SpellBalance and SpellBalance.scale(cid, key, value) or value)
end

function Glyphs.clearRoll(cid)
	rolls[cid] = nil
end

-- "paralysis": slows the target by `percent` (0.95 = 95%) for `ms`. Monsters immune to paralysis are not affected
function Glyphs.paralyze(cid, target, percent, ms)
	local condition = createConditionObject(CONDITION_PARALYZE)
	setConditionParam(condition, CONDITION_PARAM_TICKS, ms)
	setConditionFormula(condition, -percent, 0, -percent, 0)
	return doTargetCombatCondition(cid, target, condition, CONST_ME_NONE)
end

-- elemental resistance (the same CONDITION_PARAM_ABSORB_* of the blessings) per damage type, and the subId of the condition
-- of each one (8700 + param), so every element has its own condition and they do not replace each other
local absorbParams = {
	[COMBAT_PHYSICALDAMAGE] = CONDITION_PARAM_ABSORB_PHYSICAL, [COMBAT_ENERGYDAMAGE] = CONDITION_PARAM_ABSORB_ENERGY,
	[COMBAT_EARTHDAMAGE] = CONDITION_PARAM_ABSORB_EARTH, [COMBAT_FIREDAMAGE] = CONDITION_PARAM_ABSORB_FIRE,
	[COMBAT_ICEDAMAGE] = CONDITION_PARAM_ABSORB_ICE, [COMBAT_HOLYDAMAGE] = CONDITION_PARAM_ABSORB_HOLY,
	[COMBAT_DEATHDAMAGE] = CONDITION_PARAM_ABSORB_DEATH, [COMBAT_DROWNDAMAGE] = CONDITION_PARAM_ABSORB_DROWN
}

-- the monster takes `percent` more damage of that element for `ms` (its resistance goes down by that many points): a
-- CONDITION_ATTRIBUTES with a negative CONDITION_PARAM_ABSORB_*, read by Monster::blockHit. Only monsters (on players a
-- negative resistance is ignored). Casting it again renews it. Remove it with Glyphs.restoreResistance
function Glyphs.reduceResistance(target, combatType, percent, ms)
	local param = absorbParams[combatType]
	if(not param or not isMonster(target)) then
		return false
	end

	local condition = createConditionObject(CONDITION_ATTRIBUTES, ms, true, 8700 + param)
	setConditionParam(condition, param, -percent)
	return doAddCondition(target, condition)
end

function Glyphs.restoreResistance(target, combatType)
	local param = absorbParams[combatType]
	if(param and isCreature(target)) then
		doRemoveCondition(target, CONDITION_ATTRIBUTES, 8700 + param)
	end
end

-- the caster and the players of its party that are within `radius` sqm of the caster
function Glyphs.allies(cid, radius)
	local list, from = {}, getCreaturePosition(cid)
	for _, tid in ipairs(getSpectators(from, radius, radius, false) or {}) do
		if(tid ~= cid and isPlayer(tid) and Cleric.isAlly(cid, tid) and getDistanceBetween(from, getCreaturePosition(tid)) <= radius) then
			table.insert(list, tid)
		end
	end

	table.insert(list, cid)
	return list
end

-- the speed of the Haste spell (+30%) for `ms`; a haste that is already running is never replaced
function Glyphs.haste(cid, ms)
	if(not isCreature(cid) or getCreatureCondition(cid, CONDITION_HASTE)) then
		return false
	end

	local condition = createConditionObject(CONDITION_HASTE)
	setConditionParam(condition, CONDITION_PARAM_TICKS, ms)
	setConditionFormula(condition, 0.3, -24, 0.3, -24)
	doAddCondition(cid, condition)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	return true
end

-- buff (!buffs) made of a CONDITION_ATTRIBUTES. config = {name, description, duration, subId, params = {[CONDITION_PARAM_*] = value},
-- effect}. Every buff needs its own subId (8801 Storm Rage, 8810 Gravel Armor, 8811 Verdant Ward, 8812 Primal Fury, 8820 Savage Fury, 8821 Warlord's Roar, 8822 Hardened Skin, 8823 Unyielding, 8824 Iron Wall)
function Glyphs.statBuff(cid, config)
	return addCreatureBuff(cid, {
		name = config.name, category = config.name, duration = config.duration, description = config.description,
		onActivate = function(id)
			local condition = createConditionObject(CONDITION_ATTRIBUTES, config.duration, true, config.subId)
			for param, value in pairs(config.params) do
				setConditionParam(condition, param, value)
			end

			doAddCondition(id, condition)
			doSendMagicEffect(getCreaturePosition(id), config.effect or CONST_ME_MAGIC_GREEN)
		end,
		onRemove = function(id)
			if(isCreature(id)) then
				doRemoveCondition(id, CONDITION_ATTRIBUTES, config.subId)
			end
		end
	})
end

-- healing over time: `total` health in `ticks` heals, one every `interval` ms (stops if the target dies or leaves)
local function healTick(tid, amount, left, interval, effect)
	if(left <= 0 or not isCreature(tid) or getCreatureHealth(tid) <= 0) then
		return
	end

	doCreatureAddHealth(tid, amount)
	if(effect) then
		doSendMagicEffect(getCreaturePosition(tid), effect)
	end

	addEvent(healTick, interval, tid, amount, left - 1, interval, effect)
end

function Glyphs.healOverTime(tid, total, ticks, interval, effect)
	addEvent(healTick, interval, tid, math.max(1, math.floor(total / ticks)), ticks, interval, effect)
end

-- `percent`% of the maximum health of the creature, back every `interval` ms, `ticks` times
local function regenTick(cid, percent, left, interval)
	if(left <= 0 or not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	doCreatureAddHealth(cid, math.max(1, math.floor(getCreatureMaxHealth(cid) * percent / 100)))
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	addEvent(regenTick, interval, cid, percent, left - 1, interval)
end

function Glyphs.regen(cid, percent, ticks, interval)
	addEvent(regenTick, interval, cid, percent, ticks, interval)
end

-- bleeding: `total` physical damage in `ticks` hits, one every `interval` ms (CONDITION_PHYSICAL, see data/lib/290-bleed.lua)
function Glyphs.bleed(cid, target, total, ticks, interval)
	doTargetBleed(cid, target, math.max(1, math.floor(total / ticks)), ticks, interval, true)
end

-- no paralysis for `ms`: the paralysis is removed every 400 ms
local function immuneTick(cid, left)
	if(left <= 0 or not isCreature(cid)) then
		return
	end

	if(getCreatureCondition(cid, CONDITION_PARALYZE)) then
		doRemoveCondition(cid, CONDITION_PARALYZE)
	end

	addEvent(immuneTick, 400, cid, left - 1)
end

function Glyphs.paralysisImmunity(cid, ms)
	immuneTick(cid, math.ceil(ms / 400))
end

-- pushes every creature of `list` 1 sqm away from the caster (the farthest first, so the ones behind get out of the way); chance in %
function Glyphs.pushAll(cid, list, chance)
	local from, entries = getCreaturePosition(cid), {}
	for _, tid in ipairs(list) do
		if(isCreature(tid) and getCreatureHealth(tid) > 0) then
			table.insert(entries, {id = tid, distance = getDistanceBetween(from, getCreaturePosition(tid))})
		end
	end

	table.sort(entries, function(a, b) return a.distance > b.distance end)
	for _, entry in ipairs(entries) do
		if(isCreature(entry.id)) then
			Push.away(cid, entry.id, chance)
		end
	end
end

-- params for Glyphs.statBuff: `percent`% less damage from every element
function Glyphs.absorbAll(percent)
	return {
		[CONDITION_PARAM_ABSORB_PHYSICAL] = percent, [CONDITION_PARAM_ABSORB_ENERGY] = percent,
		[CONDITION_PARAM_ABSORB_EARTH] = percent, [CONDITION_PARAM_ABSORB_FIRE] = percent,
		[CONDITION_PARAM_ABSORB_ICE] = percent, [CONDITION_PARAM_ABSORB_HOLY] = percent,
		[CONDITION_PARAM_ABSORB_DEATH] = percent, [CONDITION_PARAM_ABSORB_DROWN] = percent
	}
end

-- removes every harmful condition of the creature
local harmful = {CONDITION_POISON, CONDITION_FIRE, CONDITION_ENERGY, CONDITION_PARALYZE, CONDITION_DROWN, CONDITION_FREEZING,
	CONDITION_DAZZLED, CONDITION_CURSED, CONDITION_DRUNK}
function Glyphs.cleanse(cid)
	for _, condition in ipairs(harmful) do
		if(getCreatureCondition(cid, condition)) then
			doRemoveCondition(cid, condition)
		end
	end
end

-- kind = "damage" | "healing"
function Glyphs.multiplier(cid, key, kind)
	local glyph = Glyphs.get(cid, key)
	return glyph and tonumber(glyph[kind]) or 1
end

-- --- buying / swapping -------------------------------------------------------------------------------------------

function Glyphs.choose(cid, spell, letter)
	letter = tostring(letter or ""):upper()
	local number = letter == "A" and 1 or (letter == "B" and 2 or 0)
	if(number == 0) then
		return false, "Choose glyph A or B."
	end

	if(not Glyphs.enabled()) then
		return false, "The glyph system is disabled."
	end

	if(not Glyphs.canUse(cid, spell)) then
		return false, "Your vocation cannot use the glyphs of this spell."
	end

	local glyph = spell.glyphs[letter]
	if(not glyph) then
		return false, "This glyph is not available yet."
	end

	local required = Glyphs.requiredLevel(spell)
	if(getPlayerLevel(cid) < required) then
		return false, "You need level " .. required .. " to use a glyph of " .. spell.name .. "."
	end

	local current = chosen(cid, spell)
	if(current == number) then
		return false, "You already have this glyph."
	end

	if(current == 0) then
		local cost = Glyphs.cost(spell)
		if(Glyphs.freePoints(cid) < cost) then
			return false, "You need " .. cost .. " bestiary points (you have " .. Glyphs.freePoints(cid) .. ")."
		end

		setPlayerStorageValue(cid, base(), Glyphs.spentPoints(cid) + cost)
		setPlayerStorageValue(cid, base() + spell.index, number)
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
		return true, "You carved the glyph '" .. glyph.name .. "' into " .. spell.name .. " (" .. cost .. " bestiary points)."
	end

	local gold = Glyphs.swapGold(spell)
	if(getPlayerMoney(cid) < gold) then
		return false, "Swapping the glyph of " .. spell.name .. " costs " .. gold .. " gold coins."
	end

	doPlayerRemoveMoney(cid, gold)
	setPlayerStorageValue(cid, base() + spell.index, number)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
	return true, "You swapped the glyph of " .. spell.name .. " for '" .. glyph.name .. "' (" .. gold .. " gold coins)."
end

-- --- texts ---------------------------------------------------------------------------------------------------------

-- description of a glyph in the language of the player (the portuguese one is optional: descriptionPt)
function Glyphs.description(cid, glyph)
	if(glyph.descriptionPt and Language and Language.get(cid) == LANGUAGE_PORTUGUESE) then
		return glyph.descriptionPt
	end

	return glyph.description
end
