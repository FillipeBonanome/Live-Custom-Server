-- Bard helpers shared by the Bard / Maestro spells (data/spells/scripts/bard/*). Spell ids 343 to 359. Design: doc/sistemas/63-bard.md
--
-- A support of SONGS that also hurts. The Bard keeps ONE song playing (the Maestro keeps two, the second at half strength). A song is switched on and
-- off by casting it (casting the same song again stops it). While it plays:
--   * it costs mana every second (Bard.drain, 3 for the second song of the Maestro) and stops by itself when the mana runs out or the Bard dies;
--   * the Bard and the party members within Bard.radius sqm (Maestro: 6) get the BUFF of the song, refreshed once a second (so whoever leaves
--     the radius loses it in 3 seconds). Without party members the Bard gets 150% of it;
--   * every 2 seconds the song hits every enemy in the radius with a PULSE of damage (physical, holy or death, by song).
--   * every second of song gives 1 point of TEMPO (max 10, Maestro 12). Each point makes the pulses and the Verses (the active spells) 3% stronger.
--     Stopping the songs, or changing the first one, loses it. The Crescendo spends it.
-- Songs: War March (+10% damage, +5% critical chance; physical pulse), Lullaby (regen of health and mana; holy pulse), Ballad of Iron (10% resistance
-- to every element; weak physical pulse), Dissonant Chant (enemies slower and taking 10% more damage; death pulse).
-- Bosses are immune to being slowed and exhausted by the Bard (they still take the damage).
-- The instruments (flute, lyre, lute, harp...) are wands for him (items.xml, weapons.xml).
--
-- Bard.power(cid)                      magic level
-- Bard.values(cid, fmin, fmax[, raw])  min/max = level/5 + magic level * factor, times the balance of the class and the Tempo (raw: neither; heals)
-- Bard.valuesNoBalance(cid, a, b)      the same without the balance (for combat callbacks, which SpellBalance already wraps)
-- Bard.hit(cid, target, fmin, fmax, combatType[, o])         one hit (o.mult, o.effect)
-- Bard.area(cid, pos, area, fmin, fmax, combatType[, o])
-- Bard.element(cid)                    combat type of the first song (physical without song)
-- Bard.tempo(cid) / Bard.maxTempo(cid) / Bard.setTempo(cid, n) / Bard.spendTempo(cid)
-- Bard.toggle(cid, key)                switches a song on or off
-- Bard.songs(cid)                      list of the keys of the active songs
-- Bard.radius(cid) / Bard.allies(cid)  radius, and the party members in it (the Bard included)
-- Bard.tick(cid)                       called once a second by the globalevent "bard"
-- Bard.boost(cid, seconds)             Requiem: the songs count double
-- Bard.remember(cid, fn) / Bard.replay(cid, mult)   the last single-target verse, for the Encore
-- Bard.glyph(cid, name)                active glyph of a spell (data/lib/403-glyphs.lua, key bard/<name>)
-- SubIds of the conditions: 9400 War March, 9401 Ballad of Iron, 9402 Rally shield, 9403 Bard Aegis, 9404 Bard Ward.
-- Skill tree (data/lib/403-bard.lua = engine, 403-trees-bard.lua = trees): Bard.cast(cid, name) at the start of each spell (after the target is valid), Bard.strike(cid, name, enemies)
-- after the damage. Bard.current / Bard.field(cid, name) give the fields of the nodes to values, hit, maxTempo and the Encore (it replays a verse with the nodes of that verse).

Bard = {
	baseRadius = 5,
	promotedRadius = 6,
	baseTempo = 10,
	promotedTempo = 12,
	drain = 6, -- mana per second
	secondDrain = 3,
	soloMult = 1.5,
	secondPower = 0.5,
	pulseEvery = 2, -- seconds
	tempoPerPoint = 0.03,
	state = {}, -- per player: {songs = {keys}, boostUntil = os.time, count = ticks}
	last = {}, -- per player: the last single-target verse (function)
	current = nil -- {cid, key, name, glyph} of the spell being cast (glyph + nodes of the skill tree), set by Bard.select (data/lib/403-bard.lua); nil outside a cast
}

Bard.songDefs = {
	war_march = {name = "War March", combat = COMBAT_PHYSICALDAMAGE, pulse = 1.0, effect = CONST_ME_SOUND_YELLOW,
		description = "Allies near you: +10% damage and +5% critical chance. Pulses of physical damage on the enemies."},
	lullaby = {name = "Lullaby", combat = COMBAT_HOLYDAMAGE, pulse = 1.0, effect = CONST_ME_SOUND_WHITE,
		description = "Allies near you regenerate health and mana every second. Pulses of holy damage on the enemies."},
	ballad = {name = "Ballad of Iron", combat = COMBAT_PHYSICALDAMAGE, pulse = 0.5, effect = CONST_ME_SOUND_YELLOW,
		description = "Allies near you take 10% less damage from every element. Weak pulses of physical damage on the enemies."},
	chant = {name = "Dissonant Chant", combat = COMBAT_DEATHDAMAGE, pulse = 1.0, effect = CONST_ME_SOUND_PURPLE,
		description = "Enemies near you are slower and take 10% more damage. Pulses of death damage on the enemies."}
}

local PULSE = {0.25, 0.35} -- factors of the pulse of a song (times def.pulse)
local ALL_TYPES = {COMBAT_PHYSICALDAMAGE, COMBAT_ENERGYDAMAGE, COMBAT_EARTHDAMAGE, COMBAT_FIREDAMAGE, COMBAT_ICEDAMAGE, COMBAT_HOLYDAMAGE, COMBAT_DEATHDAMAGE, COMBAT_DROWNDAMAGE}

-- Basics ------------------------------------------------------------------------------------------------------------------------

-- field of the glyph (with the nodes of the tree) of the spell this caster is casting right now; nil outside a cast
local function field(cid, name)
	local current = Bard.current
	if(current and current.cid == cid and current.glyph) then
		return current.glyph[name]
	end

	return nil
end

Bard.field = field

function Bard.glyph(cid, name)
	return Glyphs and Glyphs.get and (Glyphs.get(cid, "bard/" .. name)) or nil
end

function Bard.cancel(cid, text)
	doPlayerSendCancel(cid, text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return false
end

function Bard.power(cid)
	return getPlayerMagLevel(cid)
end

function Bard.promoted(cid)
	return getPlayerVocation(cid) == 30
end

function Bard.radius(cid)
	return Bard.promoted(cid) and Bard.promotedRadius or Bard.baseRadius
end

function Bard.maxTempo(cid)
	return (Bard.promoted(cid) and Bard.promotedTempo or Bard.baseTempo) + (field(cid, "tempoMax") or 0)
end

function Bard.maxSongs(cid)
	return Bard.promoted(cid) and 2 or 1
end

function Bard.songs(cid)
	local st = Bard.state[cid]
	return st and st.songs or {}
end

-- Tempo -------------------------------------------------------------------------------------------------------------------------

function Bard.tempo(cid)
	return getCreatureBuffStacks(cid, "Tempo")
end

function Bard.setTempo(cid, points)
	points = math.max(0, math.min(Bard.maxTempo(cid), math.floor(points)))
	if(points <= 0) then
		removeCreatureBuff(cid, "Tempo")
		return 0
	end

	addCreatureBuff(cid, {
		name = "Tempo", category = "Tempo", duration = 4000, stacks = points,
		description = "Each point makes your song pulses and your verses 3% stronger; the Crescendo spends it."
	})
	return points
end

function Bard.spendTempo(cid)
	local points = Bard.tempo(cid)
	removeCreatureBuff(cid, "Tempo")
	return points
end

local function tempoMult(cid)
	return 1 + Bard.tempoPerPoint * Bard.tempo(cid)
end

-- Damage ------------------------------------------------------------------------------------------------------------------------

function Bard.values(cid, fmin, fmax, raw)
	local base, power = getPlayerLevel(cid) / 5, Bard.power(cid)
	local mult = 1
	if(not raw) then
		mult = ((SpellBalance and SpellBalance.classDamage(cid)) or 1) * tempoMult(cid)
	end

	local current = Bard.current
	if(current and current.cid == cid) then
		mult = mult * Glyphs.multiplier(cid, current.key, raw and "healing" or "damage") -- glyph + nodes: damage, healing, cadence, accompany, ensemble (data/lib/403-trees-bard.lua)
	end

	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

function Bard.valuesNoBalance(cid, fmin, fmax)
	local base, power, mult = getPlayerLevel(cid) / 5, Bard.power(cid), tempoMult(cid)
	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

local function effectOf(combatType)
	if(combatType == COMBAT_HOLYDAMAGE) then
		return CONST_ME_SOUND_WHITE
	elseif(combatType == COMBAT_DEATHDAMAGE) then
		return CONST_ME_SOUND_PURPLE
	end

	return CONST_ME_SOUND_YELLOW
end

Bard.effectOf = effectOf

function Bard.hit(cid, target, fmin, fmax, combatType, o)
	o = o or {}
	if(not isCreature(cid) or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return false
	end

	local min, max = Bard.values(cid, fmin, fmax)
	local mult = o.mult or 1
	local breaker = field(cid, "breaker") -- node: more damage against a target that is low on health
	if(breaker and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * breaker.below) then
		mult = mult * breaker.damage
	end

	doTargetCombatHealth(cid, target, combatType, -math.floor(min * mult), -math.floor(max * mult), o.effect or effectOf(combatType))
	return true, math.floor((min + max) / 2 * mult)
end

function Bard.area(cid, pos, area, fmin, fmax, combatType, o)
	o = o or {}
	if(not isCreature(cid)) then
		return false
	end

	local min, max = Bard.values(cid, fmin, fmax)
	local mult = o.mult or 1
	doAreaCombatHealth(cid, combatType, pos, area, -math.floor(min * mult), -math.floor(max * mult), o.effect or effectOf(combatType))
	return true, math.floor((min + max) / 2 * mult)
end

function Bard.element(cid)
	local songs = Bard.songs(cid)
	local def = songs[1] and Bard.songDefs[songs[1]]
	return def and def.combat or COMBAT_PHYSICALDAMAGE
end

-- Targets and control -----------------------------------------------------------------------------------------------------------

function Bard.target(cid, distance)
	return Archer.target(cid, distance)
end

function Bard.enemies(cid, pos, radius)
	return Archer.enemies(cid, pos, radius)
end

function Bard.allies(cid)
	return Glyphs.allies(cid, Bard.radius(cid))
end

function Bard.isBoss(tid)
	return Hydromancer and Hydromancer.isBoss and Hydromancer.isBoss(tid) or false
end

-- percent 0.3 = 30% slower (not bosses)
function Bard.slow(cid, tid, percent, ms)
	if(Bard.isBoss(tid)) then
		return false
	end

	return Glyphs.paralyze(cid, tid, percent, ms)
end

function Bard.push(cid, tid, chance)
	if(Bard.isBoss(tid)) then
		return false
	end

	return Push.away(cid, tid, chance)
end

-- the ally under your target (up to `distance` sqm) or yourself
function Bard.healTarget(cid, distance)
	return Hydromancer.healTarget(cid, distance)
end

function Bard.healRoll(cid, fmin, fmax, mult)
	local min, max = Bard.values(cid, fmin, fmax, true)
	return math.max(1, math.floor(math.random(math.min(min, max), math.max(min, max)) * (mult or 1)))
end

function Bard.heal(cid, tid, fmin, fmax, mult)
	local amount = Bard.healRoll(cid, fmin, fmax, mult)
	doCreatureAddHealth(tid, amount)
	doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
	return amount
end

-- Encore ------------------------------------------------------------------------------------------------------------------------

function Bard.remember(cid, fn)
	Bard.last[cid] = {fn = fn, at = os.time(), snapshot = Bard.current} -- the snapshot: the repeat uses the nodes of the verse
end

function Bard.hasReplay(cid)
	local last = Bard.last[cid]
	return last ~= nil and os.time() - last.at <= 20
end

-- repeats the last verse (single target) with `mult` of the effect; false when there is none (or it is older than 20 seconds)
function Bard.replay(cid, mult)
	local last = Bard.last[cid]
	if(not last or os.time() - last.at > 20) then
		return false
	end

	if(last.snapshot and Bard.restore) then
		Bard.restore(last.snapshot)
	end

	return last.fn(mult) ~= false
end

-- Songs -------------------------------------------------------------------------------------------------------------------------

local function showSongs(cid)
	local st = Bard.state[cid]
	for index = 1, 2 do
		local category = "Song " .. index
		local key = st and st.songs[index]
		if(key) then
			local def = Bard.songDefs[key]
			local suffix = index == 2 and " (second, half strength)" or ""
			addCreatureBuff(cid, {
				name = def.name, category = category, duration = 6 * 60 * 60 * 1000,
				description = def.description .. suffix
			})
		else
			removeCreatureBuff(cid, category)
		end
	end
end

function Bard.stop(cid, text)
	Bard.state[cid] = nil
	if(isCreature(cid)) then
		showSongs(cid)
		removeCreatureBuff(cid, "Tempo")
		if(text) then
			doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, text)
		end
	end
end

-- returns true when a song was switched on, false when it was switched off
function Bard.toggle(cid, key)
	local st = Bard.state[cid]
	if(not st) then
		st = {songs = {}, boostUntil = 0, count = 0}
	end

	for index, active in ipairs(st.songs) do
		if(active == key) then
			table.remove(st.songs, index)
			if(#st.songs == 0) then
				Bard.stop(cid, Bard.songDefs[key].name .. " stopped.")
			else
				Bard.state[cid] = st
				showSongs(cid)
				doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, Bard.songDefs[key].name .. " stopped.")
			end

			return false
		end
	end

	if(#st.songs >= Bard.maxSongs(cid)) then
		-- the second slot of the Maestro is replaced, and the single slot of the Bard
		local slot = Bard.maxSongs(cid)
		st.songs[slot] = key
		if(slot == 1) then
			Bard.setTempo(cid, 0)
		end
	else
		table.insert(st.songs, key)
	end

	Bard.state[cid] = st
	Bard.startLoop(cid)
	showSongs(cid)
	doSendMagicEffect(getCreaturePosition(cid), Bard.songDefs[key].effect)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, Bard.songDefs[key].name .. " started.")
	return true
end

function Bard.boost(cid, seconds)
	local st = Bard.state[cid]
	if(not st) then
		return false
	end

	st.boostUntil = os.time() + seconds
	return true
end

-- the buff of a song on one player. `power` 1 = full strength
local function applyBuff(cid, key, tid, power)
	if(key == "war_march") then
		local condition = createConditionObject(CONDITION_ATTRIBUTES, 3000, true, 9400)
		local amp = math.floor(10 * power)
		for _, param in ipairs({CONDITION_PARAM_ELEMENTAL_AMP_PHYSICAL, CONDITION_PARAM_ELEMENTAL_AMP_ENERGY, CONDITION_PARAM_ELEMENTAL_AMP_EARTH,
			CONDITION_PARAM_ELEMENTAL_AMP_FIRE, CONDITION_PARAM_ELEMENTAL_AMP_ICE, CONDITION_PARAM_ELEMENTAL_AMP_HOLY,
			CONDITION_PARAM_ELEMENTAL_AMP_DEATH, CONDITION_PARAM_ELEMENTAL_AMP_DROWN}) do
			setConditionParam(condition, param, amp)
		end

		setConditionParam(condition, CONDITION_PARAM_CRITICALCHANCE, math.floor(5 * power))
		doAddCondition(tid, condition)
	elseif(key == "ballad") then
		local condition = createConditionObject(CONDITION_ATTRIBUTES, 3000, true, 9401)
		for param, value in pairs(Glyphs.absorbAll(math.min(60, math.floor(10 * power)))) do
			setConditionParam(condition, param, value)
		end

		doAddCondition(tid, condition)
	elseif(key == "lullaby") then
		local base, ml = getPlayerLevel(cid), Bard.power(cid)
		local health = math.max(1, math.floor((base / 20 + ml * 0.25) * power))
		local mana = math.max(1, math.floor((base / 50 + ml * 0.04) * power))
		if(getCreatureHealth(tid) < getCreatureMaxHealth(tid)) then
			doCreatureAddHealth(tid, health)
		end

		if(isPlayer(tid)) then
			doPlayerAddMana(tid, mana)
		end
	end
end

-- the pulse of a song on every enemy in the radius (and the debuff of the Dissonant Chant)
local function pulse(cid, key, power)
	local def = Bard.songDefs[key]
	local pos = getCreaturePosition(cid)
	if(Attacks.inProtectionZone(pos)) then
		return -- no pulses, and no debuffs, from inside a protection zone
	end

	for _, tid in ipairs(Bard.enemies(cid, pos, Bard.radius(cid))) do
		Bard.hit(cid, tid, PULSE[1] * def.pulse, PULSE[2] * def.pulse, def.combat, {mult = power, effect = def.effect})
		if(key == "chant" and isCreature(tid)) then
			Bard.slow(cid, tid, 0.1 * power, 3000)
			if(isMonster(tid)) then
				for _, combatType in ipairs(ALL_TYPES) do
					Glyphs.reduceResistance(tid, combatType, math.floor(10 * power), 3000)
				end
			end
		end
	end
end

-- once a second, for every Bard with a song playing
function Bard.tick(cid)
	local st = Bard.state[cid]
	if(not st) then
		return
	end

	if(not isPlayer(cid) or getCreatureHealth(cid) <= 0 or not isInArray({29, 30}, getPlayerVocation(cid))) then
		Bard.state[cid] = nil
		if(isCreature(cid)) then
			showSongs(cid)
		end

		return
	end

	-- mana
	local cost = Bard.drain + ((#st.songs >= 2) and Bard.secondDrain or 0)

	if(getCreatureMana(cid) < cost) then
		Bard.stop(cid, "Your songs fade: you are out of mana.")
		return
	end

	doPlayerAddMana(cid, -cost)
	doPlayerAddSpentMana(cid, cost) -- the mana spent on the songs counts as magic level tries

	st.count = st.count + 1
	Bard.setTempo(cid, Bard.tempo(cid) + 1)

	local boost = (os.time() < st.boostUntil) and 2 or 1
	local recipients = Bard.allies(cid)
	local solo = (#recipients <= 1) and Bard.soloMult or 1
	local doPulse = (st.count % Bard.pulseEvery == 0)

	for index, key in ipairs(st.songs) do
		local slotPower = (index == 2) and Bard.secondPower or 1
		for _, tid in ipairs(recipients) do
			if(isCreature(tid) and getCreatureHealth(tid) > 0) then
				applyBuff(cid, key, tid, slotPower * boost * solo)
			end
		end

		if(doPulse) then
			pulse(cid, key, slotPower * boost)
		end
	end
end

-- The state of the songs lives in the Lua state of the spells, and a globalevent runs in another Lua state (it never sees Bard.state).
-- So the once-a-second loop is an addEvent chain started by the spell itself.
Bard.loops = Bard.loops or {}

function Bard.loop(cid)
	if(not Bard.state[cid]) then
		Bard.loops[cid] = nil
		return
	end

	Bard.tick(cid)
	if(Bard.state[cid]) then
		addEvent(Bard.loop, 1000, cid)
	else
		Bard.loops[cid] = nil
	end
end

function Bard.startLoop(cid)
	if(Bard.loops[cid]) then
		return
	end

	Bard.loops[cid] = true
	addEvent(Bard.loop, 1000, cid)
end

function Bard.clear(cid)
	Bard.state[cid] = nil
	Bard.last[cid] = nil
end
