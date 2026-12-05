-- Slowly restores the stamina of the players who are inside a training area (runs once a minute).
-- Add one entry per area in TRAIN_STAMINA.areas: {from = {x, y, z}, to = {x, y, z}} (rectangle, from the lowest to the highest floor given).
local TRAIN_STAMINA = {
	minutesPerTick = 1, -- stamina minutes restored every tick (the event runs every 60 seconds)
	maxMinutes = 42 * 60, -- stamina cap of the game (42h)
	areas = {
		{from = {x = 161, y = 226, z = 6}, to = {x = 208, y = 259, z = 7}},
	}
}

local function inArea(pos, area)
	return pos.z >= math.min(area.from.z, area.to.z) and pos.z <= math.max(area.from.z, area.to.z)
		and pos.x >= math.min(area.from.x, area.to.x) and pos.x <= math.max(area.from.x, area.to.x)
		and pos.y >= math.min(area.from.y, area.to.y) and pos.y <= math.max(area.from.y, area.to.y)
end

function onThink(interval, lastExecution)
	if(#TRAIN_STAMINA.areas == 0) then
		return true
	end

	for _, pid in ipairs(getPlayersOnline()) do
		local pos = getCreaturePosition(pid)
		for _, area in ipairs(TRAIN_STAMINA.areas) do
			if(inArea(pos, area)) then
				local current = getPlayerStamina(pid)
				if(current < TRAIN_STAMINA.maxMinutes) then
					doPlayerSetStamina(pid, math.min(TRAIN_STAMINA.maxMinutes, current + TRAIN_STAMINA.minutesPerTick))
				end
				break
			end
		end
	end

	return true
end
