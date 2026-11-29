-- Food buff system.
-- Eating no longer feeds the player (regeneration is permanent): every food gives a TEMPORARY BUFF instead.
-- Only one food buff is active at a time (category "Food"); eating another food replaces it. Buffs are cleared on logout/death.
-- The buff shows up in !buffs. Foods are sold by Donald (data/npc/Donald.xml, keep its shop_buyable in sync with FOOD_PRICES).
--
-- FOOD_BUFFS[itemid] = {
--     name, minutes,
--     attributes = {[CONDITION_PARAM_*] = value, ...}   -- applied as a CONDITION_ATTRIBUTES (skills, magic level, max hp/mana, dodge, exp, ...)
--     health = {gain, seconds}   -- health regeneration: +gain every `seconds`
--     mana   = {gain, seconds}   -- mana regeneration
--     text   = what the player sees in !buffs / on eating
--     say    = what the character says when eating
--     price  = gold price at Donald (nil = not sold)
-- }
-- Foods that are not in the table give the small generic buff FOOD_DEFAULT (minor health regen).

FOOD_SUBID = 8210
FOOD_CATEGORY = "Food"
FOOD_COOLDOWN = 2 * 60 -- seconds between two foods
FOOD_COOLDOWN_STORAGE = 8211 -- os.time() when the next food can be eaten

FOOD_DEFAULT = {name = "Light Meal", minutes = 10, health = {4, 3}, text = "+4 health every 3 seconds.", say = "Munch."}

FOOD_BUFFS = {
	[2789] = {name = "Brown Mushroom", minutes = 30, mana = {4, 3}, say = "Munch.",
		text = "+4 mana every 3 seconds.", price = 15},
	[2666] = {name = "Meat", minutes = 30, health = {10, 3}, say = "Munch.",
		text = "+10 health every 3 seconds.", price = 25},
	[2671] = {name = "Ham", minutes = 30, health = {20, 3}, say = "Chomp.",
		text = "+20 health every 3 seconds.", price = 60},
	[2674] = {name = "Red Apple", minutes = 30, attributes = {[CONDITION_PARAM_STAT_MAXHEALTH] = 80}, say = "Yum.",
		text = "+80 maximum health.", price = 40},
	[2684] = {name = "Carrot", minutes = 30, attributes = {[CONDITION_PARAM_SKILL_DISTANCE] = 3}, say = "Crunch.",
		text = "+3 distance skill.", price = 35},
	[2691] = {name = "Brown Bread", minutes = 30, attributes = {[CONDITION_PARAM_SKILL_SHIELD] = 5}, say = "Crunch.",
		text = "+5 shielding.", price = 30},
	[8840] = {name = "Raspberry", minutes = 30, attributes = {[CONDITION_PARAM_SKILL_MELEE] = 3}, say = "Yum.",
		text = "+3 melee skills.", price = 40},
	[2695] = {name = "Egg", minutes = 20, attributes = {[CONDITION_PARAM_STAT_MAGICLEVEL] = 2}, say = "Gulp.",
		text = "+2 magic level.", price = 120},
	[2667] = {name = "Fish", minutes = 30, attributes = {[CONDITION_PARAM_DODGE] = 3}, say = "Chomp.",
		text = "+3% dodge.", price = 90},
	[2696] = {name = "Cheese", minutes = 30, attributes = {[CONDITION_PARAM_EXPERIENCE] = 5}, say = "Smack.",
		text = "+5% experience.", price = 200},
	[2687] = {name = "Cookie", minutes = 30, attributes = {[CONDITION_PARAM_LOOT] = 5}, say = "Crunch.",
		text = "+5% loot chance.", price = 150},
	[2681] = {name = "Grapes", minutes = 30, attributes = {[CONDITION_PARAM_STAT_MAXMANA] = 80}, say = "Yum.",
		text = "+80 maximum mana.", price = 40},
	[2672] = {name = "Dragon Ham", minutes = 45, health = {30, 3}, attributes = {[CONDITION_PARAM_STAT_MAXHEALTH] = 100}, say = "Chomp.",
		text = "+30 health every 3 seconds and +100 maximum health."}
}

-- shop_buyable string of Donald generated from the table above ("name,itemid,price;...")
function getFoodShopList()
	local ids = {}
	for itemid, food in pairs(FOOD_BUFFS) do
		if(food.price) then
			table.insert(ids, itemid)
		end
	end

	table.sort(ids, function(a, b) return FOOD_BUFFS[a].price < FOOD_BUFFS[b].price end)
	local parts = {}
	for _, itemid in ipairs(ids) do
		table.insert(parts, FOOD_BUFFS[itemid].name:lower() .. "," .. itemid .. "," .. FOOD_BUFFS[itemid].price)
	end

	return table.concat(parts, ";")
end

function doRemoveFoodConditions(cid)
	if(not isCreature(cid)) then
		return false
	end

	doRemoveCondition(cid, CONDITION_ATTRIBUTES, FOOD_SUBID)
	doRemoveCondition(cid, CONDITION_REGENERATION, FOOD_SUBID)
	return true
end

-- Gives the food buff of the item to the player (replacing any other food buff). Returns the food table.
function doPlayerEatFood(cid, itemid)
	local food = FOOD_BUFFS[itemid] or FOOD_DEFAULT
	local ticks = food.minutes * 60 * 1000

	addCreatureBuff(cid, {
		name = food.name, category = FOOD_CATEGORY, duration = ticks,
		description = food.text,
		onActivate = function(id)
			doRemoveFoodConditions(id)
			if(food.attributes) then
				local condition = createConditionObject(CONDITION_ATTRIBUTES, ticks, true, FOOD_SUBID)
				for param, value in pairs(food.attributes) do
					setConditionParam(condition, param, value)
				end

				doAddCondition(id, condition)
			end

			if(food.health or food.mana) then
				local condition = createConditionObject(CONDITION_REGENERATION, ticks, true, FOOD_SUBID)
				if(food.health) then
					setConditionParam(condition, CONDITION_PARAM_HEALTHGAIN, food.health[1])
					setConditionParam(condition, CONDITION_PARAM_HEALTHTICKS, food.health[2] * 1000)
				end

				if(food.mana) then
					setConditionParam(condition, CONDITION_PARAM_MANAGAIN, food.mana[1])
					setConditionParam(condition, CONDITION_PARAM_MANATICKS, food.mana[2] * 1000)
				end

				doAddCondition(id, condition)
			end
		end,
		onRemove = function(id)
			doRemoveFoodConditions(id)
		end
	})

	return food
end
