-- Unlock of the secret Blood Mage vocation: the account needs a Necromancer AND a Berserker level 50+.
-- The marks are level achievements (achievements.xml); this grants "blood_moon_pact" once both exist.
-- The current player is checked directly too, because the achievement of the level that was just reached may not exist yet.
BLOOD_PACT_LEVEL = 50

function checkBloodPact(cid, level)
	if(getPlayerAccountManager(cid) ~= MANAGER_NONE or hasPlayerAchievement(cid, "blood_moon_pact")) then
		return
	end

	level = level or getPlayerLevel(cid)
	local necromancer = hasPlayerAchievement(cid, "blood_req_necromancer") or (isNecromancer(cid) and level >= BLOOD_PACT_LEVEL)
	local berserker = hasPlayerAchievement(cid, "blood_req_berserker") or (isBerserker(cid) and level >= BLOOD_PACT_LEVEL)
	if(necromancer and berserker) then
		doPlayerAddAchievement(cid, "blood_moon_pact")
	end
end
