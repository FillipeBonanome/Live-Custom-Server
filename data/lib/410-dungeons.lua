-- Dungeons: instanced, procedurally assembled dungeons. See doc/sistemas/54-dungeons.md (design, room templates, markers).
--
-- * A dungeon is a TREE of square rooms (cells of Dungeons.cell sqm) laid out on a grid. The first room is the START, the farthest
--   leaf is the BOSS room; some other rooms are special (elite / altar) depending on the requirement of the dungeon.
-- * Every room is stamped into a reserved slot of the map (Dungeons.base, OUTSIDE the real map, so nothing has to be reserved in the
--   editor). A room comes from a TEMPLATE drawn in the map (Dungeons.templates) or, when the theme has none for that room type, from
--   the built-in simple room builder (floor + wall ring), so the system works before any template exists.
-- * The boss room is closed by a gate until every requirement of the dungeon is complete (kills, elites, altars, clear).
-- * Up to Dungeons.slots instances run at once (one slot each).
--
-- LUA STATES: like the invasions, every kind of script has its own Lua state and tables are NOT shared. The state of the globalevent
-- "dungeons" (Dungeons.tick, every second) is the OWNER of all the instances (Dungeons.active). The other states (talkaction,
-- action, creaturescripts) talk to it through the global storage inbox (strings must start with "D:"). The instances live in memory:
-- a server restart closes them (login inside the dungeon area sends the player to the temple, see dungeon_login.lua).

Dungeons = {
	-- ---------------------------------------------------------------------------------------------------------------------------
	-- Geometry. base = top-left of slot 0; slots are laid in rows of slotCols, slotStride sqm apart. The default area is OUTSIDE the
	-- Styller map (2000x2000), a room is cell x cell sqm and the grid of one instance is gridW x gridH rooms.
	-- ---------------------------------------------------------------------------------------------------------------------------
	base = {x = 2100, y = 2100, z = 7},
	slots = 10,
	slotCols = 5,
	slotStride = 100,
	cell = 15,
	gridW = 6,
	gridH = 6,

	-- ---------------------------------------------------------------------------------------------------------------------------
	-- Rules
	-- ---------------------------------------------------------------------------------------------------------------------------
	-- the party leader starts the run for the members within joinRange sqm of the leader (same floor)
	joinRange = 8,
	-- seconds without any player inside before an instance that already started is closed (time to relog / !dungeon rejoin)
	emptyGrace = 120,
	-- seconds of the countdown between the death of the boss and the teleport out (a number over each player counts it down)
	victoryDelay = 10,
	-- more players, more monsters: +step per extra member
	playerScaleStep = 0.25,
	playerScaleMax = 2.0,
	-- access of the god char (and above): enters any dungeon with no restriction (level, players, cooldown) for tests
	godAccess = 4,

	-- difficulty tiers: density multiplies the monsters, reward multiplies exp and the chance of the item rewards
	tiers = {
		normal = {name = "Normal", density = 1.0, reward = 1.0, minLevelBonus = 0},
		hard = {name = "Hard", density = 1.4, reward = 1.5, minLevelBonus = 30},
		nightmare = {name = "Nightmare", density = 1.8, reward = 2.0, minLevelBonus = 60}
	},
	tierOrder = {"normal", "hard", "nightmare"},

	-- global storage (shared by all the states) and the creature storage that marks the monsters of an instance
	-- (value = (slot + 1) * 10 + kind; kind 1 = normal, 2 = elite, 3 = boss)
	storage = {inbox = 56800, active = 56801, status = 56810, creature = 56830, cooldown = 56850, daily = 56870, dailyDay = 56871, returnX = 56872, returnY = 56873, returnZ = 56874},

	-- how many dungeons a player can enter per day (the god char has no limit). The day changes at midnight of the server.
	dailyLimit = 6,
	-- the rewards of a victory come in this container (brown backpack) when the player is teleported out; uniques are announced to the server
	rewardBag = 1988,
	broadcastUniques = true,
	-- false: players enter only through the NPC (the god char can always use !dungeon enter)
	allowCommandEnter = false,
	-- action id of the altars (see data/actions/scripts/dungeon_altar.lua)
	altarActionId = 56900,

	-- ---------------------------------------------------------------------------------------------------------------------------
	-- Markers of the room TEMPLATES (action ids of items placed in the template; the marker items are never copied)
	-- ---------------------------------------------------------------------------------------------------------------------------
	markers = {
		doorN = 60001, doorE = 60002, doorS = 60003, doorW = 60004, -- opening tiles of each side of the room
		spawn = 60010, -- a normal monster may appear here
		elite = 60011, -- elite (mini boss) position
		boss = 60012, -- the boss appears here (boss room)
		altar = 60013, -- altar position
		arrive = 60014, -- where the players appear (start room)
		chest = 60015 -- reward chest (boss room)
	},

	-- ---------------------------------------------------------------------------------------------------------------------------
	-- Themes: item ids used by the room builder, the seals, the gate and the altars
	-- ---------------------------------------------------------------------------------------------------------------------------
	themes = {
		rotworm = {
			floor = 431, wall = 1049, seal = 1049, gate = 1049, altar = 1642, altarUsed = 1643, chest = 1740
		},
		crypt = {
			floor = 431, wall = 1049,
			seal = 1049, -- placed on the opening tiles of a TEMPLATE side that is not connected
			gate = 1049, -- closes the boss room until the requirements are complete
			altar = 1642, altarUsed = 1643,
			chest = 1740
		}
	},

	-- room templates: templates[theme][type] = {{x = , y = , z = }, ...}, top-left corner of the cell x cell block in the map. Types:
	-- start, boss, combat, elite, altar. Missing type = built-in builder. See data/lib/411-dungeons-rooms.lua.
	templates = {},

	list = {},
	active = {},
	closing = {}
}

Dungeons.sideName = {"N", "E", "S", "W"}
Dungeons.dx = {0, 1, 0, -1}
Dungeons.dy = {-1, 0, 1, 0}

local S = Dungeons.storage

local function cfg(key, default)
	local value = getConfigValue(key)
	if(value == nil) then
		return default
	end

	return value
end

local function split(text, separator)
	local pattern = "(.-)" .. separator:gsub("%p", "%%%0")
	local parts = {}
	for part in (text .. separator):gmatch(pattern) do
		table.insert(parts, part)
	end

	return parts
end

-- text in the global storage: the "D:" prefix keeps the engine from reading the text as a number
local function readText(key)
	local value = getStorage(key)
	if(type(value) == "string" and value:sub(1, 2) == "D:") then
		return value:sub(3)
	end

	return ""
end

local function writeText(key, text)
	doSetStorage(key, "D:" .. text)
end

local function opposite(side)
	return (side + 1) % 4 + 1
end

function Dungeons.isGod(cid)
	return getPlayerAccess(cid) >= Dungeons.godAccess
end

function Dungeons.isEnabled()
	return cfg("dungeonsEnabled", true) == true
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- Definitions
-- ---------------------------------------------------------------------------------------------------------------------------

-- def = {key, name, theme, minLevel, minPlayers, maxPlayers, rooms = {min, max}, perRoom = {min, max}, spawns = {{name, weight}},
--        elite = {name, count}, boss = {name}, requirements = {{type = "kills"|"elites"|"altars"|"clear", amount = n}},
--        timeLimit (s), cooldown (hours, 0 = none), rewards = {exp, items = {{id, count, chance}}}}
function Dungeons.register(def)
	def.key = def.key:lower()
	def.index = #Dungeons.list + 1
	def.rooms = def.rooms or {min = 6, max = 9}
	def.perRoom = def.perRoom or {min = 4, max = 7}
	def.minPlayers = def.minPlayers or 1
	def.maxPlayers = def.maxPlayers or 4
	def.minLevel = def.minLevel or 1
	def.cooldown = def.cooldown or 0
	def.timeLimit = def.timeLimit or 30 * 60
	def.requirements = def.requirements or {{type = "clear"}}
	table.insert(Dungeons.list, def)
end

function Dungeons.getDefinition(key)
	key = tostring(key):lower()
	for index, def in ipairs(Dungeons.list) do
		if(def.key == key or tostring(index) == key or def.name:lower() == key) then
			return def
		end
	end

	return nil
end

function Dungeons.getTier(key)
	return Dungeons.tiers[tostring(key or "normal"):lower()]
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- Geometry
-- ---------------------------------------------------------------------------------------------------------------------------

function Dungeons.slotOrigin(slot)
	local col = slot % Dungeons.slotCols
	local row = math.floor(slot / Dungeons.slotCols)
	return {x = Dungeons.base.x + col * Dungeons.slotStride, y = Dungeons.base.y + row * Dungeons.slotStride, z = Dungeons.base.z}
end

function Dungeons.cellOrigin(slot, gx, gy)
	local o = Dungeons.slotOrigin(slot)
	return {x = o.x + gx * Dungeons.cell, y = o.y + gy * Dungeons.cell, z = o.z}
end

-- slot (0 based) of a position inside the dungeon area, or nil
function Dungeons.slotAt(pos)
	if(not pos or pos.z ~= Dungeons.base.z) then
		return nil
	end

	local dx, dy = pos.x - Dungeons.base.x, pos.y - Dungeons.base.y
	if(dx < 0 or dy < 0) then
		return nil
	end

	local col, row = math.floor(dx / Dungeons.slotStride), math.floor(dy / Dungeons.slotStride)
	if(col >= Dungeons.slotCols) then
		return nil
	end

	local slot = row * Dungeons.slotCols + col
	if(slot >= Dungeons.slots) then
		return nil
	end

	if(dx % Dungeons.slotStride >= Dungeons.gridW * Dungeons.cell or dy % Dungeons.slotStride >= Dungeons.gridH * Dungeons.cell) then
		return nil
	end

	return slot
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- Layout (pure logic: no engine calls, so it can be tested outside the server)
-- ---------------------------------------------------------------------------------------------------------------------------

-- Grows a tree of `count` rooms on a gridW x gridH grid. Returns rooms = {{gx, gy, doors = {N, E, S, W}, dist, parent}}; rooms[1] is
-- the start. `rand(a, b)` is math.random-like.
function Dungeons.growLayout(count, gridW, gridH, rand)
	local occupied = {}
	local rooms = {}

	local function key(x, y)
		return x .. "," .. y
	end

	local function add(x, y, parent, side)
		local room = {gx = x, gy = y, doors = {false, false, false, false}, parent = parent, dist = 0}
		if(parent) then
			room.dist = rooms[parent].dist + 1
			rooms[parent].doors[side] = true
			room.doors[opposite(side)] = true
		end

		table.insert(rooms, room)
		occupied[key(x, y)] = #rooms
		return room
	end

	add(rand(1, gridW) - 1, rand(1, gridH) - 1)
	while(#rooms < count) do
		-- candidates: (room, side) pairs with a free neighbour cell. Recent rooms are favoured, which makes longer paths.
		local candidates = {}
		for index, room in ipairs(rooms) do
			for side = 1, 4 do
				local nx, ny = room.gx + Dungeons.dx[side], room.gy + Dungeons.dy[side]
				if(nx >= 0 and ny >= 0 and nx < gridW and ny < gridH and not occupied[key(nx, ny)]) then
					table.insert(candidates, {index, side})
					if(index >= #rooms - 1) then
						table.insert(candidates, {index, side})
						table.insert(candidates, {index, side})
					end
				end
			end
		end

		if(#candidates == 0) then
			break
		end

		local pick = candidates[rand(1, #candidates)]
		local parent = rooms[pick[1]]
		add(parent.gx + Dungeons.dx[pick[2]], parent.gy + Dungeons.dy[pick[2]], pick[1], pick[2])
	end

	return rooms
end

-- Gives every room its type. The boss is the farthest room (always a leaf of the tree); the other special rooms take the farthest
-- leaves, the rest are combat rooms. wanted = {elite = n, altar = n}
function Dungeons.assignTypes(rooms, wanted, rand)
	local children = {}
	for index, room in ipairs(rooms) do
		if(room.parent) then
			children[room.parent] = (children[room.parent] or 0) + 1
		end
	end

	local order = {}
	for index = 2, #rooms do
		table.insert(order, index)
	end

	table.sort(order, function(a, b)
		if(rooms[a].dist ~= rooms[b].dist) then
			return rooms[a].dist > rooms[b].dist
		end

		return a < b
	end)

	rooms[1].type = "start"
	if(#order == 0) then
		return rooms
	end

	rooms[order[1]].type = "boss"
	table.remove(order, 1)

	-- leaves first (dead ends are the natural place of an altar or an elite), then the other rooms
	local leaves, inner = {}, {}
	for _, index in ipairs(order) do
		table.insert(children[index] and inner or leaves, index)
	end

	local pool = {}
	for _, index in ipairs(leaves) do table.insert(pool, index) end
	for _, index in ipairs(inner) do table.insert(pool, index) end

	for _, kind in ipairs({"elite", "altar"}) do
		for _ = 1, wanted[kind] or 0 do
			local index = table.remove(pool, 1)
			if(not index) then
				break
			end

			rooms[index].type = kind
		end
	end

	for index = 2, #rooms do
		rooms[index].type = rooms[index].type or "combat"
	end

	return rooms
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- Stamping (owner state): builds a room in the map and returns its markers
-- ---------------------------------------------------------------------------------------------------------------------------

local function newMarkers()
	return {spawn = {}, elite = {}, boss = {}, altar = {}, arrive = {}, chest = {}, doors = {{}, {}, {}, {}}}
end

local function shuffle(list, rand)
	for i = #list, 2, -1 do
		local j = rand(1, i)
		list[i], list[j] = list[j], list[i]
	end

	return list
end

local function putItem(itemid, pos)
	return doCreateItem(itemid, 1, pos)
end

-- built-in room: floor, wall ring, 3 wide openings in the middle of the connected sides, spawn points on a regular grid
function Dungeons.buildSimpleRoom(theme, origin, room)
	local c = Dungeons.cell
	local mid = math.floor(c / 2)
	local markers = newMarkers()
	local function isDoor(side, i)
		return room.doors[side] and i >= mid - 1 and i <= mid + 1
	end

	for ty = 0, c - 1 do
		for tx = 0, c - 1 do
			local pos = {x = origin.x + tx, y = origin.y + ty, z = origin.z}
			local border = (tx == 0 or ty == 0 or tx == c - 1 or ty == c - 1)
			local opening = (ty == 0 and isDoor(1, tx)) or (tx == c - 1 and isDoor(2, ty)) or (ty == c - 1 and isDoor(3, tx)) or (tx == 0 and isDoor(4, ty))
			putItem(theme.floor, pos)
			if(border and not opening) then
				putItem(theme.wall, pos)
			end

			if(opening) then
				local side = (ty == 0 and 1) or (tx == c - 1 and 2) or (ty == c - 1 and 3) or 4
				table.insert(markers.doors[side], pos)
			elseif(not border and tx > 1 and ty > 1 and tx < c - 2 and ty < c - 2 and (tx - 2) % 3 == 0 and (ty - 2) % 3 == 0 and not (tx == mid and ty == mid)) then
				table.insert(markers.spawn, pos)
			end
		end
	end

	local center = {x = origin.x + mid, y = origin.y + mid, z = origin.z}
	markers.elite = {center}
	markers.boss = {center}
	markers.altar = {center}
	markers.arrive = {center}
	markers.chest = {{x = center.x, y = center.y - 2, z = center.z}}
	return markers
end

-- copies a room template (the cell x cell block at `source`) to `origin`
function Dungeons.stampTemplate(theme, source, origin, room)
	local c = Dungeons.cell
	local markers = newMarkers()
	local M = Dungeons.markers
	local doorSide = {[M.doorN] = 1, [M.doorE] = 2, [M.doorS] = 3, [M.doorW] = 4}
	local byMarker = {[M.spawn] = markers.spawn, [M.elite] = markers.elite, [M.boss] = markers.boss, [M.altar] = markers.altar,
		[M.arrive] = markers.arrive, [M.chest] = markers.chest}

	for ty = 0, c - 1 do
		for tx = 0, c - 1 do
			local from = {x = source.x + tx, y = source.y + ty, z = source.z}
			local to = {x = origin.x + tx, y = origin.y + ty, z = origin.z}
			local info = getTileInfo(from)
			if(type(info) == "table" and info.things > 0) then
				local sealed = false
				local isMarked = false
				local items = {}
				for stack = 0, info.things - 1 do
					local thing = getThingFromPos({x = from.x, y = from.y, z = from.z, stackpos = stack}, false)
					if(type(thing) == "table" and thing.uid > 0 and thing.itemid > 100 and not isCreature(thing.uid)) then
						local aid = thing.actionid
						if(doorSide[aid]) then
							local side = doorSide[aid]
							table.insert(markers.doors[side], to)
							sealed = not room.doors[side]
							isMarked = true
						elseif(byMarker[aid]) then
							table.insert(byMarker[aid], to)
							isMarked = true
						else
							table.insert(items, thing)
						end
					end
				end

				for _, thing in ipairs(items) do
					local count = thing.type > 0 and thing.type or 1
					local uid = doCreateItem(thing.itemid, count, to)
					if(thing.actionid > 0 and type(uid) == "number" and uid > 0) then
						doItemSetAttribute(uid, "aid", thing.actionid)
					end
				end

				if(sealed) then
					putItem(theme.seal, to)
				end
			end
		end
	end

	return markers
end

function Dungeons.stampRoom(inst, room)
	local theme = Dungeons.themes[inst.def.theme]
	local origin = Dungeons.cellOrigin(inst.slot, room.gx, room.gy)
	local templates = Dungeons.templates[inst.def.theme] and Dungeons.templates[inst.def.theme][room.type]
	if(templates and #templates > 0) then
		return Dungeons.stampTemplate(theme, templates[math.random(1, #templates)], origin, room)
	end

	return Dungeons.buildSimpleRoom(theme, origin, room)
end

-- removes everything the instance created in its slot (items, ground), queued so one tick does not do too much
function Dungeons.queueCleanup(inst)
	local queue = {}
	for _, room in ipairs(inst.rooms) do
		local o = Dungeons.cellOrigin(inst.slot, room.gx, room.gy)
		for ty = 0, Dungeons.cell - 1 do
			for tx = 0, Dungeons.cell - 1 do
				table.insert(queue, {x = o.x + tx, y = o.y + ty, z = o.z})
			end
		end
	end

	return {slot = inst.slot, queue = queue, index = 1}
end

local function cleanTile(pos)
	local info = getTileInfo(pos)
	if(type(info) ~= "table") then
		return
	end

	doCleanTile(pos, true)
	if(info.things > 0) then
		local ground = getThingFromPos({x = pos.x, y = pos.y, z = pos.z, stackpos = 0}, false)
		if(type(ground) == "table" and ground.uid > 0 and ground.itemid > 100 and not isCreature(ground.uid)) then
			doRemoveItem(ground.uid)
		end
	end
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- Any state: messages to the owner and status read
-- ---------------------------------------------------------------------------------------------------------------------------

function Dungeons.push(entry)
	writeText(S.inbox, readText(S.inbox) .. entry .. ";")
end

function Dungeons.isDungeonMonster(uid)
	return getCreatureStorage(uid, S.creature) > 0
end

function Dungeons.getActiveSlots()
	local text = readText(S.active)
	local list = {}
	if(text ~= "") then
		for _, part in ipairs(split(text, ",")) do
			list[tonumber(part)] = true
		end
	end

	return list
end

-- status text of a slot published by the owner: "name|tier|remaining|state|req1;req2|players"
function Dungeons.readStatus(slot)
	local text = readText(S.status + slot)
	if(text == "") then
		return nil
	end

	local f = split(text, "|")
	return {name = f[1], tier = f[2], endsAt = tonumber(f[3]), state = f[4], reqs = f[5], players = tonumber(f[6])}
end

function Dungeons.formatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function templePosition(cid)
	local pos = getTownTemplePosition(getPlayerTown(cid))
	if(type(pos) == "table" and pos.x and pos.x > 0) then
		return pos
	end

	return getPlayerMasterPos(cid)
end

-- where the player stood when the dungeon was started (player storages, so it survives a relog); falls back to the temple
function Dungeons.saveReturn(cid)
	local pos = getCreaturePosition(cid)
	doPlayerSetStorageValue(cid, S.returnX, pos.x)
	doPlayerSetStorageValue(cid, S.returnY, pos.y)
	doPlayerSetStorageValue(cid, S.returnZ, pos.z)
end

local function returnPosition(cid)
	local x, y, z = getPlayerStorageValue(cid, S.returnX), getPlayerStorageValue(cid, S.returnY), getPlayerStorageValue(cid, S.returnZ)
	if(x and x > 0 and y > 0 and z >= 0) then
		local pos = {x = x, y = y, z = z}
		if(not Dungeons.slotAt(pos)) then
			return pos
		end
	end

	return templePosition(cid)
end

function Dungeons.sendToTemple(cid)
	doTeleportThing(cid, returnPosition(cid))
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_TELEPORT)
end

-- Validates and queues an entry (any state). Returns true or false, message
-- ---------------------------------------------------------------------------------------------------------------------------
-- Daily limit (player storages, readable from any state)
-- ---------------------------------------------------------------------------------------------------------------------------

function Dungeons.today()
	return tonumber(os.date("%Y%m%d"))
end

-- dungeons the player already entered today
function Dungeons.getDailyUsed(cid)
	if(getPlayerStorageValue(cid, S.dailyDay) ~= Dungeons.today()) then
		return 0
	end

	return math.max(0, getPlayerStorageValue(cid, S.daily))
end

-- entries left today (nil = no limit, the god char)
function Dungeons.getDailyLeft(cid)
	if(Dungeons.isGod(cid)) then
		return nil
	end

	return math.max(0, Dungeons.dailyLimit - Dungeons.getDailyUsed(cid))
end

function Dungeons.addDailyUse(cid)
	local used = Dungeons.getDailyUsed(cid)
	doPlayerSetStorageValue(cid, S.dailyDay, Dungeons.today())
	doPlayerSetStorageValue(cid, S.daily, used + 1)
end

function Dungeons.requestEnter(cid, key, tierKey)
	if(not Dungeons.isEnabled()) then
		return false, "Dungeons are disabled."
	end

	local def = Dungeons.getDefinition(key)
	if(not def) then
		return false, "There is no dungeon with that name. Use !dungeon list."
	end

	local tier = Dungeons.getTier(tierKey)
	if(not tier) then
		return false, "Unknown difficulty. Use normal, hard or nightmare."
	end

	if(def.tiers) then
		local allowed = false
		for _, key in ipairs(def.tiers) do
			allowed = allowed or key == tierKey:lower()
		end

		if(not allowed) then
			return false, def.name .. " only has the difficulty: " .. table.concat(def.tiers, ", ") .. "."
		end
	end

	if(Dungeons.slotAt(getCreaturePosition(cid))) then
		return false, "You are already inside a dungeon."
	end

	local members = {cid}
	local leader = getPlayerParty(cid)
	if(leader) then
		if(leader ~= cid) then
			return false, "Only the party leader can start a dungeon."
		end

		members = {}
		local pos = getCreaturePosition(cid)
		for _, member in ipairs(getPartyMembers(cid) or {cid}) do
			local mp = getCreaturePosition(member)
			if(mp.z == pos.z and math.abs(mp.x - pos.x) <= Dungeons.joinRange and math.abs(mp.y - pos.y) <= Dungeons.joinRange) then
				table.insert(members, member)
			else
				doPlayerSendTextMessage(member, MESSAGE_STATUS_CONSOLE_BLUE, "Your party leader started a dungeon, but you were too far away to join.")
			end
		end
	end

	local god = Dungeons.isGod(cid)
	if(not god and #members < def.minPlayers) then
		return false, "This dungeon needs at least " .. def.minPlayers .. " player(s)."
	end

	if(not god and #members > def.maxPlayers) then
		return false, "This dungeon allows at most " .. def.maxPlayers .. " players."
	end

	local minLevel = def.minLevel + tier.minLevelBonus
	for _, member in ipairs(members) do
		if(Dungeons.isGod(member)) then
			-- no restrictions for the god char
		elseif(getPlayerLevel(member) < minLevel) then
			return false, getCreatureName(member) .. " needs level " .. minLevel .. " for " .. def.name .. " (" .. tier.name .. ")."
		end

		if(not Dungeons.isGod(member) and Dungeons.getDailyUsed(member) >= Dungeons.dailyLimit) then
			return false, getCreatureName(member) .. " already entered " .. Dungeons.dailyLimit .. " dungeons today. Come back tomorrow."
		end

		if(not Dungeons.isGod(member) and def.cooldown > 0) then
			local last = getPlayerStorageValue(member, S.cooldown + def.index)
			if(last > os.time()) then
				return false, getCreatureName(member) .. " must wait " .. Dungeons.formatTime(last - os.time()) .. " before entering " .. def.name .. " again."
			end
		end
	end

	local ids = {}
	for _, member in ipairs(members) do
		table.insert(ids, member)
	end

	Dungeons.push("E," .. def.key .. "," .. tierKey:lower() .. "," .. table.concat(ids, ","))
	return true, "Preparing " .. def.name .. " (" .. tier.name .. ")... it opens in a few seconds."
end

function Dungeons.requestRejoin(cid)
	Dungeons.push("J," .. cid)
end

-- leaving is done by the owner so the rewards of a victory can be delivered
function Dungeons.requestLeave(cid)
	Dungeons.push("L," .. cid)
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- Owner state: instances
-- ---------------------------------------------------------------------------------------------------------------------------

local function playersInside(inst)
	local list = {}
	for _, cid in ipairs(getPlayersOnline()) do
		if(Dungeons.slotAt(getCreaturePosition(cid)) == inst.slot) then
			table.insert(list, cid)
		end
	end

	return list
end

local function tell(inst, text, cls)
	for _, cid in ipairs(playersInside(inst)) do
		doPlayerSendTextMessage(cid, cls or MESSAGE_STATUS_CONSOLE_BLUE, text)
	end
end

local function weightedPick(spawns)
	local total = 0
	for _, s in ipairs(spawns) do
		total = total + (s.weight or 1)
	end

	local roll = math.random() * total
	for _, s in ipairs(spawns) do
		roll = roll - (s.weight or 1)
		if(roll <= 0) then
			return s.name
		end
	end

	return spawns[#spawns].name
end

local function spawnMob(inst, name, pos, kind, roomIndex)
	local uid = doCreateMonster(name, pos, false, false, false)
	if(type(uid) ~= "number") then
		return nil
	end

	registerCreatureEvent(uid, "DungeonDeath")
	doCreatureSetStorage(uid, S.creature, (inst.slot + 1) * 10 + kind)
	inst.mobs[uid] = {name = name, kind = kind, room = roomIndex}
	if(kind == 2) then
		inst.elitesTotal = inst.elitesTotal + 1
	end

	if(kind ~= 3) then
		inst.mobTotal = inst.mobTotal + 1
	end

	return uid
end

-- requirement progress: returns current, needed
function Dungeons.progress(inst, req)
	if(req.type == "kills") then
		return math.min(inst.kills, req.amount), req.amount
	elseif(req.type == "elites") then
		return inst.elitesKilled, inst.elitesTotal
	elseif(req.type == "altars") then
		return inst.altarsUsed, inst.altarsTotal
	end

	-- clear: every normal and elite monster
	return inst.mobTotal - inst.mobsAlive, inst.mobTotal
end

local reqLabels = {kills = "Monsters slain", elites = "Guardians defeated", altars = "Altars awakened", clear = "Monsters cleared"}

function Dungeons.requirementsText(inst)
	local parts = {}
	for _, req in ipairs(inst.def.requirements) do
		local cur, need = Dungeons.progress(inst, req)
		table.insert(parts, (req.label or reqLabels[req.type]) .. " " .. cur .. "/" .. need)
	end

	return table.concat(parts, ";")
end

function Dungeons.requirementsDone(inst)
	for _, req in ipairs(inst.def.requirements) do
		local cur, need = Dungeons.progress(inst, req)
		if(cur < need) then
			return false
		end
	end

	return true
end

local function publish(inst)
	local players = #playersInside(inst)
	writeText(S.status + inst.slot, table.concat({inst.def.name, inst.tier.name, inst.endsAt, inst.state, Dungeons.requirementsText(inst), players}, "|"))
end

local function publishActive()
	local list = {}
	for slot in pairs(Dungeons.active) do
		table.insert(list, slot)
	end

	writeText(S.active, table.concat(list, ","))
end

-- Generated dungeon (def.preset = a file of data/dungeons/presets): the engine builds the whole map of the slot (doDungeonGenerate) and
-- returns the start, the boss, the gate (a ring of tiles that closes the arena of the boss), spread points (elites, altars) and
-- monster points. def.size = {width, height} of the area (default 70 x 70), def.monsters = {min, max} (default 45 to 60).
function Dungeons.createGenerated(def, tier, tierKey, members, slot)
	local size = def.size or {70, 70}
	local origin = Dungeons.slotOrigin(slot)
	local result, err = doDungeonGenerate(def.preset, origin, size[1], size[2], math.random(1, 2000000000))
	if(not result) then
		doDungeonClear(origin, size[1], size[2])
		return nil, "The dungeon could not be built (" .. tostring(err) .. "). Try again."
	end

	local theme = Dungeons.themes[def.theme]
	local inst = {
		def = def, tier = tier, tierKey = tierKey, slot = slot, generated = true, origin = origin, size = size, members = {}, mobs = {},
		state = "running", startedAt = os.time(), endsAt = os.time() + def.timeLimit, kills = 0, elitesKilled = 0, elitesTotal = 0,
		altarsUsed = 0, altarsTotal = 0, mobTotal = 0, mobsAlive = 0, gate = {}, altars = {}, emptySince = nil, lastProgress = "",
		arrive = result.start, bossPos = result.boss
	}

	for _, pos in ipairs(result.gate) do
		putItem(theme.gate, pos)
		table.insert(inst.gate, pos)
	end

	local wanted = {elite = 0, altar = 0}
	for _, req in ipairs(def.requirements) do
		if(req.type == "elites") then
			wanted.elite = math.max(wanted.elite, (def.elite and def.elite.count) or 2)
		elseif(req.type == "altars") then
			wanted.altar = math.max(wanted.altar, req.amount or 2)
		end
	end

	-- the spread points go to the elites and the altars; the monster points exclude them
	local used = {}
	local function key(pos)
		return pos.x .. "," .. pos.y
	end

	local spots = {unpack(result.spots)}
	local function takeSpot()
		local pos = table.remove(spots, 1)
		if(pos) then
			used[key(pos)] = true
		end

		return pos
	end

	for _ = 1, wanted.elite do
		local pos = takeSpot()
		if(pos and def.elite and spawnMob(inst, def.elite.name, pos, 2, 0)) then
			inst.mobsAlive = inst.mobsAlive + 1
		end
	end

	for _ = 1, wanted.altar do
		local pos = takeSpot()
		if(pos) then
			local uid = putItem(theme.altar, pos)
			if(type(uid) == "number") then
				doItemSetAttribute(uid, "aid", Dungeons.altarActionId)
				inst.altars[pos.x .. "," .. pos.y] = {pos = pos, used = false}
				inst.altarsTotal = inst.altarsTotal + 1
			end
		end
	end

	local monsters = def.monsters or {min = 45, max = 60}
	local density = tier.density * math.min(Dungeons.playerScaleMax, 1 + Dungeons.playerScaleStep * (#members - 1))
	local amount = math.floor(math.random(monsters.min, monsters.max) * density + 0.5)
	local created = 0
	for _, pos in ipairs(result.spawns) do
		if(created >= amount) then
			break
		end

		if(not used[key(pos)] and spawnMob(inst, weightedPick(def.spawns), pos, 1, 0)) then
			inst.mobsAlive = inst.mobsAlive + 1
			created = created + 1
		end
	end

	Dungeons.active[slot] = inst
	publishActive()
	publish(inst)
	return inst
end

function Dungeons.create(def, tier, tierKey, members)
	local slot
	for index = 0, Dungeons.slots - 1 do
		if(not Dungeons.active[index] and not Dungeons.closing[index]) then
			slot = index
			break
		end
	end

	if(not slot) then
		return nil, "All the dungeons are busy right now, try again in a few minutes."
	end

	-- a dungeon with a preset is generated by the engine (caves, borders, decoration of the map editor); the others are rooms
	if(def.preset) then
		return Dungeons.createGenerated(def, tier, tierKey, members, slot)
	end

	-- layout
	local requirements = def.requirements
	local wanted = {elite = 0, altar = 0}
	for _, req in ipairs(requirements) do
		if(req.type == "elites") then
			wanted.elite = math.max(wanted.elite, (def.elite and def.elite.count) or 2)
		elseif(req.type == "altars") then
			wanted.altar = math.max(wanted.altar, req.amount or 2)
		end
	end

	local count = math.random(def.rooms.min, def.rooms.max)
	count = math.max(count, 2 + wanted.elite + wanted.altar)
	count = math.min(count, Dungeons.gridW * Dungeons.gridH)
	local rooms = Dungeons.growLayout(count, Dungeons.gridW, Dungeons.gridH, math.random)
	Dungeons.assignTypes(rooms, wanted, math.random)

	local inst = {
		def = def, tier = tier, tierKey = tierKey, slot = slot, rooms = rooms, members = {}, mobs = {}, state = "running",
		startedAt = os.time(), endsAt = os.time() + def.timeLimit, kills = 0, elitesKilled = 0, elitesTotal = 0, altarsUsed = 0,
		altarsTotal = 0, mobTotal = 0, mobsAlive = 0, gate = {}, altars = {}, emptySince = nil, lastProgress = ""
	}

	local density = tier.density * math.min(Dungeons.playerScaleMax, 1 + Dungeons.playerScaleStep * (#members - 1))
	local markers = {}
	for index, room in ipairs(rooms) do
		markers[index] = Dungeons.stampRoom(inst, room)
	end

	inst.markers = markers

	for index, room in ipairs(rooms) do
		local m = markers[index]
		if(room.type == "start") then
			inst.arrive = m.arrive[1] or m.spawn[1]
		elseif(room.type == "boss") then
			inst.bossRoom = index
			inst.bossPos = m.boss[1] or m.spawn[1]
			inst.chestPos = m.chest[1]
			-- gate on the opening of the only connected side
			for side = 1, 4 do
				if(room.doors[side]) then
					for _, pos in ipairs(m.doors[side]) do
						putItem(Dungeons.themes[def.theme].gate, pos)
						table.insert(inst.gate, pos)
					end
				end
			end
		else
			-- normal monsters on a random subset of the spawn points
			local points = shuffle({unpack(m.spawn)}, math.random)
			local amount = math.min(#points, math.floor(math.random(def.perRoom.min, def.perRoom.max) * density + 0.5))
			for i = 1, amount do
				local uid = spawnMob(inst, weightedPick(def.spawns), points[i], 1, index)
				if(uid) then
					inst.mobsAlive = inst.mobsAlive + 1
				end
			end

			if(room.type == "elite" and def.elite) then
				local pos = m.elite[1] or m.spawn[1]
				if(pos and spawnMob(inst, def.elite.name, pos, 2, index)) then
					inst.mobsAlive = inst.mobsAlive + 1
				end
			elseif(room.type == "altar") then
				local pos = m.altar[1] or m.spawn[1]
				if(pos) then
					local uid = putItem(Dungeons.themes[def.theme].altar, pos)
					if(type(uid) == "number") then
						doItemSetAttribute(uid, "aid", Dungeons.altarActionId)
						inst.altars[pos.x .. "," .. pos.y] = {pos = pos, used = false}
						inst.altarsTotal = inst.altarsTotal + 1
					end
				end
			end
		end
	end

	Dungeons.active[slot] = inst
	publishActive()
	publish(inst)
	return inst
end

function Dungeons.teleportIn(inst, cid)
	local pos = inst.arrive
	if(not pos) then
		return false
	end

	doTeleportThing(cid, pos)
	doSendMagicEffect(pos, CONST_ME_TELEPORT)
	inst.members[getPlayerGUID(cid)] = true
	return true
end

function Dungeons.start(def, tier, tierKey, ids)
	local members = {}
	for _, cid in ipairs(ids) do
		if(isPlayer(cid) and not Dungeons.slotAt(getCreaturePosition(cid))) then
			table.insert(members, cid)
		end
	end

	if(#members == 0) then
		return
	end

	local inst, err = Dungeons.create(def, tier, tierKey, members)
	if(not inst) then
		for _, cid in ipairs(members) do
			doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_ORANGE, err)
		end

		return
	end

	for _, cid in ipairs(members) do
		Dungeons.saveReturn(cid)
		Dungeons.teleportIn(inst, cid)
		if(not Dungeons.isGod(cid)) then
			Dungeons.addDailyUse(cid)
		end

		if(def.cooldown > 0 and not Dungeons.isGod(cid)) then
			doPlayerSetStorageValue(cid, S.cooldown + def.index, os.time() + def.cooldown * 3600)
		end

		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_ORANGE, def.name .. " (" .. tier.name .. "): " .. Dungeons.describe(inst) .. " You have " .. Dungeons.formatTime(def.timeLimit) .. ".")
	end
end

function Dungeons.describe(inst)
	local parts = {}
	for _, req in ipairs(inst.def.requirements) do
		local _, need = Dungeons.progress(inst, req)
		table.insert(parts, (req.label or reqLabels[req.type]):lower() .. " (" .. need .. ")")
	end

	return "To open the way to the boss: " .. table.concat(parts, ", ") .. "."
end

function Dungeons.openGate(inst)
	local gateId = Dungeons.themes[inst.def.theme].gate
	for _, pos in ipairs(inst.gate) do
		-- only the gate item goes: the tile may have borders and decoration
		local item = getTileItemById(pos, gateId)
		if(type(item) == "table" and item.uid > 0) then
			doRemoveItem(item.uid)
		end

		doSendMagicEffect(pos, CONST_ME_MAGIC_BLUE)
	end

	inst.gate = {}
end

function Dungeons.releaseBoss(inst)
	inst.state = "boss"
	Dungeons.openGate(inst)
	tell(inst, "The gate opens! " .. inst.def.boss.name .. " awaits in the last room.", MESSAGE_STATUS_WARNING)
	if(inst.bossPos) then
		local uid = spawnMob(inst, inst.def.boss.name, inst.bossPos, 3, inst.bossRoom)
		if(uid) then
			inst.bossUid = uid
		end
	end
end

function Dungeons.victory(inst)
	inst.state = "victory"
	inst.closeAt = os.time() + Dungeons.victoryDelay
	inst.endsAt = inst.closeAt
	tell(inst, "Victory! You will be teleported out in " .. Dungeons.victoryDelay .. " seconds.", MESSAGE_STATUS_WARNING)

	local rewards = inst.def.rewards or {}
	inst.pending = inst.pending or {}
	for _, cid in ipairs(playersInside(inst)) do
		if(rewards.exp and rewards.exp > 0) then
			doPlayerAddExperience(cid, math.floor(rewards.exp * inst.tier.reward))
			doPlayerSendTextMessage(cid, MESSAGE_EXPERIENCE_OTHERS or MESSAGE_STATUS_CONSOLE_BLUE, "You gained " .. math.floor(rewards.exp * inst.tier.reward) .. " experience.")
		end

		-- training time (the Drillmaster turns it into skill tries, see data/lib/341-training.lua), more in the harder difficulties
		if(rewards.trainingMinutes and rewards.trainingMinutes > 0 and Training) then
			local seconds = math.floor(rewards.trainingMinutes * 60 * inst.tier.reward)
			local added = Training.addTime(cid, seconds)
			if(added > 0) then
				doPlayerSendTextMessage(cid, MESSAGE_INFO_DESCR, "[Training] You gained " .. Training.timeText(added) .. " of training time. Talk to the Drillmaster to use it.")
			end
		end

		-- the items are drawn now and delivered in a backpack when the player is teleported out
		inst.pending[cid] = Dungeons.rollRewards(inst, rewards)
		if(#inst.pending[cid] > 0) then
			doPlayerSendTextMessage(cid, MESSAGE_INFO_DESCR, "Your rewards (" .. #inst.pending[cid] .. " kinds of items) will be in a backpack when you leave the dungeon.")
		end

		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_FIREWORK_YELLOW)
	end
end

-- Draws the rewards of a victory: every entry of rewards.items ({id, count (number or {min, max}), chance (%)}) and of rewards.uniques
-- ({name = unique of uniques.xml, chance (%)}) is rolled on its own; the chance is multiplied by the reward of the tier.
-- Returns a list of {id, count, unique}.
function Dungeons.rollRewards(inst, rewards)
	local list = {}
	local function roll(chance)
		return math.random(1, 10000) <= math.min(10000, math.floor((chance or 100) * 100 * inst.tier.reward))
	end

	-- gold is always given (more in the harder difficulties)
	if(rewards.gold) then
		table.insert(list, {id = 2148, count = math.floor(math.random(rewards.gold[1], rewards.gold[2]) * inst.tier.reward)})
	end

	for _, item in ipairs(rewards.items or {}) do
		if(roll(item.chance)) then
			local count = item.count or 1
			if(type(count) == "table") then
				count = math.random(count[1], count[2])
			end

			table.insert(list, {id = item.id, count = count})
		end
	end

	for _, unique in ipairs(rewards.uniques or {}) do
		if(roll(unique.chance)) then
			local id = getUniqueItemId(unique.name)
			if(id) then
				table.insert(list, {id = id, count = 1, unique = unique.name})
			end
		end
	end

	return list
end

-- Gives the drawn rewards of cid in a backpack (the items that do not fit go to the player or to the floor). Does nothing when there is none.
function Dungeons.deliverRewards(inst, cid)
	local list = inst.pending and inst.pending[cid]
	if(not list or #list == 0 or not isPlayer(cid)) then
		return
	end

	inst.pending[cid] = nil
	local bag = doCreateItemEx(Dungeons.rewardBag, 1)
	if(not bag or bag <= 0) then
		return
	end

	local names = {}
	for _, reward in ipairs(list) do
		if(reward.unique) then
			table.insert(names, reward.unique .. " (unique)")
			if(Dungeons.broadcastUniques) then
				doBroadcastMessage(getCreatureName(cid) .. " found the unique " .. reward.unique .. " in " .. inst.def.name .. "!", MESSAGE_STATUS_WARNING)
			end
		else
			table.insert(names, (reward.count > 1 and (reward.count .. "x ") or "") .. getItemNameById(reward.id))
		end

		-- stackable items come in stacks of 100 at most
		local remaining = reward.count
		repeat
			local amount = math.min(100, remaining)
			remaining = remaining - amount
			local item = doCreateItemEx(reward.id, amount)
			if(item and item > 0) then
				if(reward.unique) then
					doItemSetUnique(item, reward.unique)
				end

				if(doAddContainerItemEx(bag, item) ~= RETURNVALUE_NOERROR) then
					doPlayerAddItemEx(cid, item, true)
				end
			end
		until(remaining <= 0)
	end

	doPlayerAddItemEx(cid, bag, true)
	doPlayerSendTextMessage(cid, MESSAGE_INFO_DESCR, "You received a backpack with: " .. table.concat(names, ", ") .. ".")
end

function Dungeons.close(inst, reason)
	for _, cid in ipairs(playersInside(inst)) do
		if(reason) then
			doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_ORANGE, reason)
		end

		Dungeons.sendToTemple(cid)
	end

	-- the backpacks of a victory (also for whoever died or left the area meanwhile, as long as he is online)
	for cid in pairs(inst.pending or {}) do
		Dungeons.deliverRewards(inst, cid)
	end

	for uid in pairs(inst.mobs) do
		if(isCreature(uid)) then
			-- the summons of the boss (guards, adds) go with it
			for _, summon in ipairs(getCreatureSummons(uid) or {}) do
				if(isCreature(summon)) then
					doRemoveCreature(summon)
				end
			end

			doRemoveCreature(uid)
		end
	end

	Dungeons.active[inst.slot] = nil
	if(inst.generated) then
		doDungeonClear(inst.origin, inst.size[1], inst.size[2])
	else
		Dungeons.closing[inst.slot] = Dungeons.queueCleanup(inst)
	end

	writeText(S.status + inst.slot, "")
	publishActive()
end

-- ---------------------------------------------------------------------------------------------------------------------------
-- Owner state: inbox and tick
-- ---------------------------------------------------------------------------------------------------------------------------

local function findInstanceOfPlayer(cid)
	local guid = getPlayerGUID(cid)
	for _, inst in pairs(Dungeons.active) do
		if(inst.members[guid] and inst.state ~= "victory") then
			return inst
		end
	end

	return nil
end

function Dungeons.processInbox()
	local text = readText(S.inbox)
	if(text == "") then
		return
	end

	writeText(S.inbox, "")
	for _, entry in ipairs(split(text, ";")) do
		local f = split(entry, ",")
		local kind = f[1]
		if(kind == "K") then
			-- K,uid,kind : a monster died
			local uid, mobKind = tonumber(f[2]), tonumber(f[3])
			for _, inst in pairs(Dungeons.active) do
				local mob = inst.mobs[uid]
				if(mob) then
					inst.mobs[uid] = nil
					if(mob.kind == 3) then
						Dungeons.victory(inst)
					else
						inst.kills = inst.kills + 1
						inst.mobsAlive = inst.mobsAlive - 1
						if(mob.kind == 2) then
							inst.elitesKilled = inst.elitesKilled + 1
							tell(inst, "A guardian has fallen!")
						end
					end

					break
				end
			end
		elseif(kind == "A") then
			-- A,slot,x,y,cid : an altar was used
			local inst = Dungeons.active[tonumber(f[2])]
			if(inst) then
				local altar = inst.altars[f[3] .. "," .. f[4]]
				if(altar and not altar.used) then
					altar.used = true
					inst.altarsUsed = inst.altarsUsed + 1
					local old = getTileItemById(altar.pos, Dungeons.themes[inst.def.theme].altar)
					if(type(old) == "table" and old.uid > 0) then
						doRemoveItem(old.uid)
					end

					putItem(Dungeons.themes[inst.def.theme].altarUsed, altar.pos)
					doSendMagicEffect(altar.pos, CONST_ME_HOLYDAMAGE)
					tell(inst, "An altar awakens! (" .. inst.altarsUsed .. "/" .. inst.altarsTotal .. ")")
				end
			end
		elseif(kind == "E") then
			-- E,key,tier,cid,cid,...
			local def, tierKey = Dungeons.getDefinition(f[2]), f[3]
			local tier = Dungeons.getTier(tierKey)
			if(def and tier) then
				local ids = {}
				for i = 4, #f do
					table.insert(ids, tonumber(f[i]))
				end

				Dungeons.start(def, tier, tierKey, ids)
			end
		elseif(kind == "L") then
			-- L,cid : the player leaves the dungeon (a victory delivers the rewards)
			local cid = tonumber(f[2])
			if(isPlayer(cid)) then
				local slot = Dungeons.slotAt(getCreaturePosition(cid))
				if(slot) then
					local inst = Dungeons.active[slot]
					Dungeons.sendToTemple(cid)
					if(inst) then
						Dungeons.deliverRewards(inst, cid)
					end
				end
			end
		elseif(kind == "J") then
			local cid = tonumber(f[2])
			if(isPlayer(cid) and not Dungeons.slotAt(getCreaturePosition(cid))) then
				local inst = findInstanceOfPlayer(cid)
				if(inst) then
					Dungeons.teleportIn(inst, cid)
				else
					doPlayerSendCancel(cid, "You have no dungeon to return to.")
				end
			end
		end
	end
end

local function processCleanup()
	local budget = 600
	for slot, job in pairs(Dungeons.closing) do
		while(budget > 0 and job.index <= #job.queue) do
			cleanTile(job.queue[job.index])
			job.index = job.index + 1
			budget = budget - 1
		end

		if(job.index > #job.queue) then
			Dungeons.closing[slot] = nil
		end

		if(budget <= 0) then
			return
		end
	end
end

function Dungeons.tick()
	Dungeons.processInbox()

	local now = os.time()
	for slot, inst in pairs(Dungeons.active) do
		local inside = #playersInside(inst)

		if(inst.state == "victory") then
			if(now >= inst.closeAt or inside == 0) then
				Dungeons.close(inst)
			else
				-- countdown: the seconds left over every player, once per second
				local left = inst.closeAt - now
				if(left ~= inst.lastCount) then
					inst.lastCount = left
					for _, cid in ipairs(playersInside(inst)) do
						doSendAnimatedText(getCreaturePosition(cid), tostring(left), TEXTCOLOR_ORANGE)
					end
				end
			end
		elseif(now >= inst.endsAt) then
			Dungeons.close(inst, "Time is up! The dungeon collapses.")
		else
			if(inside == 0) then
				inst.emptySince = inst.emptySince or now
				if(now - inst.emptySince >= Dungeons.emptyGrace) then
					Dungeons.close(inst)
				end
			else
				inst.emptySince = nil
			end

			if(Dungeons.active[slot] and inst.state == "running") then
				local progress = Dungeons.requirementsText(inst)
				if(progress ~= inst.lastProgress) then
					inst.lastProgress = progress
					tell(inst, "[" .. inst.def.name .. "] " .. progress:gsub(";", " | "))
				end

				if(Dungeons.requirementsDone(inst)) then
					Dungeons.releaseBoss(inst)
				end
			end

			if(Dungeons.active[slot]) then
				publish(inst)
			end
		end
	end

	processCleanup()
end

-- text for !dungeon status, read from the published status of the slot of the player
function Dungeons.getStatusText(cid)
	local slot = Dungeons.slotAt(getCreaturePosition(cid))
	local status = slot and Dungeons.readStatus(slot)
	if(not status) then
		return "You are not inside a dungeon."
	end

	local lines = {status.name .. " (" .. status.tier .. ")", "Time left: " .. Dungeons.formatTime(status.endsAt - os.time()), ""}
	for _, part in ipairs(split(status.reqs, ";")) do
		table.insert(lines, part)
	end

	table.insert(lines, "")
	table.insert(lines, status.state == "boss" and "The gate is open: defeat the boss!" or (status.state == "victory" and "Victory!" or "The boss room is sealed."))
	return table.concat(lines, "\n")
end
