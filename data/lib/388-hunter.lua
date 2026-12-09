-- Hunter helpers shared by the Hunter / Wildmaster spells (data/spells/scripts/hunter/*). Spell ids 382 to 405. Design: doc/sistemas/72-hunter.md
--
-- A hunter of TRAPS, MARKS and a PET. He prepares the ground (traps that trigger when a monster steps on them), marks the prey (+10% damage taken from
-- everybody, and Focus for the next big shot) and fights beside ONE tamed monster (data/lib/389-hunter-pets.lua).
--   * Power = distance skill + attack of the distance weapon in the hands (Archer.power). Any distance weapon: bow, crossbow, spear, throwing weapon.
--   * TRAPS: each spell throws 2 at random free tiles around you (3 sqm, never walls or protection zones); up to 4 in the ground (Wildmaster 6), armed after 1 s,
--     they last 10 s and trigger when a MONSTER steps on them (never players or summons).
--   * MARK: the prey takes 10% more damage of every element for 15 s (a negative resistance, so the pet and the party also profit). One mark at a time
--     (Wildmaster 2). Hitting a marked prey builds FOCUS (max 5): the big shots spend it for +10% damage each. When the prey dies you recover mana.
-- The state lives in the Lua state of the SPELLS (a globalevent runs in another Lua state and never sees it): the half second loop that springs the
-- traps, keeps the marks and the pet is an addEvent chain started by the spells (Hunter.ensureLoop).
--
-- Hunter.power(cid) / values(cid, fmin, fmax[, raw]) / hit(cid, target, fmin, fmax[, o]) / area(cid, pos, radius, fmin, fmax[, o])
-- Hunter.state(cid)   {focus, marks, eagleUntil, ...}
-- Hunter.mark / isMarked / marked / addFocus / focus / spendFocus
-- Hunter.placeTrap(cid, kind, pos) / trapPosition(cid) / traps(cid) / maxTraps(cid)
-- Hunter.glyph(cid, name)     active glyph of a spell (data/lib/403-glyphs.lua, key hunter/<name>)
-- Hunter.ensureLoop(cid)      starts the half second loop (it stops by itself when there is nothing to watch)
-- SubIds of the conditions: 9600 Eagle Eye, 9601 Pack Tactics (owner), 9602 Wild Bond (owner), 9603 Armored Lure, 9604 and 9605 shields of the pet, 9610 Hunter Aegis.
-- Skill tree (data/lib/403-hunter.lua = engine, 403-trees-hunter.lua = trees): Hunter.cast(cid, name) at the start of each spell (after the target is valid), Hunter.strike(cid, name, enemies)
-- after the damage. Hunter.current / Hunter.field(cid, name) give the fields of the nodes to values, hit, the Focus, the marks and the traps. A trap springs with the glyph (and the nodes) it
-- was put with: Hunter.spring makes that glyph the current one while the trap works.

Hunter = {
	baseTraps = 4,
	promotedTraps = 6,
	trapSeconds = 10,
	armSeconds = 1,
	trapRadius = 3, -- the traps fall at random tiles within this many sqm of the caster
	trapsPerCast = 2,
	trapDamage = 0.7, -- the damage of every trap hit (balance round of 2026-12-06)
	markSeconds = 15,
	baseMarks = 1,
	promotedMarks = 2,
	markPercent = 10,
	focusMax = 5,
	focusStep = 0.10, -- +10% damage per Focus spent
	eagleRange = 2,
	loopMs = 500,
	states = {},
	traps = {}, -- trap id -> {id, owner, pos, kind, armAt, expires, glyph}
	nextTrapId = 0,
	loops = {},
	current = nil -- {cid, key, name, glyph} of the spell being cast (glyph + nodes of the skill tree), set by Hunter.select (data/lib/403-hunter.lua); nil outside a cast
}

local function now()
	return os.time()
end

-- field of the glyph (with the nodes of the tree) of the spell this caster is casting right now; nil outside a cast
local function field(cid, name)
	local current = Hunter.current
	if(current and current.cid == cid and current.glyph) then
		return current.glyph[name]
	end

	return nil
end

Hunter.field = field

local ALL_COMBATS = {COMBAT_PHYSICALDAMAGE, COMBAT_FIREDAMAGE, COMBAT_EARTHDAMAGE, COMBAT_ICEDAMAGE, COMBAT_ENERGYDAMAGE, COMBAT_HOLYDAMAGE, COMBAT_DEATHDAMAGE}

function Hunter.glyph(cid, name)
	return Glyphs and Glyphs.get and (Glyphs.get(cid, "hunter/" .. name)) or nil
end

function Hunter.cancel(cid, text)
	doPlayerSendCancel(cid, text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return false
end

function Hunter.promoted(cid)
	return getPlayerVocation(cid) == 34
end

function Hunter.isBoss(tid)
	return Hydromancer and Hydromancer.isBoss and Hydromancer.isBoss(tid) or false
end

-- State ---------------------------------------------------------------------------------------------------------------------------

function Hunter.state(cid)
	local st = Hunter.states[cid]
	if(not st) then
		st = {focus = 0, marks = {}, markOrder = {}, eagleUntil = 0, packUntil = 0, bondUntil = 0, tick = 0}
		Hunter.states[cid] = st
	end

	return st
end

function Hunter.eagle(cid)
	return now() < Hunter.state(cid).eagleUntil
end

function Hunter.bond(cid)
	return now() < Hunter.state(cid).bondUntil
end

-- maximum range of a spell: its base range, +2 sqm with Eagle Eye
function Hunter.range(cid, base)
	local st = Hunter.state(cid)
	return base + (now() < st.eagleUntil and (st.eagleRange or Hunter.eagleRange) or 0)
end

-- Damage --------------------------------------------------------------------------------------------------------------------------

function Hunter.power(cid)
	return Archer.power(cid)
end

local function multiplier(cid)
	return Hunter.bond(cid) and (Hunter.state(cid).bondBonus or 1.2) or 1
end

function Hunter.values(cid, fmin, fmax, raw)
	local base, power = getPlayerLevel(cid) / 5, Hunter.power(cid)
	local mult = 1
	if(not raw) then
		mult = ((SpellBalance and SpellBalance.classDamage(cid)) or 1) * multiplier(cid)
	end

	local current = Hunter.current
	if(current and current.cid == cid) then
		mult = mult * Glyphs.multiplier(cid, current.key, raw and "healing" or "damage") -- glyph + nodes: damage, focusFire, packFury, ambush (data/lib/403-trees-hunter.lua)
	end

	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

local EFFECTS = {
	[COMBAT_PHYSICALDAMAGE] = CONST_ME_BLOCKHIT, [COMBAT_FIREDAMAGE] = CONST_ME_FIREAREA, [COMBAT_EARTHDAMAGE] = CONST_ME_POISONAREA,
	[COMBAT_ICEDAMAGE] = CONST_ME_ICEAREA, [COMBAT_ENERGYDAMAGE] = CONST_ME_ENERGYAREA, [COMBAT_HOLYDAMAGE] = CONST_ME_HOLYAREA,
	[COMBAT_DEATHDAMAGE] = CONST_ME_MORTAREA
}

function Hunter.effectOf(combat)
	return EFFECTS[combat] or CONST_ME_BLOCKHIT
end

-- one hit (o.combat, o.mult, o.effect, o.ani = distance animation from the hunter, o.focus = builds Focus if the target is marked)
-- returns true and the average damage
function Hunter.hit(cid, target, fmin, fmax, o)
	o = o or {}
	if(not isCreature(cid) or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return false
	end

	local combat = o.combat or COMBAT_PHYSICALDAMAGE
	local min, max = Hunter.values(cid, fmin, fmax)
	local mult = o.mult or 1
	-- nodes: markHunter (more damage against a marked prey) and hunger (more damage against a target that is low on health)
	local markHunter, hunger = field(cid, "markHunter"), field(cid, "hunger")
	if(markHunter and Hunter.isMarked(cid, target)) then
		mult = mult * (1 + markHunter.percent / 100)
	end

	if(hunger and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * hunger.below) then
		mult = mult * hunger.damage
	end

	-- a monster marked already takes more damage through its resistance; any other creature takes it here
	if(not isMonster(target) and Hunter.isMarked(cid, target)) then
		mult = mult * (1 + Hunter.markPercent / 100)
	end

	if(o.ani) then
		doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), o.ani)
	end

	doTargetCombatHealth(cid, target, combat, -math.floor(min * mult), -math.floor(max * mult), o.effect or Hunter.effectOf(combat))
	if(o.focus and Hunter.isMarked(cid, target)) then
		Hunter.addFocus(cid, 1 + (field(cid, "focusPlus") or 0))
	end

	return true, math.floor((min + max) / 2 * mult)
end

function Hunter.enemies(cid, pos, radius)
	return Archer.enemies(cid, pos, radius)
end

-- every enemy within `radius` of pos; returns how many were hit
function Hunter.area(cid, pos, radius, fmin, fmax, o)
	local hits = 0
	for _, tid in ipairs(Hunter.enemies(cid, pos, radius)) do
		if(Hunter.hit(cid, tid, fmin, fmax, o)) then
			hits = hits + 1
		end
	end

	return hits
end

-- the current target, in sight and within `base` sqm (+2 with Eagle Eye); cancels the spell when there is none (returns nil)
function Hunter.target(cid, base)
	return Archer.target(cid, Hunter.range(cid, base))
end

-- Statuses ------------------------------------------------------------------------------------------------------------------------

-- slows the target (bosses are slowed at most 40%)
function Hunter.slow(cid, target, percent, ms)
	if(not isMonster(target)) then
		return false
	end

	if(Hunter.isBoss(target)) then
		percent = math.min(percent, 0.4)
	end

	return Glyphs.paralyze(cid, target, percent, ms)
end

-- the monster takes `percent` more damage of every element for `ms` (bosses too: it is just damage)
function Hunter.weaken(target, percent, ms)
	for _, combat in ipairs(ALL_COMBATS) do
		Glyphs.reduceResistance(target, combat, percent, ms)
	end
end

function Hunter.unweaken(target)
	for _, combat in ipairs(ALL_COMBATS) do
		Glyphs.restoreResistance(target, combat)
	end
end

-- Focus ---------------------------------------------------------------------------------------------------------------------------

function Hunter.focus(cid)
	return Hunter.state(cid).focus
end

local function showFocus(cid)
	local st = Hunter.state(cid)
	if(st.focus <= 0) then
		removeCreatureBuff(cid, "Focus")
		return
	end

	addCreatureBuff(cid, {
		name = "Focus", category = "Focus", duration = 20000, stacks = st.focus,
		description = "Each point makes your next big shot (Piercing Arrow, Rain of Arrows, Kill Shot) 10% stronger. Built by hitting a marked prey."
	})
end

function Hunter.addFocus(cid, amount)
	local st = Hunter.state(cid)
	st.focus = math.min(Hunter.focusMax + (field(cid, "focusCap") or 0), st.focus + amount)
	showFocus(cid)
end

-- spends all the Focus: returns how many points there were
function Hunter.spendFocus(cid)
	local st = Hunter.state(cid)
	local spent = st.focus
	st.focus = 0
	if(spent > 0) then
		showFocus(cid)
	end

	return spent
end

-- 1 + 10% per point (use with the points spent)
function Hunter.focusMult(points, cid)
	return 1 + points * (Hunter.focusStep + (cid and (field(cid, "focusPower") or 0) / 100 or 0)) -- cid: the node focusPower adds more damage per point
end

-- Marks ---------------------------------------------------------------------------------------------------------------------------

function Hunter.maxMarks(cid)
	return (Hunter.promoted(cid) and Hunter.promotedMarks or Hunter.baseMarks) + (field(cid, "markMax") or 0)
end

function Hunter.isMarked(cid, tid)
	local mark = Hunter.state(cid).marks[tid]
	return mark ~= nil and mark.expires > now()
end

local function dropMark(cid, tid)
	local st = Hunter.state(cid)
	st.marks[tid] = nil
	for index, id in ipairs(st.markOrder) do
		if(id == tid) then
			table.remove(st.markOrder, index)
			break
		end
	end
end

function Hunter.mark(cid, target, seconds, percent)
	local st = Hunter.state(cid)
	seconds = (seconds or Hunter.markSeconds) + (field(cid, "markLong") or 0)
	percent = (percent or Hunter.markPercent) + (field(cid, "markPlus") or 0)
	if(not st.marks[target]) then
		table.insert(st.markOrder, target)
		while(#st.markOrder > Hunter.maxMarks(cid)) do
			local old = st.markOrder[1]
			if(isCreature(old)) then
				Hunter.unweaken(old)
			end

			dropMark(cid, old)
		end
	end

	st.marks[target] = {expires = now() + seconds}
	if(isMonster(target)) then
		Hunter.weaken(target, percent, seconds * 1000)
	end

	doSendMagicEffect(getCreaturePosition(target), CONST_ME_MAGIC_RED)
	Hunter.ensureLoop(cid)
	return true
end

-- the marked creature the hunter is fighting: his target if it is marked, otherwise the oldest living mark (0 when there is none)
function Hunter.marked(cid)
	local st = Hunter.state(cid)
	local target = getCreatureTarget(cid)
	if(target and target ~= 0 and Hunter.isMarked(cid, target) and isCreature(target)) then
		return target
	end

	for _, tid in ipairs(st.markOrder) do
		if(isCreature(tid) and getCreatureHealth(tid) > 0 and Hunter.isMarked(cid, tid)) then
			return tid
		end
	end

	return 0
end

-- Traps ---------------------------------------------------------------------------------------------------------------------------

function Hunter.maxTraps(cid)
	return (Hunter.promoted(cid) and Hunter.promotedTraps or Hunter.baseTraps) + (field(cid, "trapMax") or 0)
end

function Hunter.trapsOf(cid)
	local list = {}
	for id, trap in pairs(Hunter.traps) do
		if(trap.owner == cid) then
			table.insert(list, trap)
		end
	end

	table.sort(list, function(a, b) return a.id < b.id end)
	return list
end

local function trapAt(pos)
	for _, trap in pairs(Hunter.traps) do
		if(trap.pos.x == pos.x and trap.pos.y == pos.y and trap.pos.z == pos.z) then
			return trap
		end
	end

	return nil
end

-- where the traps go: `count` different random tiles within Hunter.trapRadius of the caster that exist, are walkable (no walls), are not a protection zone,
-- are in sight of the caster and do not have a trap yet. Returns a list (shorter than `count`, even empty, when there is no room)
function Hunter.trapPositions(cid, count)
	local from, radius = getCreaturePosition(cid), Hunter.trapRadius
	local free = {}
	for dx = -radius, radius do
		for dy = -radius, radius do
			if(dx ~= 0 or dy ~= 0) then
				local pos = {x = from.x + dx, y = from.y + dy, z = from.z}
				if(not trapAt(pos) and Attacks.tileOpen(cid, pos, true) and isSightClear(from, pos, true)) then
					table.insert(free, pos)
				end
			end
		end
	end

	local list = {}
	while(#list < count and #free > 0) do
		table.insert(list, table.remove(free, math.random(#free)))
	end

	return list
end

local TRAP_EFFECT = {
	snare = CONST_ME_GREEN_RINGS, spike = CONST_ME_BLOCKHIT, frost = CONST_ME_ICEAREA, fire = CONST_ME_FIREAREA, poison = CONST_ME_POISONAREA,
	shock = CONST_ME_ENERGYAREA, lure = CONST_ME_HEARTS, blast = CONST_ME_EXPLOSIONAREA
}

function Hunter.trapEffect(kind)
	return TRAP_EFFECT[kind] or CONST_ME_MAGIC_RED
end

function Hunter.removeTrap(id)
	Hunter.traps[id] = nil
end

-- puts a trap of that kind on pos. glyph = the table of the glyph of the spell (kept in the trap, read when it springs)
function Hunter.placeTrap(cid, kind, pos, glyph)
	if(not pos) then
		return Hunter.cancel(cid, "There is no room for a trap here.")
	end

	local mine = Hunter.trapsOf(cid)
	while(#mine >= Hunter.maxTraps(cid)) do
		Hunter.removeTrap(mine[1].id)
		table.remove(mine, 1)
	end

	Hunter.nextTrapId = Hunter.nextTrapId + 1
	local arm = field(cid, "trapQuick") and 0 or Hunter.armSeconds -- node: the trap is armed at once
	local trap = {id = Hunter.nextTrapId, owner = cid, pos = pos, kind = kind, armAt = now() + arm, expires = now() + Hunter.trapSeconds + (field(cid, "trapLong") or 0), glyph = glyph}
	Hunter.traps[trap.id] = trap
	doSendMagicEffect(pos, CONST_ME_TELEPORT)
	Hunter.ensureLoop(cid)
	return trap
end

local TRAP_ANI = {
	snare = CONST_ANI_SMALLSTONE, spike = CONST_ANI_THROWINGKNIFE, frost = CONST_ANI_SMALLICE, fire = CONST_ANI_FIRE, poison = CONST_ANI_POISON,
	shock = CONST_ANI_ENERGY, lure = CONST_ANI_GREENSTAR, blast = CONST_ANI_EXPLOSION
}

-- the spell of a trap: throws Hunter.trapsPerCast traps (with the distance animation of their kind) to random tiles around the caster
function Hunter.placeTraps(cid, kind, glyph)
	local positions = Hunter.trapPositions(cid, Hunter.trapsPerCast + (field(cid, "trapMore") or 0))
	if(#positions == 0) then
		return Hunter.cancel(cid, "There is no room for a trap here.")
	end

	local from = getCreaturePosition(cid)
	for _, pos in ipairs(positions) do
		doSendDistanceShoot(from, pos, TRAP_ANI[kind] or CONST_ANI_SMALLSTONE)
		Hunter.placeTrap(cid, kind, pos, glyph)
	end

	return true
end

-- the traps that spring: Hunter.springs[kind] = function(owner, trap, victim) (defined in data/spells/scripts/hunter/traps.lua... see Hunter.defineTrap)
Hunter.springs = {}

function Hunter.defineTrap(kind, fn)
	Hunter.springs[kind] = fn
end

-- the spell of each kind of trap (the key of its glyph)
Hunter.trapSpells = {snare = "snare trap", spike = "spike trap", frost = "frost trap", fire = "fire trap", poison = "poison trap", shock = "shock trap", lure = "lure trap", blast = "blast trap"}

function Hunter.spring(trap, victim)
	Hunter.removeTrap(trap.id)
	local fn = Hunter.springs[trap.kind]
	if(fn and isPlayer(trap.owner)) then
		doSendMagicEffect(trap.pos, Hunter.trapEffect(trap.kind))
		-- the trap works with the glyph (and the nodes) it was put with
		local name = Hunter.trapSpells[trap.kind]
		local token = {cid = trap.owner, key = "hunter/" .. tostring(name), name = name, glyph = trap.glyph}
		Hunter.current = token
		trap.token = token
		fn(trap.owner, trap, victim)
		if(Hunter.afterSpring) then
			Hunter.afterSpring(trap.owner, trap, victim)
		end

		if(Hunter.current == token) then
			Hunter.current = nil
		end
	end
end

-- Loop ----------------------------------------------------------------------------------------------------------------------------

local function checkTraps(cid)
	local t = now()
	for _, trap in ipairs(Hunter.trapsOf(cid)) do
		if(t >= trap.expires) then
			Hunter.removeTrap(trap.id)
			doSendMagicEffect(trap.pos, CONST_ME_POFF)
		elseif(t >= trap.armAt) then
			local top = getTopCreature(trap.pos)
			local tid = top and top.uid or 0
			if(tid ~= 0 and isMonster(tid) and Archer.valid(cid, tid)) then
				Hunter.spring(trap, tid)
			end
		end
	end
end

local function checkMarks(cid, showEffect)
	local st = Hunter.state(cid)
	for _, tid in ipairs({unpack(st.markOrder)}) do
		local mark = st.marks[tid]
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			-- the prey is dead: mana back and Focus
			dropMark(cid, tid)
			local gain = math.floor(getCreatureMaxMana(cid) * 0.04)
			if(gain > 0) then
				doPlayerAddMana(cid, gain)
			end

			Hunter.addFocus(cid, 2)
			doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
		elseif(not mark or mark.expires <= now()) then
			dropMark(cid, tid)
		elseif(showEffect) then
			doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_RED)
		end
	end
end

local function showTraps(cid)
	for _, trap in ipairs(Hunter.trapsOf(cid)) do
		if(now() >= trap.armAt) then
			doSendMagicEffect(trap.pos, Hunter.trapEffect(trap.kind))
		end
	end
end

local function clearAll(cid)
	for _, trap in ipairs(Hunter.trapsOf(cid)) do
		Hunter.removeTrap(trap.id)
	end

	local st = Hunter.states[cid]
	if(st) then
		for tid in pairs(st.marks) do
			if(isCreature(tid)) then
				Hunter.unweaken(tid)
			end
		end
	end

	Hunter.states[cid] = nil
end

-- true while there is something to watch (traps, marks, a pet)
function Hunter.busy(cid)
	if(#Hunter.trapsOf(cid) > 0) then
		return true
	end

	local st = Hunter.states[cid]
	if(st and #st.markOrder > 0) then
		return true
	end

	return HunterPets and HunterPets.busy and HunterPets.busy(cid) or false
end

function Hunter.loop(cid)
	if(not isPlayer(cid)) then
		if(HunterPets and HunterPets.logout) then
			HunterPets.logout(cid)
		end

		clearAll(cid)
		Hunter.loops[cid] = nil
		return
	end

	if(getCreatureHealth(cid) <= 0) then
		clearAll(cid)
		if(HunterPets and HunterPets.owner_died) then
			HunterPets.owner_died(cid)
		end
	else
		local st = Hunter.state(cid)
		st.tick = st.tick + 1
		checkTraps(cid)
		checkMarks(cid, st.tick % 4 == 0)
		if(st.tick % 2 == 0) then -- the armed traps flash every second
			showTraps(cid)
		end

		if(HunterPets and HunterPets.tick) then
			HunterPets.tick(cid)
		end
	end

	if(Hunter.busy(cid)) then
		addEvent(Hunter.loop, Hunter.loopMs, cid)
	else
		Hunter.loops[cid] = nil
	end
end

function Hunter.ensureLoop(cid)
	if(Hunter.loops[cid]) then
		return
	end

	Hunter.loops[cid] = true
	addEvent(Hunter.loop, Hunter.loopMs, cid)
end
