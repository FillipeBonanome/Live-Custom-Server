-- Food gives a temporary buff (see data/lib/406-foods.lua) instead of feeding the player.
function onUse(cid, item, fromPosition, itemEx, toPosition)
	-- cooldown between foods (storage holds the os.time() when the next food can be eaten)
	local remaining = (tonumber(getPlayerStorageValue(cid, FOOD_COOLDOWN_STORAGE)) or -1) - os.time()
	if(remaining > 0) then
		doPlayerSendCancel(cid, "You must wait " .. math.ceil(remaining) .. " seconds to eat another food.")
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
		return true
	end

	doCreatureSetStorage(cid, FOOD_COOLDOWN_STORAGE, os.time() + FOOD_COOLDOWN)
	local food = doPlayerEatFood(cid, item.itemid)
	doCreatureSay(cid, food.say or "Munch.", TALKTYPE_ORANGE_1)
	doPlayerSendTextMessage(cid, MESSAGE_EVENT_ADVANCE, "[Food] " .. food.name .. " (" .. food.minutes .. " min): " .. food.text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	doRemoveItem(item.uid, 1)
	return true
end
