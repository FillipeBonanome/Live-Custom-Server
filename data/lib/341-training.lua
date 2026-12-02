-- Training time (given by the "trainer" tasks of the Drillmaster NPC, see lib/340-tasks.lua and
-- data/npc/scripts/trainer_tasks.lua). The time is stored in seconds and converted by the NPC when the player asks to train:
-- every SECONDS_PER_TRY seconds of training = 1 skill try of the weapon the player is holding (no weapon = fist fighting).
-- Wands and rods train magic level: every try is worth MANA_PER_TRY mana spent (~ the ratio between the base cost of
-- a magic level, 1600 mana, and of a skill level, 50 tries).
--
-- NOTE: the WEAPON_* constants of data/lib/000-constant.lua are NOT the same as the ones of the server
-- (src/const.h: NONE 0, SWORD 1, CLUB 2, AXE 3, DIST 4, SHIELD 5, FIST 6, WAND 7, AMMO 8), so the numbers
-- of the server are used here. Also, the skill ids are not in the same order as the weapon types: club = 1 and sword = 2.

Training = {
	storageTime = 54400, -- seconds of training time stored
	storageDone = 54410, -- + id of the task in Tasks.order: 1 when the "once" task was already completed

	-- maximum training time stored (10 hours); rewards that would pass it are cut
	maxSeconds = 10 * 3600,

	secondsPerTry = 2,
	manaPerTry = 30,

	-- training weapon and shield together: each skill receives this fraction of the tries it would get alone
	-- (0.6 = 60% each, 120% in total; the old split in half was 0.5)
	bothFactor = 0.6,

	-- weapon type of the server (itemType.weaponType) -> skill id (SKILL_*), SKILL__MAGLEVEL for wands and rods
	weapons = {
		[1] = {skill = SKILL_SWORD, name = "sword fighting"},
		[2] = {skill = SKILL_CLUB, name = "club fighting"},
		[3] = {skill = SKILL_AXE, name = "axe fighting"},
		[4] = {skill = SKILL_DISTANCE, name = "distance fighting"},
		[7] = {skill = SKILL__MAGLEVEL, name = "magic level"}
	},
	fist = {skill = SKILL_FIST, name = "fist fighting"},
	shield = {skill = SKILL_SHIELD, name = "shield defending"}
}

function Training.getTime(cid)
	return math.max(0, getPlayerStorageValue(cid, Training.storageTime))
end

-- adds training time up to Training.maxSeconds (the excess is lost). Returns the seconds really added
function Training.addTime(cid, seconds)
	local current = Training.getTime(cid)
	local total = math.min(Training.maxSeconds, current + seconds)
	doPlayerSetStorageValue(cid, Training.storageTime, math.max(current, total))
	if(current + seconds > Training.maxSeconds) then
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "[Training] Your stored training time is at the limit of " .. Training.timeText(Training.maxSeconds) .. ". The excess was lost, spend it with Brannoc.")
	end

	return math.max(0, total - current)
end

function Training.isDone(cid, key)
	for i, k in ipairs(Tasks.order) do
		if(k == key) then
			return getPlayerStorageValue(cid, Training.storageDone + i) == 1
		end
	end

	return false
end

function Training.timeText(seconds)
	local minutes, secs = math.floor(seconds / 60), seconds % 60
	if(minutes > 0 and secs > 0) then
		return minutes .. " minutes and " .. secs .. " seconds"
	elseif(minutes > 0) then
		return minutes .. " minutes"
	end

	return secs .. " seconds"
end

-- what the player trains with the weapon in his hands: table {skill, name}
function Training.getType(cid)
	for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
		local item = getPlayerSlotItem(cid, slot)
		if(item.uid > 0) then
			local weapon = Training.weapons[getItemInfo(item.itemid).weaponType]
			if(weapon) then
				return weapon
			end
		end
	end

	return Training.fist
end

-- converts all the stored time. mode = "weapon" (default: the weapon in the hands), "shield" (only the shield skill) or "both"
-- (the weapon and the shield each receive Training.bothFactor of the tries, so training both is slower for each skill).
-- Returns tries (before the rate), skill name, tries after the server rate, mana spent (only when a wand or rod is trained)
-- (nil when there is no time stored)
function Training.use(cid, mode)
	local seconds = Training.getTime(cid)
	local tries = math.floor(seconds / Training.secondsPerTry)
	if(tries < 1) then
		return nil
	end

	-- the server rates (rateSkill / rateMagic of config.lua, plus the player stage) are applied, like in a normal hunt
	local function train(weapon, amount)
		if(weapon.skill == SKILL__MAGLEVEL) then
			local mana = amount * Training.manaPerTry
			doPlayerAddSpentMana(cid, mana, true)
			return math.floor(amount * (tonumber(getConfigValue("rateMagic")) or 1)), mana
		end

		doPlayerAddSkillTry(cid, weapon.skill, amount, true)
		return math.floor(amount * (tonumber(getConfigValue("rateSkill")) or 1))
	end

	local total, mana, name
	if(mode == "shield") then
		name = Training.shield.name
		total = train(Training.shield, tries)
	elseif(mode == "both") then
		local weapon = Training.getType(cid)
		local each = math.floor(tries * Training.bothFactor)
		local weaponTotal, weaponMana = 0, nil
		local shieldTotal = 0
		if(each > 0) then
			weaponTotal, weaponMana = train(weapon, each)
			shieldTotal = train(Training.shield, each)
		end
		name = weapon.name .. " and " .. Training.shield.name
		total, mana = weaponTotal + shieldTotal, weaponMana
	else
		local weapon = Training.getType(cid)
		name = weapon.name
		total, mana = train(weapon, tries)
	end

	-- keeps the odd second that did not complete a try
	doPlayerSetStorageValue(cid, Training.storageTime, seconds - tries * Training.secondsPerTry)
	return tries, name, total, mana
end
