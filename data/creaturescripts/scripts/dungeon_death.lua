-- Registered on every monster of a dungeon when it is created (event "DungeonDeath"). The instance lives in the Lua state of the
-- globalevent, so the death goes through the shared storage inbox (see data/lib/410-dungeons.lua).
function onDeath(cid, corpse)
	local value = getCreatureStorage(cid, Dungeons.storage.creature)
	if(value > 0) then
		Dungeons.push("K," .. cid .. "," .. (value % 10))
	end

	return true
end
