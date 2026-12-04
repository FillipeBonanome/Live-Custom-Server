-- Weekend events: every Saturday and Sunday (server time) one bonus is active, and everybody can see in advance which one comes next.
-- The schedule is a pure function of the date (rotation over WeekendEvents.list, one entry per weekend), so it needs no storage, survives
-- restarts, and players can see the bonus of the next weekends with !eventos. The multipliers are applied by the engine
-- (doSetEventRates: experience from monsters, loot rate, skill/magic level tries, chance of epic spawns) and are separate from the
-- invasion bonuses, so both can stack. Documentation: doc/sistemas/55-eventos-de-fim-de-semana.md
--
-- To change the rotation, edit WeekendEvents.list (order = order of the weekends). Option in config.lua: weekendEventsEnabled (default true).
-- Staff: /weekendevent <key|off|auto> forces an event now (until the next restart or "auto").

WeekendEvents = {
	list = {
		{key = "xp", name = "Double Experience", short = "2x XP", experience = 2, description = "Experience from monsters is doubled."},
		{key = "loot", name = "Double Loot", short = "2x Loot", loot = 2, description = "The loot rate of every monster is doubled."},
		{key = "skill", name = "Double Skills", short = "2x Skills", skill = 2, description = "Skill and magic level training is doubled."},
		{key = "epic", name = "Epic Hunt", short = "2x Epic creatures", epic = 2, description = "Twice as many epic creatures (more life, experience and loot, and the elemental gems) are born."},
	},

	-- staff override, kept in the global storage because every script state has its own copy of this table: "" = calendar, "off", or a key
	forcedStorage = 54800
}

local WEEKDAYS = {"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"}

function WeekendEvents.isEnabled()
	local value = getConfigValue("weekendEventsEnabled")
	return value == nil or value == true or value == "yes"
end

-- number of the local day (stable around daylight saving)
local function dayNumber(t)
	return math.floor(os.time({year = t.year, month = t.month, day = t.day, hour = 12, min = 0, sec = 0}) / 86400 + 0.5)
end

-- day number of the Saturday that opens the current (or the last) weekend
local function currentSaturday(now)
	return dayNumber(now) - (now.wday % 7) -- wday: Sunday = 1 ... Saturday = 7
end

local function entryOf(saturday)
	local list = WeekendEvents.list
	return list[math.floor(saturday / 7) % #list + 1]
end

function WeekendEvents.getForced()
	local value = getStorage(WeekendEvents.forcedStorage)
	if(type(value) == "string" and value:sub(1, 2) == "I:" and #value > 2) then
		return value:sub(3)
	end

	return nil
end

function WeekendEvents.setForced(value)
	doSetStorage(WeekendEvents.forcedStorage, value and ("I:" .. value) or "I:")
end

-- true during Saturday and Sunday
function WeekendEvents.isWeekend(now)
	now = now or os.date("*t")
	return now.wday == 7 or now.wday == 1
end

-- the entry active right now (nil outside the weekend or when disabled)
function WeekendEvents.getActive()
	if(not WeekendEvents.isEnabled()) then
		return nil
	end

	local forced = WeekendEvents.getForced()
	if(forced == "off") then
		return nil
	elseif(forced) then
		for _, entry in ipairs(WeekendEvents.list) do
			if(entry.key == forced) then
				return entry
			end
		end
	end

	local now = os.date("*t")
	if(not WeekendEvents.isWeekend(now)) then
		return nil
	end

	return entryOf(currentSaturday(now))
end

-- the entry of the nth coming weekend (1 = the next one that did not start yet), with the date of its Saturday
function WeekendEvents.getUpcoming(n)
	n = n or 1
	local now = os.date("*t")
	local saturday = currentSaturday(now) + 7 * n
	local days = saturday - dayNumber(now)
	local when = os.date("*t", os.time({year = now.year, month = now.month, day = now.day + days, hour = 12}))
	return entryOf(saturday), days, when
end

function WeekendEvents.describe(entry)
	return entry.name .. " (" .. entry.short .. "): " .. entry.description
end

-- lines for the !eventos window and the login message
function WeekendEvents.getLines(count)
	local lines = {}
	local active = WeekendEvents.getActive()
	if(active) then
		table.insert(lines, "ACTIVE NOW: " .. WeekendEvents.describe(active))
	else
		table.insert(lines, "No weekend event is active right now.")
	end

	for n = 1, count or 3 do
		local entry, days, when = WeekendEvents.getUpcoming(n)
		local date = string.format("%02d/%02d", when.day, when.month)
		local label = "Saturday " .. date .. " - Sunday"
		if(n == 1 and WeekendEvents.getActive() == nil) then
			label = "Next weekend (" .. label .. ", in " .. days .. " day" .. (days == 1 and "" or "s") .. ")"
		else
			label = "Weekend of " .. date
		end

		table.insert(lines, label .. ": " .. WeekendEvents.describe(entry))
	end

	return lines
end

-- puts the multipliers of the active entry in the engine (the engine holds the state, so every script state agrees).
-- Returns true when the active event changed.
function WeekendEvents.apply()
	local active = WeekendEvents.getActive()
	local want = {experience = (active and active.experience) or 1, loot = (active and active.loot) or 1,
		skill = (active and active.skill) or 1, epic = (active and active.epic) or 1}

	local now = getEventRates()
	if(math.abs(now.experience - want.experience) < 0.001 and math.abs(now.loot - want.loot) < 0.001 and
		math.abs(now.skill - want.skill) < 0.001 and math.abs(now.epic - want.epic) < 0.001) then
		return false
	end

	doSetEventRates(want.experience, want.loot, want.skill, want.epic)
	return true
end
