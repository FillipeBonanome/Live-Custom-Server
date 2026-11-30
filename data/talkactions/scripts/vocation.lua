-- !vocation <name>
-- Shows the information of a vocation in a text dialog.
-- Without a name, shows the vocation of the player.
local descriptions = {
	[0] = "Starting character without a vocation.",
	[1] = "Glass cannon mage. Masters fire, energy and death magic and deals heavy ranged damage, but has low health.",
	[2] = "Nature mage. Uses ice and earth magic for damage and has the strongest healing spells for himself and allies.",
	[3] = "Ranged fighter. Shoots from a distance with high precision and also uses holy magic.",
	[4] = "Frontline warrior. Very resistant, with the most health and the strongest melee attacks, but almost no mana.",
	[5] = "Promoted Sorcerer. More regeneration and less loss on death, with the same destructive magic.",
	[6] = "Promoted Druid. More regeneration and less loss on death, with stronger healing and nature magic.",
	[7] = "Promoted Paladin. Deadlier at range and more resistant, with less loss on death.",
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
	[24] = "Promoted Dragon Knight. More regeneration and less loss on death."
}

local function findVocation(name)
	name = name:lower()
	local partial
	for id = 0, 30 do
		local info = getVocationInfo(id)
		if(info) then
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

function onSay(cid, words, param, channel)
	local info
	if(param == "") then
		info = getVocationInfo(getPlayerVocation(cid))
	else
		info = findVocation(param)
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
