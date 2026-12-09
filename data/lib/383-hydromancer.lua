-- Hydromancer helpers shared by the Hydromancer / Tidecaller spells (data/spells/scripts/hydromancer/*). Spell ids 304 to 318.
--
-- A control support of water: the only class that deals DROWN damage. Its damage is low (support first); what it does is move the
-- enemies (push, pull, swap), exhaust them, stack DROWNING and mend its allies (and itself) lightly.
--
-- Drowning: every damaging spell adds stacks to the target (max 3 Hydromancer, 5 Tidecaller, 6 s, renewed on every stack). Each stack
-- deals a small drown tick every second and makes a monster take 5% more drown damage. Riptide Burst and Abyssal Torrent hit harder
-- on a target that is already drowning (Abyssal Torrent spends the stacks).
-- Bosses are immune to being pushed, pulled, swapped and exhausted (they are still drowned).
-- Exhaust: on a player (PvP) it adds spell group cooldown to the target (CONDITION_SPELLGROUPCOOLDOWN); monsters have no spell groups,
-- so on a monster the same spell is a heavy slow (a "Waterlogged" monster).
--
-- Hydromancer.power(cid)                         magic level
-- Hydromancer.values(cid, fmin, fmax)            min/max = level/5 + magic level * factor
-- Hydromancer.hit(cid, target, fmin, fmax, o)    one drown hit that adds stacks (o.stacks, o.mult, o.effect, o.noStack)
-- Hydromancer.areaHit(cid, enemies, fmin, fmax, o)
-- Hydromancer.stacks(target) / addStacks / clearStacks
-- Hydromancer.isBoss(tid) / canMove(cid, tid)
-- Hydromancer.push / pull(cid, tid, sqm[, from/to]) moves the creature one sqm every Hydromancer.moveInterval ms (gradual); true when it started
-- Hydromancer.exhaust(cid, tid, groups, ms, slow) exhaust (player) or slow (monster)
-- Hydromancer.heal(cid, tid, fmin, fmax[, mult]) light instant heal (healRoll rolls it without applying)
-- Hydromancer.glyph(cid, spellName)              active glyph of a spell (data/lib/403-glyphs.lua, key hydromancer/<name>)
-- Hydromancer.target / valid / enemies / enemiesOn / allies / cone / line / disc
-- Hydromancer.cancel(cid, text)
-- SubIds of the buffs: 9200 Tide Veil, 9201 Current Rush.
-- Skill tree (data/lib/403-hydromancer.lua = engine, 403-trees-hydromancer.lua = trees): Hydromancer.cast(cid, name) at the start of each spell (after the target is valid),
-- Hydromancer.strike(cid, name, enemies) after the damage. Hydromancer.current / Hydromancer.field(cid, name) give the fields of the nodes to values, hit, addStacks, exhaust.

Hydromancer = {
	maxStacks = 3,
	maxStacksPromoted = 5,
	stackSeconds = 6,
	ampPerStack = 5, -- % more drown damage taken by a monster per stack
	moveInterval = 150, -- ms between the tiles of a push/pull
	bossHealth = 20000, -- monsters with at least this much health count as bosses
	state = {}, -- per target: stacks, endAt, owner, tick, active
	groups = {healing = 1, attack = 2, support = 3, special = 4},
	current = nil -- {cid, key, name, glyph} of the spell being cast (glyph + nodes of the skill tree), set by Hydromancer.select (data/lib/403-hydromancer.lua); nil outside a cast
}

local function now()
	return os.mtime() / 1000
end

-- field of the glyph (with the nodes of the tree) of the spell this caster is casting right now; nil outside a cast
local function field(cid, name)
	local current = Hydromancer.current
	if(current and current.cid == cid and current.glyph) then
		return current.glyph[name]
	end

	return nil
end

Hydromancer.field = field

-- active glyph of a Hydromancer spell (name = file name of the spell, "tidal lash"); nil without glyph
function Hydromancer.glyph(cid, name)
	return Glyphs and Glyphs.get and (Glyphs.get(cid, "hydromancer/" .. name)) or nil
end

function Hydromancer.cancel(cid, text)
	doPlayerSendCancel(cid, text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return false
end

function Hydromancer.power(cid)
	return getPlayerMagLevel(cid)
end

-- raw = true for the heals (healRoll): the balance multiplier (data/lib/402-spell-balance.lua) only applies to the damage
function Hydromancer.values(cid, fmin, fmax, raw)
	local base = getPlayerLevel(cid) / 5
	local power = Hydromancer.power(cid)
	local mult = (not raw and SpellBalance and SpellBalance.classDamage(cid)) or 1
	local current = Hydromancer.current
	if(current and current.cid == cid) then
		mult = mult * Glyphs.multiplier(cid, current.key, raw and "healing" or "damage") -- glyph + nodes: damage / healing, drench... (data/lib/403-trees-hydromancer.lua)
	end
	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

function Hydromancer.limit(cid)
	return (getPlayerVocation(cid) == 26 and Hydromancer.maxStacksPromoted or Hydromancer.maxStacks) + (field(cid, "stackMax") or 0)
end

-- Targets -----------------------------------------------------------------------------------------------------------------------

function Hydromancer.target(cid, maxDistance)
	return Archer.target(cid, maxDistance)
end

function Hydromancer.valid(cid, tid)
	return Archer.valid(cid, tid)
end

function Hydromancer.enemies(cid, pos, radius, extra)
	return Archer.enemies(cid, pos, radius, extra)
end

function Hydromancer.enemiesOn(cid, tiles, center, radius)
	return Archer.enemiesOn(cid, tiles, center, radius or 6)
end

function Hydromancer.allies(cid, radius)
	return Glyphs.allies(cid, radius)
end

function Hydromancer.line(cid, length)
	return Archer.line(cid, length)
end

function Hydromancer.disc(pos, radius, from)
	local tiles = {}
	for dx = -radius, radius do
		for dy = -radius, radius do
			local p = {x = pos.x + dx, y = pos.y + dy, z = pos.z}
			if(type(getTileInfo(p)) == "table" and (not from or isSightClear(from, p, true) or (dx == 0 and dy == 0))) then
				table.insert(tiles, p)
			end
		end
	end

	return tiles
end

-- a triangle of `length` tiles in front of the caster (1 tile wide at 1 sqm, 3 at 2 sqm, 5 at 3...)
function Hydromancer.cone(cid, length)
	local from = getCreaturePosition(cid)
	local direction = getCreatureLookDirection(cid)
	local v = Archer.vector(direction)
	local tiles = {}
	for i = 1, length do
		local width = math.min(i - 1, 2)
		for w = -width, width do
			local pos
			if(v[1] ~= 0 and v[2] ~= 0) then -- diagonal: widen along the perpendicular diagonal
				pos = {x = from.x + v[1] * i + w * v[1], y = from.y + v[2] * i - w * v[2], z = from.z}
			elseif(v[1] == 0) then
				pos = {x = from.x + w, y = from.y + v[2] * i, z = from.z}
			else
				pos = {x = from.x + v[1] * i, y = from.y + w, z = from.z}
			end

			if(type(getTileInfo(pos)) == "table" and isSightClear(from, pos, true)) then
				table.insert(tiles, pos)
			end
		end
	end

	return tiles
end

function Hydromancer.effectOn(tiles, effect)
	for _, pos in ipairs(tiles) do
		doSendMagicEffect(pos, effect)
	end
end

-- Bosses ------------------------------------------------------------------------------------------------------------------------

function Hydromancer.isBoss(tid)
	if(not isMonster(tid)) then
		return false
	end

	local name = getCreatureName(tid)
	if(BossTitles and BossTitles.bosses and BossTitles.bosses[name]) then
		return true
	end

	if(Invasions and Invasions.storage and getCreatureStorage(tid, Invasions.storage.creature) == 2) then
		return true
	end

	return getCreatureMaxHealth(tid) >= Hydromancer.bossHealth
end

function Hydromancer.canMove(cid, tid)
	return isCreature(tid) and not Hydromancer.isBoss(tid) and Archer.valid(cid, tid)
end

-- Drowning ----------------------------------------------------------------------------------------------------------------------

local function state(target)
	local s = Hydromancer.state[target]
	if(not s) then
		Hydromancer.stateCount = (Hydromancer.stateCount or 0) + 1
		if(Hydromancer.stateCount % 200 == 0) then
			for id in pairs(Hydromancer.state) do
				if(not isCreature(id)) then
					Hydromancer.state[id] = nil
				end
			end
		end

		s = {stacks = 0, endAt = 0, tick = 1}
		Hydromancer.state[target] = s
	end

	return s
end

function Hydromancer.stacks(target)
	local s = Hydromancer.state[target]
	if(s and s.endAt > now()) then
		return s.stacks
	end

	return 0
end

local function drownLoop(target)
	local s = Hydromancer.state[target]
	if(not s or not isCreature(target) or getCreatureHealth(target) <= 0 or now() >= s.endAt or s.stacks <= 0) then
		if(s) then
			s.active = false
			s.stacks = 0
		end

		return
	end

	if(not isCreature(s.owner) or getCreatureHealth(target) <= 0) then
		s.active = false
		return
	end

	local info = getTileInfo(getCreaturePosition(target))
	if(type(info) == "table" and info.protection == true) then
		s.active = false
		s.stacks = 0
		return
	end

	local amount = s.tick * s.stacks
	doTargetCombatHealth(s.owner, target, COMBAT_DROWNDAMAGE, -amount, -amount, CONST_ME_LOSEENERGY)
	addEvent(drownLoop, 1000, target)
end

function Hydromancer.addStacks(cid, target, count)
	if(not isCreature(target) or getCreatureHealth(target) <= 0) then
		return 0
	end

	local s = state(target)
	if(s.endAt <= now()) then
		s.stacks = 0
	end

	s.owner = cid
	s.stacks = math.min(Hydromancer.limit(cid), s.stacks + (count or 1) + (field(cid, "stackPlus") or 0))
	s.endAt = now() + Hydromancer.stackSeconds + (field(cid, "stackLong") or 0)
	s.tick = math.max(1, math.floor((getPlayerLevel(cid) / 40 + Hydromancer.power(cid) * 0.06) * (1 + (field(cid, "tickPower") or 0) / 100)))
	if(isMonster(target)) then
		Glyphs.reduceResistance(target, COMBAT_DROWNDAMAGE, Hydromancer.ampPerStack * s.stacks, (s.endAt - now()) * 1000)
	end

	if(not s.active) then
		s.active = true
		addEvent(drownLoop, 1000, target)
	end

	return s.stacks
end

function Hydromancer.clearStacks(target)
	local s = Hydromancer.state[target]
	if(s) then
		s.stacks = 0
		s.endAt = 0
	end

	if(isMonster(target)) then
		Glyphs.restoreResistance(target, COMBAT_DROWNDAMAGE)
	end
end

-- Damage ------------------------------------------------------------------------------------------------------------------------

function Hydromancer.hit(cid, target, fmin, fmax, options)
	options = options or {}
	if(not isCreature(cid) or not Archer.valid(cid, target)) then
		return false
	end

	local min, max = Hydromancer.values(cid, fmin, fmax)
	local damage = math.random(math.min(min, max), math.max(min, max)) * (options.mult or 1)
	-- nodes: drench (+% per stack of Drowning on the target) and ebb (more damage against a target that is low on health)
	local drench, ebb = field(cid, "drench"), field(cid, "ebb")
	if(drench) then
		damage = damage * (1 + drench.percent / 100 * math.min(drench.max, Hydromancer.stacks(target)))
	end

	if(ebb and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * ebb.below) then
		damage = damage * ebb.damage
	end

	damage = math.max(1, math.floor(damage))
	if(not doTargetCombatHealth(cid, target, COMBAT_DROWNDAMAGE, -damage, -damage, options.effect or CONST_ME_LOSEENERGY)) then
		return false
	end

	if(not options.noStack and isCreature(target) and getCreatureHealth(target) > 0) then
		Hydromancer.addStacks(cid, target, options.stacks or 1)
	end

	return damage
end

function Hydromancer.areaHit(cid, enemies, fmin, fmax, options)
	local hit = 0
	for _, tid in ipairs(enemies) do
		if(Hydromancer.hit(cid, tid, fmin, fmax, options)) then
			hit = hit + 1
		end
	end

	return hit
end

-- Control -----------------------------------------------------------------------------------------------------------------------

-- Movement is GRADUAL: the first tile is moved right away and each next one Hydromancer.moveInterval ms (150) later. A new push/pull on the
-- same creature replaces the one in progress. A step that is refused (wall, protection zone, blocked tile...) ends the movement.
local function startMove(tid)
	Hydromancer.moves = Hydromancer.moves or {}
	Hydromancer.moveToken = (Hydromancer.moveToken or 0) + 1
	Hydromancer.moves[tid] = Hydromancer.moveToken
	return Hydromancer.moveToken
end

local function moveStep(tid, token, left, directionOf)
	if(Hydromancer.moves[tid] ~= token) then
		return
	end

	if(left <= 0 or not isCreature(tid) or getCreatureHealth(tid) <= 0) then
		Hydromancer.moves[tid] = nil
		return
	end

	local direction = directionOf(getCreaturePosition(tid))
	if(not direction or not Push.creature(tid, direction)) then
		Hydromancer.moves[tid] = nil
		return
	end

	if(left > 1) then
		addEvent(moveStep, Hydromancer.moveInterval, tid, token, left - 1, directionOf)
	else
		Hydromancer.moves[tid] = nil
	end
end

-- pushes the creature up to `sqm` tiles away from `from` (the position of the caster when the spell was cast by default), one tile every 150 ms
function Hydromancer.push(cid, tid, sqm, from)
	if(not Hydromancer.canMove(cid, tid)) then
		return false
	end

	local origin = from or getCreaturePosition(cid)
	origin = {x = origin.x, y = origin.y, z = origin.z}
	moveStep(tid, startMove(tid), sqm, function(pos)
		return Push.direction(origin, pos)
	end)

	return true
end

-- pulls the creature up to `sqm` tiles towards `to` (the position of the caster by default), stopping next to it, one tile every 150 ms
function Hydromancer.pull(cid, tid, sqm, to)
	if(not Hydromancer.canMove(cid, tid)) then
		return false
	end

	local target = to or getCreaturePosition(cid)
	target = {x = target.x, y = target.y, z = target.z}
	moveStep(tid, startMove(tid), sqm, function(pos)
		if(pos.z ~= target.z or getDistanceBetween(pos, target) <= 1) then
			return nil
		end

		return Push.direction(pos, target)
	end)

	return true
end

-- exhaust: groups = list of spell groups ("attack", "support", "healing", "special"). A player gets the group cooldowns; a monster
-- (no spell groups) is slowed by `slow` (0 to 1) for the same time. Returns true when it took effect.
function Hydromancer.exhaust(cid, tid, groups, ms, slow)
	if(not Hydromancer.canMove(cid, tid)) then
		return false
	end

	ms = ms + (field(cid, "exhaustLong") or 0) -- node
	if(isPlayer(tid)) then
		for _, name in ipairs(groups) do
			local condition = createConditionObject(CONDITION_SPELLGROUPCOOLDOWN, ms, false, Hydromancer.groups[name])
			doAddCondition(tid, condition)
		end

		doSendMagicEffect(getCreaturePosition(tid), CONST_ME_WATERSPLASH)
		return true
	end

	Glyphs.paralyze(cid, tid, slow or 0.5, ms)
	doSendMagicEffect(getCreaturePosition(tid), CONST_ME_WATERSPLASH)
	return true
end

-- Healing -----------------------------------------------------------------------------------------------------------------------

-- rolls a heal (level/5 + magic level x factor) without applying it
function Hydromancer.healRoll(cid, fmin, fmax, mult)
	local min, max = Hydromancer.values(cid, fmin, fmax, true)
	return math.max(1, math.floor(math.random(math.min(min, max), math.max(min, max)) * (mult or 1)))
end

function Hydromancer.heal(cid, tid, fmin, fmax, mult)
	local amount = Hydromancer.healRoll(cid, fmin, fmax, mult)
	doCreatureAddHealth(tid, amount)
	doSendMagicEffect(getCreaturePosition(tid), CONST_ME_LOSEENERGY)
	return amount
end

-- the nearest ally under your target; yourself when you have no ally target
function Hydromancer.healTarget(cid, maxDistance)
	local target = getCreatureTarget(cid)
	if(target ~= 0 and target ~= cid and isPlayer(target) and Cleric.isAlly(cid, target) and getCreatureHealth(target) > 0) then
		local from, to = getCreaturePosition(cid), getCreaturePosition(target)
		if(from.z == to.z and getDistanceBetween(from, to) <= maxDistance and isSightClear(from, to, true)) then
			return target
		end
	end

	return cid
end

function Hydromancer.clear(cid)
	Hydromancer.state[cid] = nil
end
