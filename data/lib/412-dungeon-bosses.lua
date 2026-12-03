-- Bosses of the dungeons (one per dungeon, see data/lib/411-dungeons-defs.lua). They use the same library as the invasion bosses
-- (mechanics in data/lib/394-boss-spells.lua, AI in 391-monster-ai.lua, documentation in doc/sistemas/36-bosses.md and 54-dungeons.md).
-- The boss room is a 15 x 15 cell, so every area stays within 6 sqm of the boss (the tiles that do not exist are skipped).
--
--   Ashen Lord Vaelor       Crypt of Ash        Embers ─> Ashen Ward (shield) ─> Cinderstorm ─> Final Pyre
--   Fallen Warden Kaldrak   Keep of the Fallen  Vigil ─> Bastion (shield) ─> Siege ─> Last Oath

local BS, T, ready = BossSpell, DecisionTree, Cond.ready
local C = Cond

local function def(name, fn)
	BS.define(name, fn)
end

local function at(target)
	return getCreaturePosition(target)
end

local function shieldState(spell, nextState, exitSay, maxMs, tree)
	return {
		onEnter = function(monster)
			doCreatureCastSpell(monster, spell, true)
		end,
		onExit = function(monster)
			MonsterAI.setImmune(monster, false)
			MonsterAI.say(monster, exitSay)
			doSendMagicEffect(getCreaturePosition(monster), CONST_ME_MAGIC_RED)
		end,
		transitions = {
			{to = nextState, condition = C.all(C.inState(2000), C.noSummons())},
			{to = nextState, condition = C.inState(maxMs)}
		},
		tree = tree
	}
end

local function enrage(text, speed, final)
	return function(monster, target, memory)
		memory.rage = true
		if(final) then
			memory.final = true
		end

		MonsterAI.say(monster, text, TALKTYPE_MONSTER_YELL)
		if(speed and speed > 0) then
			doChangeSpeed(monster, speed)
		end

		doSendMagicEffect(getCreaturePosition(monster), CONST_ME_MAGIC_RED)
	end
end

-- entries = {{"Spell", chance[, extra condition]}, ...}: the first that rolls its chance and is ready is cast, otherwise the first
-- ready spell of `fallback`
local function rotation(entries, fallback)
	local node = T.priority(fallback)
	for i = #entries, 1, -1 do
		local entry = entries[i]
		local condition = C.all(C.chance(entry[2]), ready(entry[1]), entry[3] or function() return true end)
		node = T.branch(condition, T.action(entry[1]), node)
	end

	return node
end

-- ===========================================================================================================================
-- Ashen Lord Vaelor (Crypt of Ash, level 50+) - fire and death
-- ===========================================================================================================================
def("Vaelor Ash Rain", function(cid, mem)
	return BS.rain(cid, {count = mem.rage and 5 or 3, radius = 1, spread = 1, delay = 1500, interval = 400, combat = COMBAT_FIREDAMAGE, min = 55, max = 95, effect = CONST_ME_FIREAREA, ani = CONST_ANI_FIRE})
end)

def("Vaelor Cinder Cone", function(cid, mem, target)
	if(not target) then return false end
	return BS.cone(cid, at(target), {length = 6, turns = mem.rage and {0, 2} or {0}, delay = 1300, combat = COMBAT_FIREDAMAGE, min = 75, max = 125, effect = CONST_ME_FIREAREA})
end)

def("Vaelor Grave Call", function(cid)
	return BS.summon(cid, {{"Ghoul", 2}, {"Skeleton", 2}}, 6, CONST_ANI_DEATH)
end)

def("Vaelor Ash Ward", function(cid)
	BS.shield(cid, {{"Skeleton Warrior", 2}, {"Banshee", 1}}, "The ash protects its lord!", CONST_ANI_DEATH)
	BS.siphon(cid, {ticks = 12, percent = 0.4})
	return true
end)

def("Vaelor Ember Nova", function(cid)
	return BS.nova(cid, {radius = 6, safe = 2, delay = 2000, combat = COMBAT_FIREDAMAGE, min = 90, max = 140, effect = CONST_ME_FIREAREA})
end)

def("Vaelor Soul Chain", function(cid, mem)
	return BS.chain(cid, {hops = mem.rage and 5 or 3, radius = 1, delay = 800, hop = 5, combat = COMBAT_DEATHDAMAGE, min = 70, max = 115, effect = CONST_ME_MORTAREA, ani = CONST_ANI_DEATH})
end)

def("Vaelor Ash Field", function(cid)
	return BS.field(cid, {inner = 2, outer = 6, ticks = 6, interval = 1000, delay = 900, combat = COMBAT_FIREDAMAGE, min = 40, max = 70, effect = CONST_ME_FIREAREA})
end)

def("Vaelor Pyre Collapse", function(cid)
	BS.safeSpots(cid, {radius = 6, spots = 2, delay = 2600, combat = COMBAT_FIREDAMAGE, min = 150, max = 220, effect = CONST_ME_FIREAREA})
	BS.later(cid, 2900, function()
		BS.safeSpots(cid, {radius = 6, spots = 2, delay = 2200, combat = COMBAT_FIREDAMAGE, min = 110, max = 170, effect = CONST_ME_FIREAREA})
	end)
	return true
end)

MonsterAI.register("Ashen Lord Vaelor", {
	initialState = "Embers",
	globalCooldown = 2400,
	spells = {
		["Vaelor Ash Rain"] = {cooldown = 8000},
		["Vaelor Cinder Cone"] = {cooldown = 6500, range = 6},
		["Vaelor Grave Call"] = {cooldown = 20000, say = "Rise, my ashen servants!"},
		["Vaelor Ash Ward"] = {cooldown = 1000},
		["Vaelor Ember Nova"] = {cooldown = 14000, say = "BURN!"},
		["Vaelor Soul Chain"] = {cooldown = 12000, say = "Your souls are bound to the ash."},
		["Vaelor Ash Field"] = {cooldown = 18000},
		["Vaelor Pyre Collapse"] = {cooldown = 22000, say = "THE CRYPT FALLS WITH ME!"}
	},
	states = {
		Embers = {
			transitions = {{to = "AshenWard", condition = C.hpBelow(70)}},
			tree = rotation({{"Vaelor Grave Call", 30, C.summonsBelow(2)}, {"Vaelor Ember Nova", 25}, {"Vaelor Cinder Cone", 40}}, {"Vaelor Ash Rain", "Vaelor Cinder Cone"})
		},
		AshenWard = shieldState("Vaelor Ash Ward", "Cinderstorm", "My ward... shattered?!", 40000,
			rotation({{"Vaelor Ash Rain", 55}}, {"Vaelor Cinder Cone", "Vaelor Ash Rain"})),
		Cinderstorm = {
			onEnter = enrage("THE CINDERSTORM RISES!", 30),
			transitions = {{to = "FinalPyre", condition = C.hpBelow(25)}},
			tree = rotation({{"Vaelor Ember Nova", 30}, {"Vaelor Soul Chain", 35}, {"Vaelor Ash Field", 25}, {"Vaelor Grave Call", 25, C.summonsBelow(2)}, {"Vaelor Cinder Cone", 40}}, {"Vaelor Ash Rain", "Vaelor Cinder Cone"})
		},
		FinalPyre = {
			onEnter = enrage("NOTHING SURVIVES THE PYRE!", 30, true),
			tree = rotation({{"Vaelor Pyre Collapse", 100}, {"Vaelor Ember Nova", 40}, {"Vaelor Soul Chain", 40}, {"Vaelor Ash Field", 30}}, {"Vaelor Ash Rain", "Vaelor Cinder Cone"})
		}
	},
	onDeath = function(monster)
		doCreatureSay(monster, "The ash... returns to the ash...", TALKTYPE_MONSTER)
	end
})

-- ===========================================================================================================================
-- Fallen Warden Kaldrak (Keep of the Fallen, level 80+) - physical, death and ice
-- ===========================================================================================================================
def("Kaldrak Shield Bash", function(cid, mem, target)
	if(not target) then return false end
	return BS.leap(cid, at(target), {radius = 2, delay = 1400, combat = COMBAT_PHYSICALDAMAGE, min = 110, max = 170, effect = CONST_ME_GROUNDSHAKER})
end)

def("Kaldrak Iron Waves", function(cid, mem)
	return BS.waves(cid, {bands = {{1, 2}, {3, 4}, {5, 6}}, reverse = mem.rage and true or false, delay = 1300, interval = 650, combat = COMBAT_PHYSICALDAMAGE, min = 90, max = 140, effect = CONST_ME_GROUNDSHAKER})
end)

def("Kaldrak Oathbound", function(cid, mem)
	return BS.tether(cid, {pairs = mem.rage and 2 or 1, mode = "together", distance = 4, time = 5000, combat = COMBAT_DEATHDAMAGE, min = 220, max = 320, effect = CONST_ME_MORTAREA, ani = CONST_ANI_DEATH})
end)

def("Kaldrak Spear Lanes", function(cid, mem, target)
	if(not target) then return false end
	return BS.lanes(cid, at(target), {offsets = {-3, 0, 3}, length = 6, delay = 1400, combat = COMBAT_PHYSICALDAMAGE, min = 90, max = 150, effect = CONST_ME_HITAREA})
end)

def("Kaldrak Verdict", function(cid, mem)
	return BS.stack(cid, {count = mem.final and 2 or 1, radius = 2, follow = 2600, delay = 1000, total = 950, maxEach = 420, combat = COMBAT_ICEDAMAGE, effect = CONST_ME_ICEAREA})
end)

def("Kaldrak Call Garrison", function(cid)
	return BS.summon(cid, {{"Skeleton Warrior", 2}, {"Necromancer", 1}}, 6, CONST_ANI_DEATH)
end)

def("Kaldrak Bastion", function(cid)
	BS.shield(cid, {{"Demon Skeleton", 2}, {"Skeleton Warrior", 2}}, "The bastion holds! Guards, to me!", CONST_ANI_DEATH)
	BS.siphon(cid, {ticks = 16, percent = 0.4})
	return true
end)

def("Kaldrak Fallen Oath", function(cid)
	BS.beam(cid, {arms = 2, steps = 12, width = 3, length = 6, interval = 450, delay = 1000, combat = COMBAT_DEATHDAMAGE, min = 100, max = 150, effect = CONST_ME_MORTAREA})
	BS.later(cid, 1500, function()
		BS.field(cid, {inner = 3, outer = 6, ticks = 5, interval = 1000, delay = 800, combat = COMBAT_ICEDAMAGE, min = 45, max = 75, effect = CONST_ME_ICEAREA})
	end)
	return true
end)

MonsterAI.register("Fallen Warden Kaldrak", {
	initialState = "Vigil",
	globalCooldown = 2300,
	spells = {
		["Kaldrak Shield Bash"] = {cooldown = 8000, range = 7},
		["Kaldrak Iron Waves"] = {cooldown = 11000, say = "Hold the line!"},
		["Kaldrak Oathbound"] = {cooldown = 16000, say = "Bound by oath!"},
		["Kaldrak Spear Lanes"] = {cooldown = 7000, range = 7},
		["Kaldrak Verdict"] = {cooldown = 17000, say = "The warden passes judgement!"},
		["Kaldrak Call Garrison"] = {cooldown = 20000, say = "Garrison, awake!"},
		["Kaldrak Bastion"] = {cooldown = 1000},
		["Kaldrak Fallen Oath"] = {cooldown = 24000, say = "FALLEN, BUT NEVER BROKEN!"}
	},
	states = {
		Vigil = {
			transitions = {{to = "Bastion", condition = C.hpBelow(72)}},
			tree = rotation({{"Kaldrak Oathbound", 25, C.playersAround(2, 12)}, {"Kaldrak Call Garrison", 30, C.summonsBelow(2)}, {"Kaldrak Iron Waves", 30}, {"Kaldrak Spear Lanes", 40}}, {"Kaldrak Shield Bash", "Kaldrak Spear Lanes"})
		},
		Bastion = shieldState("Kaldrak Bastion", "Siege", "The bastion... falls!", 45000,
			rotation({{"Kaldrak Spear Lanes", 50}}, {"Kaldrak Shield Bash", "Kaldrak Spear Lanes"})),
		Siege = {
			onEnter = enrage("THE SIEGE BEGINS!", 30),
			transitions = {{to = "LastOath", condition = C.hpBelow(30)}},
			tree = rotation({{"Kaldrak Verdict", 35}, {"Kaldrak Oathbound", 30, C.playersAround(2, 12)}, {"Kaldrak Iron Waves", 35}, {"Kaldrak Call Garrison", 20, C.summonsBelow(2)}, {"Kaldrak Spear Lanes", 40}}, {"Kaldrak Shield Bash", "Kaldrak Spear Lanes"})
		},
		LastOath = {
			onEnter = enrage("I SWORE AN OATH... AND YOU WILL NOT PASS!", 30, true),
			tree = rotation({{"Kaldrak Fallen Oath", 100}, {"Kaldrak Verdict", 40}, {"Kaldrak Oathbound", 35, C.playersAround(2, 12)}, {"Kaldrak Iron Waves", 40}}, {"Kaldrak Shield Bash", "Kaldrak Spear Lanes"})
		}
	},
	onDeath = function(monster)
		doCreatureSay(monster, "My watch... is over...", TALKTYPE_MONSTER)
	end
})

-- ===========================================================================================================================
-- Rotworm Matriarch (Rotworm Lair, level 8) - earth. A gentle boss for the first levels: slow and clear telegraphs, low damage, no shield.
--   Nest ─> Frenzy (vida < 45%, +30 de velocidade)
-- ===========================================================================================================================
def("Matriarch Acid Spit", function(cid, mem)
	return BS.rain(cid, {count = mem.rage and 3 or 2, radius = 1, spread = 1, delay = 2000, interval = 600, combat = COMBAT_EARTHDAMAGE, min = 10, max = 22, effect = CONST_ME_POISONAREA, ani = CONST_ANI_POISON})
end)

def("Matriarch Burrow Quake", function(cid)
	return BS.nova(cid, {radius = 4, safe = 1, delay = 2400, combat = COMBAT_EARTHDAMAGE, min = 12, max = 25, effect = CONST_ME_GROUNDSHAKER})
end)

def("Matriarch Brood Call", function(cid)
	return BS.summon(cid, {{"Rotworm", 2}}, 4, CONST_ANI_POISON)
end)

MonsterAI.register("Rotworm Matriarch", {
	initialState = "Nest",
	globalCooldown = 3500,
	spells = {
		["Matriarch Acid Spit"] = {cooldown = 9000},
		["Matriarch Burrow Quake"] = {cooldown = 15000, say = "Skrrrreeee!"},
		["Matriarch Brood Call"] = {cooldown = 24000, say = "My brood, to me!"}
	},
	states = {
		Nest = {
			transitions = {{to = "Frenzy", condition = C.hpBelow(45)}},
			tree = rotation({{"Matriarch Brood Call", 30, C.summonsBelow(2)}, {"Matriarch Burrow Quake", 25}}, {"Matriarch Acid Spit"})
		},
		Frenzy = {
			onEnter = enrage("SKRREEEEEE!", 30),
			tree = rotation({{"Matriarch Burrow Quake", 35}, {"Matriarch Brood Call", 25, C.summonsBelow(2)}}, {"Matriarch Acid Spit"})
		}
	},
	onDeath = function(monster)
		doCreatureSay(monster, "The nest... falls...", TALKTYPE_MONSTER)
	end
})
