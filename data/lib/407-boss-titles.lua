-- Boss titles: killing an invasion boss (see 390-invasions.lua, 393..398) gives the title "Bane of <boss>" (data/XML/titles.xml, custom)
-- to every player that dealt at least BossTitles.minDamagePercent % of the life of the boss, so a single hit is not enough.
-- When the player has all the boss titles of a tier he also gets the title of the tier; with all of them, the final one.
-- Called by the BossTitleKill creature event (data/creaturescripts/scripts/boss_title_kill.lua, registered on login).
-- Docs: doc/sistemas/48-titles.md

BossTitles = {
	minDamagePercent = 2,

	-- boss name = title id
	bosses = {
		["Chief Grumbak"] = "boss_chief_grumbak",
		["Fenrak Moonfang"] = "boss_fenrak_moonfang",
		["Queen Silkara"] = "boss_queen_silkara",
		["Warlord Ruzad"] = "boss_warlord_ruzad",
		["Captain Blackreef"] = "boss_captain_blackreef",
		["Empress Aethra"] = "boss_empress_aethra",
		["Forgemaster Brokk"] = "boss_forgemaster_brokk",
		["Hexlord Mokthar"] = "boss_hexlord_mokthar",
		["Hierarch Ssurrak"] = "boss_hierarch_ssurrak",
		["Titan Korg"] = "boss_titan_korg",
		["Vizier Khalzar"] = "boss_vizier_khalzar",
		["Glaciarch Vorthrax"] = "boss_glaciarch_vorthrax",
		["Iron Overseer Kragmor"] = "boss_iron_overseer_kragmor",
		["Necrarch Mortheus"] = "boss_necrarch_mortheus",
		["Nightmare Weaver Syrelith"] = "boss_nightmare_weaver_syrelith",
		["Pyrothane the Cinderlord"] = "boss_pyrothane_the_cinderlord",
		["Countess Sanguessa"] = "boss_countess_sanguessa",
		["Forgelord Vexmar"] = "boss_forgelord_vexmar",
		["Matriarch Ignaria"] = "boss_matriarch_ignaria",
		["Warlord Zhardakkan"] = "boss_warlord_zhardakkan",
		["Wyrmlord Azhrakar"] = "boss_wyrmlord_azhrakar",
		["Archfiend Zulkarath"] = "boss_archfiend_zulkarath",
		["Deathwyrm Nekhrazul"] = "boss_deathwyrm_nekhrazul",
		["Hellforged Overlord Malgorath"] = "boss_hellforged_overlord_malgorath",
	},

	-- title of the tier = the boss titles needed
	tiers = {
		{title = "conqueror_tier_1", needs = {"boss_chief_grumbak", "boss_fenrak_moonfang", "boss_queen_silkara", "boss_warlord_ruzad"}},
		{title = "conqueror_tier_2", needs = {"boss_captain_blackreef", "boss_empress_aethra", "boss_forgemaster_brokk", "boss_hexlord_mokthar", "boss_hierarch_ssurrak", "boss_titan_korg", "boss_vizier_khalzar"}},
		{title = "conqueror_tier_3", needs = {"boss_glaciarch_vorthrax", "boss_iron_overseer_kragmor", "boss_necrarch_mortheus", "boss_nightmare_weaver_syrelith", "boss_pyrothane_the_cinderlord"}},
		{title = "conqueror_tier_4", needs = {"boss_countess_sanguessa", "boss_forgelord_vexmar", "boss_matriarch_ignaria", "boss_warlord_zhardakkan", "boss_wyrmlord_azhrakar"}},
		{title = "conqueror_tier_5", needs = {"boss_archfiend_zulkarath", "boss_deathwyrm_nekhrazul", "boss_hellforged_overlord_malgorath"}},
	},

	finalTitle = "conqueror_all"
}

-- true when the player has all the titles of the list
local function hasAll(cid, ids)
	for _, id in ipairs(ids) do
		if(not hasPlayerTitle(cid, id)) then
			return false
		end
	end

	return true
end

-- the player `cid` dealt `damage` to the monster `target` that died
function BossTitles.onKill(cid, target, damage)
	local titleId = BossTitles.bosses[getCreatureName(target)]
	if(not titleId or damage <= 0) then
		return
	end

	local maxHealth = getCreatureMaxHealth(target)
	if(maxHealth > 0 and damage * 100 < maxHealth * BossTitles.minDamagePercent) then
		return
	end

	doPlayerAddTitle(cid, titleId)
	local everything = true
	for _, tier in ipairs(BossTitles.tiers) do
		if(hasAll(cid, tier.needs)) then
			doPlayerAddTitle(cid, tier.title)
		else
			everything = false
		end
	end

	if(everything) then
		doPlayerAddTitle(cid, BossTitles.finalTitle)
	end
end
