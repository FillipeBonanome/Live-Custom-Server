function isSorcerer(cid)
	return isInArray({1, 5}, getPlayerVocation(cid))
end

function isDruid(cid)
	return isInArray({2, 6}, getPlayerVocation(cid))
end

function isPaladin(cid)
	return isInArray({3, 7}, getPlayerVocation(cid))
end

function isKnight(cid)
	return isInArray({4, 8}, getPlayerVocation(cid))
end

function isCleric(cid)
	return isInArray({9, 10}, getPlayerVocation(cid))
end

function isNecromancer(cid)
	return isInArray({11, 12}, getPlayerVocation(cid))
end

function isBerserker(cid)
	return isInArray({15, 16}, getPlayerVocation(cid))
end

function isAssassin(cid)
	return isInArray({13, 14}, getPlayerVocation(cid))
end

function isArcher(cid)
	return isInArray({17, 18}, getPlayerVocation(cid))
end

function isGeomancer(cid)
	return isInArray({19, 20}, getPlayerVocation(cid))
end

function isBloodMage(cid)
	return isInArray({21, 22}, getPlayerVocation(cid))
end

function isDragonKnight(cid)
	return isInArray({23, 24}, getPlayerVocation(cid))
end

function isHydromancer(cid)
	return isInArray({25, 26}, getPlayerVocation(cid))
end

function isMonk(cid)
	return isInArray({27, 28}, getPlayerVocation(cid))
end

function isBard(cid)
	return isInArray({29, 30}, getPlayerVocation(cid))
end

function isSpiritblade(cid)
	return isInArray({31, 32}, getPlayerVocation(cid))
end

function isHunter(cid)
	return isInArray({33, 34}, getPlayerVocation(cid))
end

function isRookie(cid)
	return isInArray({0}, getPlayerVocation(cid))
end
