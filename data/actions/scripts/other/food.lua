-- Food gives a temporary buff (see data/lib/406-foods.lua) instead of feeding the player.
function onUse(cid, item, fromPosition, itemEx, toPosition)
	local food = doPlayerEatFood(cid, item.itemid)
	doCreatureSay(cid, food.say or "Munch.", TALKTYPE_ORANGE_1)
	doPlayerSendTextMessage(cid, MESSAGE_EVENT_ADVANCE, "[Food] " .. food.name .. " (" .. food.minutes .. " min): " .. food.text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	doRemoveItem(item.uid, 1)
	return true
end
