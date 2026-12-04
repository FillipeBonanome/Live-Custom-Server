-- Extended opcodes sent by the OTClient (only players using it receive the "ExtendedOpcode" event).
-- Standard Tibia clients never send them, so nothing here reaches them.
local OPCODE_DAMAGE_STATS = 100 -- client module game_damagestats
local OPCODE_ACHIEVEMENTS = 101 -- client module game_achievements (the server also pushes "U|name" when an achievement unlocks)
local OPCODE_TITLES = 102 -- client module game_titles (same push when a title unlocks)
local OPCODE_BUFFS = 103 -- client module game_buffs
local OPCODE_RARITY = 104 -- client module game_rarity (the containers are pushed by the server, see ProtocolGame::sendRarityContainer)
local OPCODE_AUTOLOOT = 105 -- client module game_autoloot
local OPCODE_REWARDED = 106 -- client module game_rewarded
local OPCODE_BESTIARY = 107 -- client module game_bestiary (categories and cards)
local OPCODE_PREY = 109 -- client module game_preywindow

-- The server drops a string above 8192 bytes in an extended opcode (NetworkMessage::putString), and the client then fails with
-- "InputMessage eof reached". A category with many creatures (the Bosses) is bigger than that, so it is sent in pages of at most
-- BESTIARY_PAGE_BYTES: "L|Name|page|pages" and the lines of the page. The client asks for the next page until the last one.
-- A category that fits in one message is sent as it always was, with no page numbers (old clients keep working with it).
local BESTIARY_PAGE_BYTES = 7000

local function sendBestiary(cid, buffer)
	local request, page = buffer, 0
	local base, number = buffer:match("^(category|.-)|(%d+)$")
	if(base) then
		request, page = base, tonumber(number)
	end

	local data = getPlayerBestiaryData(cid, request) or ""
	if(#data <= BESTIARY_PAGE_BYTES or not request:find("^category|")) then
		doPlayerSendExtendedOpcode(cid, OPCODE_BESTIARY, data)
		return
	end

	local lines = {}
	for line in data:gmatch("([^\n]*)\n") do
		table.insert(lines, line)
	end

	local title = lines[1] or "L|"
	local pages, current, size = {}, {}, 0
	for i = 2, #lines do
		if(size + #lines[i] + 1 > BESTIARY_PAGE_BYTES and #current > 0) then
			table.insert(pages, current)
			current, size = {}, 0
		end

		table.insert(current, lines[i])
		size = size + #lines[i] + 1
	end

	table.insert(pages, current)
	page = math.max(0, math.min(page, #pages - 1))
	doPlayerSendExtendedOpcode(cid, OPCODE_BESTIARY, title .. "|" .. page .. "|" .. #pages .. "\n" .. table.concat(pages[page + 1], "\n") .. "\n")
end

function onExtendedOpcode(cid, opcode, buffer)
	if(opcode == OPCODE_DAMAGE_STATS) then
		-- buffer "reset" clears the statistics of the session; anything else is a plain request
		if(buffer == "reset") then
			doPlayerResetDamageStats(cid)
		end

		doPlayerSendExtendedOpcode(cid, OPCODE_DAMAGE_STATS, getPlayerDamageStats(cid))
	elseif(opcode == OPCODE_ACHIEVEMENTS) then
		-- buffer: "overview" or "list|Category|Sub"
		doPlayerSendExtendedOpcode(cid, OPCODE_ACHIEVEMENTS, getPlayerAchievementData(cid, buffer))
	elseif(opcode == OPCODE_TITLES) then
		-- buffer: "overview", "list|Category", "equip|id" or "remove". The title can only be changed inside a protection zone
		-- (the same place of King Johnny, who changes it in the game).
		local action, argument = buffer:match("^(%a+)|?(.*)$")
		if(action == "equip" or action == "remove") then
			if(not getTilePzInfo(getCreaturePosition(cid))) then
				doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "You can only change your title inside a protection zone.")
			elseif(action == "remove") then
				doPlayerSetTitle(cid, "")
			elseif(not doPlayerSetTitle(cid, argument)) then
				doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "You do not have that title.")
			end

			buffer = "overview"
		end

		doPlayerSendExtendedOpcode(cid, OPCODE_TITLES, getPlayerTitleData(cid, buffer))
	elseif(opcode == OPCODE_BUFFS) then
		-- the active buffs of the player: "BUFFS|n" and one line per buff "name|stacks|secondsLeft|durationSeconds|description"
		local list = {}
		for _, buff in pairs(getCreatureBuffs(cid) or {}) do
			table.insert(list, buff)
		end

		table.sort(list, function(a, b) return a.timeLeft < b.timeLeft end)
		local function clean(text)
			return (tostring(text or ""):gsub("[|\r\n]", " "))
		end

		local lines = {"BUFFS|" .. #list}
		for _, buff in ipairs(list) do
			table.insert(lines, table.concat({clean(buff.name), buff.stacks or 1, buff.timeLeft or 0, buff.duration or 0, clean(buff.description)}, "|"))
		end

		doPlayerSendExtendedOpcode(cid, OPCODE_BUFFS, table.concat(lines, "\n"))
	elseif(opcode == OPCODE_RARITY) then
		-- the client asks for the rarity of the equipment slots (the containers are pushed by the server when they change)
		local parts = {}
		for slot = 1, 10 do
			local item = getPlayerSlotItem(cid, slot)
			if(item and item.uid > 0) then
				local code = getItemUnique(item.uid)
				if(code and code ~= "") then
					code = "unique"
				else
					code = (getItemRarity(item.uid) or ""):lower()
				end

				if(code ~= "") then
					table.insert(parts, slot .. "=" .. code)
				end
			end
		end

		doPlayerSendExtendedOpcode(cid, OPCODE_RARITY, "I|" .. table.concat(parts, ","))
	elseif(opcode == OPCODE_AUTOLOOT) then
		-- buffer: "overview" or one of the commands of !autoloot (add <id or name>, remove <id>, clear, rarity <name|off>, unique on|off,
		-- attribute add|remove <key>, ignore add|remove <id or name>, filters clear). The answer is always the full state.
		local allowed = {add = true, remove = true, clear = true, rarity = true, unique = true, attribute = true, ignore = true, filters = true}
		local word = buffer:match("^(%a+)")
		if(word and allowed[word]) then
			doPlayerAutoloot(cid, buffer)
		end

		doPlayerSendExtendedOpcode(cid, OPCODE_AUTOLOOT, getPlayerAutolootData(cid))
	elseif(opcode == OPCODE_REWARDED) then
		if(RewardedMonsters and RewardedMonsters.isEnabled()) then
			doPlayerSendExtendedOpcode(cid, OPCODE_REWARDED, RewardedMonsters.getClientData())
		end
	elseif(opcode == OPCODE_BESTIARY) then
		-- buffer: "overview", "category|Name" or "category|Name|page" (a long category is sent in pages)
		sendBestiary(cid, buffer)
	elseif(opcode == OPCODE_PREY) then
		if(Prey and Prey.isEnabled()) then
			doPlayerSendExtendedOpcode(cid, OPCODE_PREY, Prey.getClientData(cid))
		end
	end

	return true
end
