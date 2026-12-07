-- !vocation <name>
-- Shows the information of a vocation in a text dialog (client window game_vocationinfo).
-- Without a name, shows the vocation of the player.
-- !vocations
-- Lists the vocations with their description (client window game_vocations).
local descriptions = {
	[0] = "Starting character without a vocation.",
	[1] = "Glass cannon mage. Masters fire, energy and death magic and deals heavy ranged damage, but has low health.",
	[2] = "Nature mage. Uses ice and earth magic for damage and has the strongest healing spells for himself and allies.",
	[3] = "Holy crusader. Fights with any weapon (sword, axe, club, bow, crossbow), blesses it with holy damage on hit, builds Fervor with basic attacks and spends it on powerful finishers. Three Aspects (Wrath, Mercy, Vigil) change his role.",
	[4] = "Frontline warrior. Very resistant, with the most health and the strongest melee attacks, but almost no mana.",
	[5] = "Promoted Sorcerer. More regeneration and less loss on death, with the same destructive magic.",
	[6] = "Promoted Druid. More regeneration and less loss on death, with stronger healing and nature magic.",
	[7] = "Promoted Paladin. More regeneration, more resistant and with less loss on death, plus the exclusive Avenging Wrath and Divine Bulwark.",
	[8] = "Promoted Knight. Even tougher in melee and with less loss on death.",
	[9] = "Holy support mage. Heals and buffs the group while hurting enemies with medium damage and medium range.",
	[10] = "Promoted Cleric. More regeneration, less loss on death and exclusive holy spells.",
	[11] = "Summoner mage. Raises undead minions from corpses and souls and fights alongside them with death and poison magic.",
	[12] = "Promoted Necromancer. More regeneration, less loss on death and exclusive spells: Soul Siphon, Bone Abomination, Corpse Explosion and Army of the Dead.",
	[13] = "Dual wielding duelist. Swords only, low health and good mana. Builds Momentum with fast strikes, poison, bleeding and shadow steps, then finishes with Execute. Cannot drink great or ultimate health potions (spirit potions only).",
	[14] = "Promoted Assassin. More regeneration, less loss on death and exclusive spells: Thousand Cuts, Death Mark, Phantom Clones and Night Veil.",
	[15] = "Axe warrior. Uses two-handed weapons, even with a shield. Spells cost health instead of mana, he has life leech and gains Fury (axe skill) with every spell. The lower his health, the more physical damage he deals.",
	[16] = "Promoted Berserker. More regeneration, less loss on death and exclusive spells: Earthshatter, Blood Frenzy, Titan's Wrath and Undying Rage.",
	[17] = "Elemental bowman. Bow and arrows only. Chooses an enchantment (fire, poison, ice or energy) and every spell changes its element and its effect with it: burning, venom stacks, frost, shocks and elemental reactions. Rain of Arrows, Piercing Arrow and Convergence are his trademark. Cannot drink great or ultimate health potions (spirit potions only).",
	[18] = "Promoted Archer. More regeneration, less loss on death and exclusive spells: Arrow Tempest (ricocheting arrow), Elemental Avatar, Spirit Falcon and Perfect Shot.",
	[19] = "Tank mage in heavy armor. Clubs only. Most spells are physical (Stone Strike, Tremor Wave, Fissure) and he raises crystals to shape the battlefield. A gem in the ammo slot (violet, yellow, green, red or blue) turns half of his damage into that element and Stone Skin protects him against it.",
	[20] = "Promoted Geomancer. More regeneration and less loss on death.",
	[23] = "Secret vocation. Sword and shield bruiser with more melee damage than the Knight, but his heals are slow (healing over time). From level 20 he binds himself to an elemental dragon (fire, ice, poison or death) and every spell changes its element and effect; at level 50 he can turn into that dragon. Cannot drink great or ultimate health potions.",
	[24] = "Promoted Dragon Knight. More regeneration and less loss on death.",
	[21] = "Secret vocation. A physical caster at range that pays for its spells with health. Bleeds enemies, spills blood puddles and drinks them to build Satiety, which makes every spell stronger. Below 40% health he enters a frenzy with more damage and leech.",
	[22] = "Promoted Blood Mage. More regeneration, less loss on death, more bleeding stacks and exclusive spells.",
	[25] = "Secret vocation. A water support that controls the battlefield: pushes, pulls and swaps enemies, exhausts them and stacks Drowning. The only class that deals drown damage. Low damage, but light heals for himself and his allies.",
	[26] = "Promoted Hydromancer. More regeneration, less loss on death, more Drowning stacks and exclusive spells.",
	[27] = "Secret vocation. A bare-handed technician: fists only, no weapons. Chains different strikes to build Combo points and spends them on a finisher (Dragon Fist, Hundred Fists). Switches between the Tiger (damage, pushes), Crane (defense) and Dragon (heals) stances.",
	[28] = "Promoted Monk. More regeneration, less loss on death, one more Combo point (6) and exclusive spells.",
	[29] = "Secret vocation. A support of songs that also hurts. Plays one song at a time (buffs the party, pulses damage on the enemies and builds Tempo that makes his verses stronger), with physical, holy and death verses, light heals and an instrument as a wand.",
	[30] = "Promoted Bard. More regeneration, less loss on death, two songs at once, a wider radius, more Tempo and exclusive spells.",
	[31] = "Secret vocation. A swordsman who fights beside spirit blades: floating swords that strike on their own every 2 seconds. His spells command the blades (volley, lance, dance, shatter) and he can bless them with holy damage. Physical and holy.",
	[32] = "Promoted Spiritblade. More regeneration, less loss on death, 5 blades instead of 3 and exclusive spells.",
	[33] = "Secret vocation. A hunter of traps and one tamed pet. Lays traps that spring on monsters (snare, spike, frost, fire, poison, shock, lure, blast), marks a prey for extra damage and Focus, and tames a weakened monster that grows with him and uses abilities on command. Bows, crossbows and spears.",
	[34] = "Promoted Hunter. More regeneration, less loss on death, 6 traps instead of 4, two marks at once and exclusive spells."
}

-- ratings (0 to 10) shown as a radar chart in the client window of !vocations. Order: ease of play, single target damage, area damage,
-- survivability, mobility, support. Judged from the vocation designs (doc/sistemas), the damage simulation of doc/sistemas/53-balanceamento.md
-- (DPS at level 100 against 1 and 5 enemies) and the mobility/support spells of each class. The promotion uses the rating of its base vocation.
local ratings = {
	[1]  = {8, 7, 10, 2, 3, 2},  -- Sorcerer: fire/energy/death burst, the best area damage, very fragile
	[2]  = {7, 5, 6, 5, 3, 9},   -- Druid: the strongest heals, ice/earth damage in the middle
	[3]  = {6, 6, 5, 6, 4, 4},   -- Paladin: any weapon, Fervor from basic attacks, Aspects, light group support
	[4]  = {9, 6, 7, 10, 3, 3},  -- Knight: most health and defense, simple to play
	[9]  = {6, 3, 5, 6, 3, 10},  -- Cleric: heals and buffs the group, half damage
	[11] = {4, 6, 4, 6, 3, 4},   -- Necromancer: summons (corpses and souls) to manage, they tank and deal damage
	[13] = {4, 10, 7, 3, 10, 1}, -- Assassin: highest burst, Shadow Step, dodge and leech, fragile
	[15] = {6, 7, 8, 7, 6, 1},   -- Berserker: pays with health, life leech, Savage Leap
	[17] = {4, 8, 8, 3, 6, 3},   -- Archer: enchantments and elemental reactions, Disengage
	[19] = {5, 5, 6, 9, 2, 5},   -- Geomancer: mage tank with crystals and stuns, slow
	[21] = {4, 4, 5, 6, 4, 2},   -- Blood Mage: health costs, bleeding and puddles, sustain
	[23] = {5, 6, 7, 8, 5, 4},   -- Dragon Knight: sword and shield, heals over time, Draconic Charge
	[25] = {4, 2, 3, 4, 5, 9},   -- Hydromancer: control (push, pull, exhaust), light heals, Current Rush
	[27] = {5, 7, 6, 6, 7, 2},   -- Monk: combos and stances (rhythm), Flying Step, medium defense
	[29] = {6, 5, 7, 3, 3, 9},   -- Bard: songs (aura on/off) and Tempo, physical/holy/death damage from pulses, party buffs
	[31] = {6, 7, 6, 6, 5, 3},   -- Spiritblade: sword plus blades that strike on their own, Blade Volley/Dance/Shatter
	[33] = {4, 6, 7, 6, 7, 5}    -- Hunter: traps, marks and a tamed pet (needs preparation, strong in controlled fights)
}

-- secret vocations: only listed/found for the players whose account unlocked the achievement (the promotion goes with its base)
local secrets = {
	[21] = "blood_moon_pact", [22] = "blood_moon_pact",
	[23] = "dragon_bond_pact", [24] = "dragon_bond_pact",
	[25] = "sea_serpent_pact", [26] = "sea_serpent_pact",
	[27] = "monk_pact", [28] = "monk_pact",
	[29] = "bard_pact", [30] = "bard_pact",
	[31] = "spiritblade_pact", [32] = "spiritblade_pact",
	[33] = "hunter_pact", [34] = "hunter_pact"
}

-- the highest vocation id of data/XML/vocations.xml: getVocationInfo warns in the console for an id that does not exist, so raise it when a vocation is added
local LAST_VOCATION = 34

-- how to unlock each secret vocation, sent as the last field of a locked line (keep in sync with data/XML/achievements.xml). No "|" here.
local unlockHints = {
	[21] = "Reach level 50 with a Necromancer and with a Berserker (any characters of this account).",
	[23] = "Reach level 50 with a Knight that has slain 100 Dragons.",
	[25] = "Slay 250 Sea Serpents (any character of this account).",
	[27] = "Reach fist fighting 50 with any character of this account.",
	[29] = "Reach magic level 50 with any character of this account.",
	[31] = "Reach sword fighting 60 with any character of this account.",
	[33] = "Reach distance fighting 50 with any character of this account."
}

local function isVisible(cid, id)
	local achievement = secrets[id]
	return not achievement or hasPlayerAchievement(cid, achievement)
end

local function findVocation(cid, name)
	name = name:lower()
	local partial
	for id = 0, LAST_VOCATION do
		local info = getVocationInfo(id)
		if(info and isVisible(cid, id)) then
			local vname = info.name:lower()
			if(vname == name) then
				return info
			end

			if(not partial and vname:find(name, 1, true)) then
				partial = info
			end
		end
	end

	return partial
end

-- "Vocation list", then one line per base vocation: id|name|promotedName|premium|current|description|promotedDescription|ratings|locked (always 9 fields: the client breaks with more)
-- A secret vocation that the account did not unlock is sent as "????" with the ratings (0 to 10) and, as its description, how to unlock it.
local function sendList(cid)
	local playerVocation = getPlayerVocation(cid)
	local lines = {"Vocation list"}
	local hints = {}
	for id = 1, LAST_VOCATION do
		local info = getVocationInfo(id)
		if(info and info.fromVocation == id) then
			local rates = table.concat(ratings[id] or {0, 0, 0, 0, 0, 0}, ",")
			if(isVisible(cid, id)) then
				local promoted = info.promotedVocation ~= id and info.promotedVocation > 0 and getVocationInfo(info.promotedVocation) or nil
				local current = (playerVocation == id or (promoted and playerVocation == promoted.id)) and 1 or 0
				table.insert(lines, table.concat({id, info.name, promoted and promoted.name or "", info.needPremium and 1 or 0, current,
					descriptions[id] or info.description, promoted and (descriptions[promoted.id] or promoted.description) or "",
					rates, 0}, "|"))
			else
				-- same 9 fields as before (an extra field breaks the client): the hint goes in the description, empty for a locked one until now
				table.insert(lines, table.concat({id, "????", "", 0, 0, unlockHints[id] or "", "", rates, 1}, "|"))
				table.insert(hints, "Secret vocation: " .. unlockHints[id])
			end
		end
	end

	doShowTextDialog(cid, 2161, table.concat(lines, "\n"))

	-- also in the console, in case the client window does not show the description of a locked vocation
	for _, hint in ipairs(hints) do
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_ORANGE, hint)
	end
end

function onSay(cid, words, param, channel)
	if(words == "!vocations") then
		sendList(cid)
		return true
	end

	local info
	if(param == "") then
		info = getVocationInfo(getPlayerVocation(cid))
	else
		info = findVocation(cid, param)
		if(not info) then
			doPlayerSendCancel(cid, "Vocation not found.")
			return true
		end
	end

	local lines = {
		"Vocation: " .. info.name,
		"Premium needed: " .. (info.needPremium and "yes" or "no"),
		"",
		descriptions[info.id] or info.description,
		"",
		"Per level:",
		"  Health: +" .. info.healthGain,
		"  Mana: +" .. info.manaGain,
		"  Capacity: +" .. info.capacity,
		"",
		"Regeneration:",
		"  Health: " .. info.healthGainAmount .. " every " .. info.healthGainTicks .. "s",
		"  Mana: " .. info.manaGainAmount .. " every " .. info.manaGainTicks .. "s",
		"",
		"Experience multiplier: " .. info.experienceMultiplier,
		"Death loss reduction: " .. info.lessLoss .. "%",
		"Attack speed: " .. info.attackSpeed .. "ms"
	}

	doShowTextDialog(cid, 2160, table.concat(lines, "\n"))
	return true
end
