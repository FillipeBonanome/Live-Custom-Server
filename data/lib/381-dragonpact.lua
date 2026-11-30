-- Unlock of the secret Dragon Knight vocation: a Knight level 50+ on the account that killed 100 dragons (as a Knight).
-- The marks are achievements (achievements.xml: dragon_req_knight = level 50, dragon_req_slayer = 100 Dragon kills); this grants
-- "dragon_bond_pact" once both exist. The current player is checked directly too, because the achievement of the level that was
-- just reached may not exist yet.
DRAGON_PACT_LEVEL = 50

function checkDragonPact(cid, level)
	if(getPlayerAccountManager(cid) ~= MANAGER_NONE or hasPlayerAchievement(cid, "dragon_bond_pact")) then
		return
	end

	level = level or getPlayerLevel(cid)
	local knight = hasPlayerAchievement(cid, "dragon_req_knight") or (isInArray({4, 8}, getPlayerVocation(cid)) and level >= DRAGON_PACT_LEVEL)
	if(knight and hasPlayerAchievement(cid, "dragon_req_slayer")) then
		doPlayerAddAchievement(cid, "dragon_bond_pact")
	end
end
