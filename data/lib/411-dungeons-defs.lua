-- Dungeon definitions and room templates. See doc/sistemas/54-dungeons.md and data/lib/410-dungeons.lua.
--
-- Room templates: top-left corner (x, y, z) of a 15 x 15 block drawn in the map editor. While a theme has no template for a room
-- type the built-in simple room (floor + walls) is used, so the dungeons already work without any template.
-- Room types: start, combat, elite, altar, boss. Example (when you draw them):
--
-- Dungeons.templates.crypt = {
--	start = {{x = 100, y = 100, z = 7}},
--	combat = {{x = 120, y = 100, z = 7}, {x = 140, y = 100, z = 7}},
--	boss = {{x = 160, y = 100, z = 7}}
-- }
-- REWARDS (def.rewards): exp and trainingMinutes (training time for the Drillmaster, x the reward of the difficulty) are given at once on the victory; the rest is drawn at the victory and comes in a backpack when the player is
-- teleported out. gold = {min, max} is always given; items = {{id, count (number or {min, max}), chance (%)}} and uniques = {{name (uniques.xml),
-- chance (%)}} are rolled one by one (the chance is multiplied by the reward of the difficulty). The NPC reads this table to tell the players.

-- Rotworm Lair: the first dungeon (level 8). Kill the rotworms and face the matriarch.
Dungeons.register({
	key = "rotworm",
	name = "Rotworm Lair",
	preset = "Rotworm Cave", -- cave of dirt and earth walls (data/dungeons/presets)
	size = {60, 60},
	monsters = {min = 26, max = 34},
	theme = "rotworm",
	tiers = {"normal"}, -- only the normal difficulty
	minLevel = 8,
	minPlayers = 1,
	maxPlayers = 4,
	spawns = {
		{name = "Rotworm", weight = 72},
		{name = "Cave Rat", weight = 20},
		{name = "Carrion Worm", weight = 8}
	},
	boss = {name = "Rotworm Matriarch"},
	requirements = {
		{type = "kills", amount = 14}
	},
	timeLimit = 25 * 60,
	cooldown = 0,
	rewards = {
		exp = 600,
		trainingMinutes = 8,
		gold = {150, 300},
		items = {
			{id = 7618, count = {1, 3}, chance = 60}, -- health potion
			{id = 7620, count = {1, 3}, chance = 50}, -- mana potion
			{id = 2666, count = {2, 5}, chance = 45}, -- meat
			{id = 2467, count = 1, chance = 20}, -- leather armor
			{id = 2482, count = 1, chance = 15}, -- studded helmet
			{id = 2478, count = 1, chance = 12}, -- brass legs
			{id = 2464, count = 1, chance = 8}, -- chain armor
			{id = 2509, count = 1, chance = 6} -- steel shield
		},
		uniques = {
			{name = "Rotbound Cap", chance = 6},
			{name = "Burrower's Boots", chance = 6},
			{name = "Wormgnaw Club", chance = 5},
			{name = "Gland Pendant", chance = 4},
			{name = "Matriarch's Fang", chance = 3}
		}
	}
})

-- Crypt of Ash: clear a number of monsters and wake two altars to open the way to the boss
Dungeons.register({
	key = "crypt",
	preset = "Crypt BSP", -- rooms and corridors (BSP) with cave floor and earth walls; the engine widens them for the blocking earth borders
	size = {80, 80},
	monsters = {min = 45, max = 60},
	name = "Crypt of Ash",
	theme = "crypt",
	minLevel = 50,
	minPlayers = 1,
	maxPlayers = 4,
	rooms = {min = 6, max = 9},
	perRoom = {min = 4, max = 7},
	spawns = {
		{name = "Ghoul", weight = 60},
		{name = "Mummy", weight = 25},
		{name = "Vampire", weight = 15}
	},
	boss = {name = "Ashen Lord Vaelor"},
	requirements = {
		{type = "kills", amount = 20},
		{type = "altars", amount = 2, label = "Altars awakened"}
	},
	timeLimit = 30 * 60,
	cooldown = 0,
	rewards = {
		exp = 50000,
		trainingMinutes = 20,
		gold = {300, 600},
		items = {
			{id = 2160, count = 1, chance = 25}, -- crystal coin
			{id = 7590, count = {1, 3}, chance = 40}, -- great mana potion
			{id = 7591, count = {1, 3}, chance = 40} -- great health potion
		},
		uniques = {
			{name = "Crypt Warden's Greaves", chance = 6},
			{name = "Cinderweave Robe", chance = 5},
			{name = "Ashcrypt Warhammer", chance = 4}
		}
	}
})

-- Keep of the Fallen: defeat the three guardians (elites) that hold the seals
Dungeons.register({
	key = "keep",
	preset = "Mixed Castle Test", -- rooms and corridors (BSP) with real walls, see doc/sistemas/54-dungeons.md
	size = {70, 70},
	monsters = {min = 45, max = 60},
	name = "Keep of the Fallen",
	theme = "crypt",
	minLevel = 80,
	minPlayers = 1,
	maxPlayers = 4,
	rooms = {min = 7, max = 10},
	perRoom = {min = 4, max = 6},
	spawns = {
		{name = "Skeleton Warrior", weight = 50},
		{name = "Banshee", weight = 30},
		{name = "Necromancer", weight = 20}
	},
	elite = {name = "Demon Skeleton", count = 3},
	boss = {name = "Fallen Warden Kaldrak"},
	requirements = {
		{type = "elites"}
	},
	timeLimit = 35 * 60,
	cooldown = 0,
	rewards = {
		exp = 90000,
		trainingMinutes = 30,
		gold = {600, 1200},
		items = {
			{id = 2160, count = {1, 2}, chance = 40}, -- crystal coin
			{id = 8473, count = {1, 3}, chance = 35} -- ultimate health potion
		},
		uniques = {
			{name = "Keepguard Helm", chance = 5},
			{name = "Oathbound Bulwark", chance = 4},
			{name = "Fallen Warden's Blade", chance = 3}
		}
	}
})
