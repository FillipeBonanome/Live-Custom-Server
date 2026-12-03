-- Altar of a dungeon: using it tells the owner of the instance (data/lib/410-dungeons.lua) that it was awakened.
function onUse(cid, item, fromPosition, itemEx, toPosition)
	local pos = fromPosition
	local slot = Dungeons.slotAt(pos)
	if(not slot) then
		return false
	end

	Dungeons.push("A," .. slot .. "," .. pos.x .. "," .. pos.y .. "," .. cid)
	return true
end
