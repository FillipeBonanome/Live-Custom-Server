-- Gives the boss titles (data/lib/407-boss-titles.lua). onKill runs once for each creature that damaged the dying monster, with the damage it dealt.
function onKill(cid, target, damage, flags, war)
	if(isPlayer(cid) and isMonster(target)) then
		BossTitles.onKill(cid, target, damage)
	end

	return true
end
