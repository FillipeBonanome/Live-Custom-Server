-- Spell tree (pilot: Flame Strike). The glyph of a spell is the big middle node of a small tree; the other nodes are bought with
-- the same bestiary points as the glyphs (Glyphs.spentPoints / freePoints).
--
-- A node is a table of data. Its `apply(t, rank)` writes fields into a copy of the glyph table, so the spell scripts keep
-- reading `Glyphs.get(cid, key)` exactly as before: the merged table has the glyph fields plus the fields of the nodes.
--
-- Storage: SpellTree.storageBase + spell.index (index = position in Glyphs.spells). Each node uses 2 bits (rank 0 to 3) at the
-- position of its `slot` (1 to 15), so a tree holds up to 15 nodes (30 bits).
--
-- SLOTS ARE FOREVER: node.slot is written by hand and is the position of the node in the saved data of every player. Never change the
-- slot of a node, never reuse the slot of a removed node. data/lib/403-spelltree-slots.lua keeps the id -> slot of every node that
-- already exists, and SpellTree.define refuses a tree that disagrees with it (the error is printed and `/tree check` lists it).
--
-- Rules (SpellTree.define):
--   tier 1            no requirement
--   tier 2            needs 2 nodes of tier 1
--   glyph             needs 3 nodes in total (SpellTree.glyphNeeds) the first time it is bought
--   branch (tier 4)   node.glyph = "A" or "B": only counts and only works while that glyph is the chosen one
--   keystone          node.keystone = true: needs 2 other nodes of its own branch
--   pending           node.pending = true: designed but the effect is not written yet, it cannot be bought
SpellTree = {trees = {}, storageBase = 60500, glyphNeeds = 3, branchNeeds = 2, tierNeeds = 2, respecGoldPercent = 25}

local MAX_NODES = 15
local TIERS = {[1] = true, [2] = true, [4] = true}

SpellTree.errors = {}   -- problems found when the trees were defined (each one is also printed to the console)
SpellTree.warnings = {}
SpellTree.failed = {}   -- key -> {nodes, meta} of the trees that did not pass: they are NOT registered (the spell keeps working without a tree)

-- icons the client has (data/images/game/spelltree/icon_<name>.png). tools/spelltree-icons/check_icons.py compares this list with the client
SpellTree.validIcons = {}
for _, name in ipairs({"flame", "sword", "crack", "wing", "skull", "burst", "push", "bolt", "mark", "cross", "spread", "meteor", "star",
	"shield", "drop"}) do
	SpellTree.validIcons[name] = true
end

-- fields the engines read (data/lib/403-strike.lua, 403-wave.lua, the Flame Strike script and SpellBalance). A node that writes another
-- field gets a warning: most likely a typo, and the engines would just ignore it. Add the name here when an engine learns a new field.
SpellTree.knownFields = {}
for _, name in ipairs({"damage", "healing", "small", "wide", "long", "area", "broad", "push", "haste", "hasted", "multi", "chain",
	"chainDot", "pierce", "pierceRamp", "resist", "resistAll", "execute", "afflicted", "burnBonus", "focus", "dot", "poison", "curse",
	"burn", "splash", "chill", "paralyze", "lineSlow", "stun", "leech", "detonate", "onKill", "zone", "crowdHaste", "crowd", "siphon",
	"siphonParty", "siphonHeal", "bullseye", "echo", "blast", "pushSlow", "pushTwice", "wallHit", "rain", "summon", "buff", "ember",
	"pyre", "firestorm", "spread", "pushBurn"}) do
	SpellTree.knownFields[name] = true
end

local function deepCopy(value)
	if(type(value) ~= "table") then
		return value
	end

	local result = {}
	for field, inner in pairs(value) do
		result[field] = deepCopy(inner)
	end

	return result
end

local function deepEqual(a, b)
	if(type(a) ~= type(b)) then
		return false
	end

	if(type(a) ~= "table") then
		return a == b
	end

	for field, value in pairs(a) do
		if(not deepEqual(value, b[field])) then
			return false
		end
	end

	for field in pairs(b) do
		if(a[field] == nil) then
			return false
		end
	end

	return true
end

-- buys every node of one branch in order on a copy of the glyph and looks for problems: an apply() that fails, a field nobody reads, a
-- node that edits a table of the glyph instead of replacing it (that table is shared by every player)
local function simulate(spell, nodes, letter, errors, warnings)
	local base = spell.glyphs[letter]
	if(not base) then
		return
	end

	local before = deepCopy(base)
	local t = {}
	for field, value in pairs(base) do
		t[field] = value
	end

	local order = {}
	for _, node in ipairs(nodes) do
		if(not node.glyph) then
			table.insert(order, node)
		end
	end

	for _, node in ipairs(nodes) do
		if(node.glyph == letter) then
			table.insert(order, node)
		end
	end

	for _, node in ipairs(order) do
		if(type(node.apply) == "function") then
			local snapshot = {}
			for field, value in pairs(t) do
				snapshot[field] = value
			end

			local ok, problem = pcall(node.apply, t, node.max or 1)
			if(not ok) then
				table.insert(errors, "node '" .. tostring(node.id) .. "' fails on glyph " .. letter .. ": " .. tostring(problem))
			else
				for field, value in pairs(t) do
					if(snapshot[field] ~= value and not SpellTree.knownFields[field]) then
						table.insert(warnings, "node '" .. tostring(node.id) .. "' writes the field '" .. tostring(field) .. "', which no engine reads (typo?)")
					end
				end
			end
		end
	end

	if(not deepEqual(before, base)) then
		table.insert(errors, "a node edited a table of glyph " .. letter .. " itself: nodes must REPLACE tables (t.field = {...}), never edit them, " ..
			"because the table is shared by every player")
	end
end

-- returns the list of errors (the tree must not be used) and the list of warnings
local function check(key, nodes, meta)
	local errors, warnings = {}, {}
	local function bad(text) table.insert(errors, text) end
	local function warn(text) table.insert(warnings, text) end

	local spell = Glyphs.spellByKey(key)
	if(not spell) then
		bad("there is no spell with this key in Glyphs.spells")
		return errors, warnings
	end

	if(#nodes > MAX_NODES) then
		bad("a spell tree holds up to " .. MAX_NODES .. " nodes (it has " .. #nodes .. ")")
	end

	if(meta and meta.icon and not SpellTree.validIcons[meta.icon]) then
		bad("the icon '" .. tostring(meta.icon) .. "' of the tree does not exist in the client")
	end

	local ids, slots, keystones = {}, {}, {}
	for position, node in ipairs(nodes) do
		local id = node.id
		local name = "node #" .. position .. (type(id) == "string" and (" '" .. id .. "'") or "")
		if(type(id) ~= "string" or id == "") then
			bad(name .. " has no id")
		elseif(ids[id]) then
			bad(name .. ": the id is repeated")
		else
			ids[id] = node
		end

		local slot = node.slot
		if(type(slot) ~= "number" or slot ~= math.floor(slot) or slot < 1 or slot > MAX_NODES) then
			bad(name .. ": slot must be a whole number from 1 to " .. MAX_NODES)
		elseif(slots[slot]) then
			bad(name .. ": slot " .. slot .. " is already used by '" .. slots[slot] .. "'")
		else
			slots[slot] = tostring(id)
		end

		if(type(node.name) ~= "string" or node.name == "") then bad(name .. " has no name") end
		if(type(node.cost) ~= "number" or node.cost < 1) then bad(name .. ": cost must be a number of points (1 or more)") end
		if(type(node.apply) ~= "function") then bad(name .. " has no apply function") end

		local max = node.max or 1
		if(type(max) ~= "number" or max < 1 or max > 3 or max ~= math.floor(max)) then
			bad(name .. ": max (ranks) must be 1, 2 or 3: a node uses 2 bits")
		end

		if(not TIERS[node.tier]) then
			bad(name .. ": tier must be 1, 2 or 4 (the glyph is tier 3 and is not a node)")
		end

		if(node.glyph ~= nil and node.glyph ~= "A" and node.glyph ~= "B") then
			bad(name .. ": glyph must be \"A\" or \"B\"")
		elseif(node.glyph and not spell.glyphs[node.glyph]) then
			bad(name .. ": the spell has no glyph " .. node.glyph .. " in Glyphs.spells")
		end

		if(node.glyph and node.tier ~= 4) then bad(name .. ": a branch node (it has a glyph) must be tier 4") end
		if(not node.glyph and node.tier == 4) then bad(name .. ": a tier 4 node needs a glyph (A or B)") end
		if(node.keystone and not node.glyph) then bad(name .. ": a keystone belongs to a branch (needs a glyph)") end
		if(node.keystone and node.glyph) then
			keystones[node.glyph] = (keystones[node.glyph] or 0) + 1
		end

		if(not SpellTree.validIcons[node.icon or "star"]) then
			bad(name .. ": the icon '" .. tostring(node.icon) .. "' does not exist in the client")
		end

		if(type(node.description) ~= "string" or node.description == "") then bad(name .. " has no description") end
		if(type(node.descriptionPt) ~= "string" or node.descriptionPt == "") then warn(name .. " has no descriptionPt") end
		if(type(node.description) == "string" and #node.description > 190) then
			warn(name .. ": the description has " .. #node.description .. " characters; the panel of the client fits about 190")
		end
	end

	for letter, count in pairs(keystones) do
		if(count > 1) then bad("branch " .. letter .. " has " .. count .. " keystones (only one is allowed)") end
	end

	-- slots that already exist in the saved data of the players (data/lib/403-spelltree-slots.lua)
	local registry = SpellTreeSlots and SpellTreeSlots[key]
	if(registry) then
		for id, slot in pairs(registry) do
			if(slot) then
				local node = ids[id]
				if(not node) then
					bad("the node '" .. id .. "' (slot " .. slot .. ") exists in 403-spelltree-slots.lua but is gone from the tree: players may own it. " ..
						"Keep it (use pending = true to disable it) or set it to false in the registry to retire the slot for good")
				elseif(node.slot ~= slot) then
					bad("the node '" .. id .. "' has slot " .. tostring(node.slot) .. " but the registry says " .. slot ..
						": changing it would give the players other nodes")
				end
			end
		end

		for _, node in ipairs(nodes) do
			if(type(node.id) == "string" and registry[node.id] == nil) then
				warn("the node '" .. node.id .. "' (slot " .. tostring(node.slot) .. ") is new: add it to 403-spelltree-slots.lua")
			end
		end
	else
		warn("this tree is not in 403-spelltree-slots.lua yet: add it so its slots are protected")
	end

	-- the apply() functions, on a copy of each glyph (only when the structure is fine: they need the nodes to be sane)
	if(#errors == 0) then
		simulate(spell, nodes, "A", errors, warnings)
		simulate(spell, nodes, "B", errors, warnings)
	end

	return errors, warnings
end

local function report(key, errors, warnings)
	for _, text in ipairs(errors) do
		local line = "[" .. key .. "] ERROR: " .. text
		table.insert(SpellTree.errors, line)
		print("[SpellTree] " .. line)
	end

	for _, text in ipairs(warnings) do
		table.insert(SpellTree.warnings, "[" .. key .. "] " .. text)
	end
end

-- meta.icon: icon of the spell card in the client list (icon_<name>.png of the client, see tools/spelltree-icons)
-- Returns the tree, or nil when the validation found errors (they are printed and listed by `/tree check`).
function SpellTree.define(key, nodes, meta)
	for _, node in ipairs(nodes) do
		node.max = node.max or 1
	end

	local errors, warnings = check(key, nodes, meta)
	report(key, errors, warnings)
	if(#errors > 0) then
		SpellTree.failed[key] = {nodes = nodes, meta = meta}
		return nil
	end

	local tree = {key = key, nodes = nodes, byId = {}, icon = meta and meta.icon or "star", meta = meta}
	for _, node in ipairs(nodes) do
		tree.byId[node.id] = node
	end

	SpellTree.trees[key] = tree
	return tree
end

-- runs the validation again over every tree (also the ones that failed): errors, warnings. For `/tree check`
function SpellTree.checkAll()
	local errors, warnings = {}, {}
	local function collect(key, nodes, meta)
		local e, w = check(key, nodes, meta)
		for _, text in ipairs(e) do table.insert(errors, "[" .. key .. "] " .. text) end
		for _, text in ipairs(w) do table.insert(warnings, "[" .. key .. "] " .. text) end
	end

	for key, tree in pairs(SpellTree.trees) do collect(key, tree.nodes, tree.meta) end
	for key, failed in pairs(SpellTree.failed) do collect(key, failed.nodes, failed.meta) end
	return errors, warnings
end

function SpellTree.tree(key)
	return SpellTree.trees[key]
end

-- --- storage -----------------------------------------------------------------------------------------------------

local function storageKey(spell)
	return SpellTree.storageBase + spell.index
end

-- ranks of the player in a tree: {nodeId = rank}
function SpellTree.owned(cid, key)
	local tree, spell = SpellTree.trees[key], Glyphs.spellByKey(key)
	local result = {}
	if(not tree or not spell) then
		return result
	end

	local bits = math.max(0, getPlayerStorageValue(cid, storageKey(spell)))
	for _, node in ipairs(tree.nodes) do
		local rank = math.floor(bits / (4 ^ (node.slot - 1))) % 4
		if(rank > 0) then
			result[node.id] = rank
		end
	end

	return result
end

local function save(cid, spell, tree, ranks)
	local bits = 0
	for _, node in ipairs(tree.nodes) do
		bits = bits + (ranks[node.id] or 0) * (4 ^ (node.slot - 1))
	end

	setPlayerStorageValue(cid, storageKey(spell), bits)
end

-- nodes (not ranks) owned, optionally of one tier
function SpellTree.count(cid, key, tier)
	local tree, total = SpellTree.trees[key], 0
	for id in pairs(SpellTree.owned(cid, key)) do
		if(not tier or tree.byId[id].tier == tier) then
			total = total + 1
		end
	end

	return total
end

-- --- buying ------------------------------------------------------------------------------------------------------

-- nodes of the chosen glyph's branch the player owns, keystones left out
local function branchCount(cid, tree, ranks, letter)
	local total = 0
	for id in pairs(ranks) do
		local node = tree.byId[id]
		if(node.glyph == letter and not node.keystone) then
			total = total + 1
		end
	end

	return total
end

-- true, or false and the reason
function SpellTree.canBuy(cid, key, id)
	local tree, spell = SpellTree.trees[key], Glyphs.spellByKey(key)
	local node = tree and tree.byId[id]
	if(not node or not spell) then
		return false, "This node does not exist."
	end

	if(not Glyphs.enabled() or not Glyphs.canUse(cid, spell)) then
		return false, "Your vocation cannot use this tree."
	end

	if(node.pending) then
		return false, "This node is not available yet."
	end

	local ranks = SpellTree.owned(cid, key)
	if((ranks[id] or 0) >= node.max) then
		return false, "You already have this node at its maximum rank."
	end

	if(getPlayerLevel(cid) < Glyphs.requiredLevel(spell)) then
		return false, "You need level " .. Glyphs.requiredLevel(spell) .. " to use the tree of " .. spell.name .. "."
	end

	if(node.tier == 2 and SpellTree.count(cid, key, 1) < SpellTree.tierNeeds) then
		return false, "You need " .. SpellTree.tierNeeds .. " nodes of the first row."
	end

	if(node.glyph) then
		local letter = Glyphs.chosenLetter(cid, spell)
		if(letter ~= node.glyph) then
			return false, "You need glyph " .. node.glyph .. " on " .. spell.name .. " for this node."
		end

		if(node.keystone and branchCount(cid, tree, ranks, letter) < SpellTree.branchNeeds) then
			return false, "You need " .. SpellTree.branchNeeds .. " other nodes of this branch."
		end
	end

	local cost = node.cost
	if(Glyphs.freePoints(cid) < cost) then
		return false, "You need " .. cost .. " bestiary points (you have " .. Glyphs.freePoints(cid) .. ")."
	end

	return true
end

function SpellTree.buy(cid, key, id)
	local ok, reason = SpellTree.canBuy(cid, key, id)
	if(not ok) then
		return false, reason
	end

	local tree, spell = SpellTree.trees[key], Glyphs.spellByKey(key)
	local node = tree.byId[id]
	local ranks = SpellTree.owned(cid, key)
	ranks[id] = (ranks[id] or 0) + 1
	save(cid, spell, tree, ranks)
	setPlayerStorageValue(cid, tonumber(getConfigValue("glyphStorageBase") or 56200), Glyphs.spentPoints(cid) + node.cost)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
	return true, "You learned '" .. node.name .. "' (" .. node.cost .. " bestiary points)."
end

-- points spent on the nodes of a tree
function SpellTree.spent(cid, key)
	local tree, total = SpellTree.trees[key], 0
	for id, rank in pairs(SpellTree.owned(cid, key)) do
		total = total + tree.byId[id].cost * rank
	end

	return total
end

function SpellTree.respecGold(spell)
	return math.floor(Glyphs.swapGold(spell) * SpellTree.respecGoldPercent / 100)
end

-- removes every node of the tree, gives the points back and takes the gold (the glyph is not touched)
function SpellTree.respec(cid, key, free)
	local tree, spell = SpellTree.trees[key], Glyphs.spellByKey(key)
	if(not tree or not spell) then
		return false, "This spell has no tree."
	end

	local spent = SpellTree.spent(cid, key)
	if(spent == 0) then
		return false, "You have no nodes in this tree."
	end

	local gold = free and 0 or SpellTree.respecGold(spell)
	if(gold > 0) then
		if(getPlayerMoney(cid) < gold) then
			return false, "Resetting the tree of " .. spell.name .. " costs " .. gold .. " gold coins."
		end

		doPlayerRemoveMoney(cid, gold)
	end

	setPlayerStorageValue(cid, storageKey(spell), 0)
	setPlayerStorageValue(cid, tonumber(getConfigValue("glyphStorageBase") or 56200), math.max(0, Glyphs.spentPoints(cid) - spent))
	return true, "Tree of " .. spell.name .. " reset (" .. spent .. " bestiary points back" .. (gold > 0 and (", " .. gold .. " gold coins") or "") .. ")."
end

-- --- texts for the client window ---------------------------------------------------------------------------------

function SpellTree.description(cid, node)
	if(node.descriptionPt and Language and Language.get(cid) == LANGUAGE_PORTUGUESE) then
		return node.descriptionPt
	end

	return node.description
end

-- lines the !spell window sends to the client, after a "Tree:" line:
--   N|id|tier|glyph|flags|rank|max|cost|state|icon|reason|name|description
--   glyph "-" or A / B; flags "-" or letters (K keystone, P pending); icon = name of a file icon_<name>.png of the client
--   (tools/spelltree-icons); reason = why the node cannot be bought now (empty when it can or is learned)
--   state: owned (at its maximum rank), partial (rank below the maximum), available, locked, pending
function SpellTree.lines(cid, key)
	local tree, lines = SpellTree.trees[key], {}
	if(not tree) then
		return lines
	end

	local ranks = SpellTree.owned(cid, key)
	for _, node in ipairs(tree.nodes) do
		local rank = ranks[node.id] or 0
		local ok, reason = SpellTree.canBuy(cid, key, node.id)
		local state
		if(node.pending) then
			state = "pending"
		elseif(rank >= node.max) then
			state = "owned"
		elseif(ok) then
			state = rank > 0 and "partial" or "available"
		else
			state = rank > 0 and "partial" or "locked"
		end

		local flags = (node.keystone and "K" or "") .. (node.pending and "P" or "")
		table.insert(lines, table.concat({"N", node.id, node.tier, node.glyph or "-", flags == "" and "-" or flags,
			rank, node.max, node.cost, state, node.icon or "star", (ok or rank >= node.max) and "" or tostring(reason or ""),
			node.name, SpellTree.description(cid, node)}, "|"))
	end

	return lines
end

-- --- the link with the glyphs --------------------------------------------------------------------------------------

-- Glyphs.get: glyph fields + fields of the active nodes. Spells without a tree are untouched.
local originalGet = Glyphs.get
function Glyphs.get(cid, key)
	local tree = SpellTree.trees[key]
	if(not tree) then
		return originalGet(cid, key)
	end

	local spell = Glyphs.spellByKey(key)
	if(not spell or not Glyphs.enabled() or not isPlayer(cid) or not Glyphs.canUse(cid, spell)) then
		return nil
	end

	local glyph, letter = originalGet(cid, key)
	local ranks = SpellTree.owned(cid, key)
	if(not next(ranks)) then
		return glyph, letter
	end

	local merged = {}
	for field, value in pairs(glyph or {}) do
		merged[field] = value
	end

	for _, node in ipairs(tree.nodes) do
		local rank = ranks[node.id]
		if(rank and not node.pending and (not node.glyph or node.glyph == letter)) then
			node.apply(merged, rank)
		end
	end

	return merged, letter
end

-- the first glyph of a spell with a tree needs SpellTree.glyphNeeds nodes
local originalChoose = Glyphs.choose
function Glyphs.choose(cid, spell, letter)
	if(SpellTree.trees[spell.key] and not Glyphs.chosenLetter(cid, spell) and getPlayerAccess(cid) < 4
		and SpellTree.count(cid, spell.key) < SpellTree.glyphNeeds) then
		return false, "You need " .. SpellTree.glyphNeeds .. " nodes of the " .. spell.name .. " tree before its glyph."
	end

	return originalChoose(cid, spell, letter)
end

-- /glyph reset also clears the trees
local originalResetAll = Glyphs.resetAll
function Glyphs.resetAll(cid)
	originalResetAll(cid)
	for key in pairs(SpellTree.trees) do
		local spell = Glyphs.spellByKey(key)
		if(spell) then
			setPlayerStorageValue(cid, storageKey(spell), 0)
		end
	end
end

-- --- Flame Strike (pilot) ----------------------------------------------------------------------------------------
-- fields read by data/spells/scripts/attack/flame strike.lua:
--   damage, push = {chance}, area = "plus"                (the glyphs)
--   ember = {percent, ticks, interval}                    burns the target for `percent`% of the hit
--   resist = {percent, duration}                          lowers the fire resistance of the monster (before the hit)
--   onKill = {haste}                                      haste (ms) when the hit kills the target
--   execute = {below, damage}                             `damage` times more against a target with `below`% of health or less
--   burnBonus = {percent}                                 +percent% damage against a target that is burning
--   pushBurn = {percent}                                  +percent% damage when the target is burning and gets pushed
--   spread = true                                         every creature hit by the cross burns too (needs `ember`)
--   wide = true                                           the arms of the cross reach 2 sqm
--   firestorm = {percent, pulses, interval}               the cross keeps burning: `pulses` hits of `percent`% of the damage
--   pyre = {percent, max, duration}                       Pyre Mark: +percent% per stack (max stacks) while casting on the same target
SpellTree.define("attack/flame strike", {
	{id = "ember", slot = 1, icon = "flame", name = "Ember Touch", tier = 1, cost = 15,
		description = "The target burns for 30% of the damage of the hit, over 6 seconds.",
		descriptionPt = "O alvo queima por 30% do dano do golpe, ao longo de 6 segundos.",
		apply = function(t) t.ember = {percent = 30, ticks = 6, interval = 1000} end},
	{id = "searing", slot = 2, icon = "sword", name = "Searing Edge", tier = 1, cost = 10, max = 2,
		description = "+8% damage per rank.",
		descriptionPt = "+8% de dano por rank.",
		apply = function(t, rank) t.damage = (t.damage or 1) * (1 + 0.08 * rank) end},
	{id = "melt", slot = 3, icon = "crack", name = "Melt Armor", tier = 1, cost = 15,
		description = "The monster loses 8% fire resistance for 6 seconds.",
		descriptionPt = "O monstro perde 8% de resistencia a fogo por 6 segundos.",
		apply = function(t) t.resist = {percent = 8, duration = 6000} end},

	{id = "cinder", slot = 4, icon = "wing", name = "Cinder Rush", tier = 2, cost = 30,
		description = "If the hit kills the target, you gain haste for 3 seconds.",
		descriptionPt = "Se o golpe matar o alvo, voce ganha haste por 3 segundos.",
		apply = function(t) t.onKill = {haste = 3000} end},
	{id = "executioner", slot = 5, icon = "skull", name = "Executioner's Flame", tier = 2, cost = 30,
		description = "+40% damage against a target with 30% health or less.",
		descriptionPt = "+40% de dano em alvo com 30% de vida ou menos.",
		apply = function(t) t.execute = {below = 30, damage = 1.4} end},
	{id = "kindling", slot = 6, icon = "burst", name = "Kindling", tier = 2, cost = 30,
		description = "+15% damage against a target that is already burning.",
		descriptionPt = "+15% de dano em alvo que ja esta queimando.",
		apply = function(t) t.burnBonus = {percent = 15} end},

	-- branch of glyph A (Kinetic Flame)
	{id = "impact", slot = 7, icon = "push", name = "Heavy Impact", tier = 4, glyph = "A", cost = 40,
		description = "The push chance goes from 30% to 60%.",
		descriptionPt = "A chance de empurrar sobe de 30% para 60%.",
		apply = function(t) t.push = {chance = 60} end},
	{id = "force", slot = 8, icon = "bolt", name = "Scorching Force", tier = 4, glyph = "A", cost = 40,
		description = "A burning target that gets pushed takes 20% more damage.",
		descriptionPt = "Um alvo queimando que e empurrado recebe 20% a mais de dano.",
		apply = function(t) t.pushBurn = {percent = 20} end},
	{id = "pyre", slot = 9, icon = "mark", name = "Pyre Mark", tier = 4, glyph = "A", keystone = true, cost = 100,
		description = "Marks the target for 8s: each cast on it adds +10% damage, up to 5 stacks.",
		descriptionPt = "Marca o alvo por 8s: cada cast nele soma +10% de dano, ate 5 stacks.",
		apply = function(t) t.pyre = {percent = 10, max = 5, duration = 8} end},

	-- branch of glyph B (Cross Flame)
	{id = "wide", slot = 10, icon = "cross", name = "Wide Cross", tier = 4, glyph = "B", cost = 40,
		description = "The arms of the cross reach 2 sqm.",
		descriptionPt = "Os bracos da cruz alcancam 2 sqm.",
		apply = function(t) t.wide = true end},
	{id = "spread", slot = 11, icon = "spread", name = "Spreading Embers", tier = 4, glyph = "B", cost = 40,
		description = "With Ember Touch, every creature hit by the cross burns.",
		descriptionPt = "Com o Ember Touch, toda criatura atingida pela cruz queima.",
		apply = function(t) t.spread = true end},
	{id = "firestorm", slot = 12, icon = "meteor", name = "Firestorm", tier = 4, glyph = "B", keystone = true, cost = 100,
		description = "The cross stays on fire for 4s: 4 pulses of 20% of the damage.",
		descriptionPt = "A cruz fica em chamas por 4s: 4 pulsos de 20% do dano.",
		apply = function(t) t.firestorm = {percent = 20, pulses = 4, interval = 1000} end}
}, {icon = "flame"})
