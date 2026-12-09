-- Strike engine: the common part of the single-target "Strike" spells (Energy, Terra, Ice, Death Strike). A spell script only
-- describes itself:
--
--   local strike = Strike.new({key = "attack/terra strike", element = COMBAT_EARTHDAMAGE, effect = CONST_ME_CARNIPHILA,
--     animation = CONST_ANI_EARTH, dotField = "poison", dotType = CONDITION_POISON, afflicted = CONDITION_POISON})
--   function onCastSpell(cid, var) return strike.cast(cid, var) end
--
-- Everything else comes from `Glyphs.get(cid, key)`: the glyph fields plus the fields of the spell tree nodes (data/lib/403-spelltree.lua),
-- so one engine serves every spell. Fields it understands (all optional):
--
--   shapes (how the strike reaches the targets)
--     multi = {hits, interval}              the strike repeats on the same target (or tile) every `interval` ms
--     chain = {bounces, damage, range, delay}   after the hit it jumps to other creatures near the last one
--     pierce = {length}                     goes through the target and hits everything on the line, up to `length` sqm
--     pierceRamp = percent                  each creature already hit on the line adds this % damage to the next
--   before the hit
--     resist = {percent, duration}          lowers the resistance of the strike's element of the monster
--     resistAll = {percent, duration}       the same, for every element
--     execute = {below, damage}             `damage` times more against a target with `below`% of health or less
--     afflicted = {percent}                 +percent% damage against a target that has the condition `config.afflicted`
--     focus = {percent, max, duration}      each cast on the same target within `duration` s adds `percent`% damage, up to `max` stacks
--   after the hit
--     config.dotField = {percent, ticks, interval}   the status of the spell (poison, curse, shock): a % of the hit over time
--     splash = {radius, share}              the status also lands on the creatures within `radius` sqm of the target, with `share` of it
--     chill = {percent, duration}           slows the target (the lighter slow); paralyze = same, the strong one (applied after chill)
--     lineSlow = {percent, duration}        slows every creature a piercing strike goes through
--     stun = {chance, ms}                   `chance`% to stop the target for `ms` (every hit of a multi strike)
--     leech = {life}                        heals the caster by `life`% of the damage dealt
--     detonate = {below}                    a target with `below`% of health or less and the status takes all the rest of it at once
--     onKill = {haste}                      haste (ms) when the hit kills the target
--     chainDot = {percent, ticks, interval} the creatures a chain bounces to get the status too (percent of the average hit)
--
-- Helpers for the node definitions: Strike.addDot / addSlow / addResist merge into the fields so nodes and glyphs add up.
Strike = {}

local rolls = {} -- caster -> damage rolled by the main hit (already multiplied by the scale of the cast)
local marks = {} -- caster .. key -> {target, stacks, expires} of the focus field

local ALL_ELEMENTS = {COMBAT_PHYSICALDAMAGE, COMBAT_FIREDAMAGE, COMBAT_EARTHDAMAGE, COMBAT_ENERGYDAMAGE, COMBAT_ICEDAMAGE, COMBAT_DEATHDAMAGE, COMBAT_HOLYDAMAGE}

-- --- helpers for the nodes -----------------------------------------------------------------------------------------

-- adds a status over time to t[field]: percents add up, the longest duration wins
function Strike.addDot(t, field, percent, ticks, interval)
	local old = t[field]
	if(old) then
		t[field] = {percent = old.percent + percent, ticks = math.max(old.ticks, ticks), interval = old.interval}
	else
		t[field] = {percent = percent, ticks = ticks, interval = interval}
	end
end

function Strike.addResist(t, field, percent, duration)
	local old = t[field]
	if(old) then
		t[field] = {percent = old.percent + percent, duration = math.max(old.duration, duration)}
	else
		t[field] = {percent = percent, duration = duration}
	end
end

-- --- small utilities -----------------------------------------------------------------------------------------------

-- average damage of the formula of the strikes (positive), before SpellBalance
local function average(cid)
	local level, magic = getPlayerLevel(cid), getPlayerMagLevel(cid)
	return ((level / 5 + magic * 1.4 + 10) + (level / 5 + magic * 2.1 + 20)) / 2
end

local function round(value)
	return math.floor(value + 0.5)
end

-- tiles of the line that starts at `from` and goes through `aim`, up to `length` sqm. Stops at walls and at tiles that do not exist
local function linePositions(from, aim, length)
	local dx, dy = aim.x - from.x, aim.y - from.y
	local steps = math.max(math.abs(dx), math.abs(dy))
	if(steps == 0) then
		return {}
	end

	local list = {}
	for i = 1, length do
		local pos = {x = from.x + round(dx * i / steps), y = from.y + round(dy * i / steps), z = from.z}
		if(not getTileInfo(pos) or not isSightClear(from, pos, false)) then
			break
		end

		table.insert(list, pos)
	end

	return list
end

local function creatureAt(pos)
	local thing = getThingFromPos({x = pos.x, y = pos.y, z = pos.z, stackpos = STACKPOS_TOP_CREATURE})
	if(thing and thing.uid and thing.uid > 0 and isCreature(thing.uid)) then
		return thing.uid
	end

	return nil
end

local function alive(target)
	return target and target > 0 and isCreature(target) and getCreatureHealth(target) > 0
end

-- --- the engine ----------------------------------------------------------------------------------------------------

function Strike.new(config)
	local KEY = config.key
	local engine = {}
	local combats = {}

	if(SpellInfo and SpellInfo.register) then
		SpellInfo.register(KEY, config.element, function(cid)
			local level, magic = getPlayerLevel(cid), getPlayerMagLevel(cid)
			return level / 5 + magic * 1.4 + 10, level / 5 + magic * 2.1 + 20
		end)
	end

	-- one combat per scale / animation / tracking. `track` makes the formula roll one value and remember it (the status needs to know the hit)
	local function build(scale, distance, track)
		local combat = createCombatObject()
		setCombatParam(combat, COMBAT_PARAM_TYPE, config.element)
		setCombatParam(combat, COMBAT_PARAM_EFFECT, config.effect)
		if(distance) then
			setCombatParam(combat, COMBAT_PARAM_DISTANCEEFFECT, config.animation)
		end

		Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, function(cid, level, maglevel)
			local min = -(level / 5 + maglevel * 1.4) - 10
			local max = -(level / 5 + maglevel * 2.1) - 20
			if(track) then
				local value = math.random(math.floor(math.min(min, max)), math.floor(math.max(min, max))) * scale
				rolls[cid] = value
				return value, value
			end

			return min * scale, max * scale
		end)

		-- the creatures a chain bounces to catch the status too (config.dotType)
		if(not distance and not track and config.dotType) then
			Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETCREATURE, function(cid, target)
				local glyph = Glyphs.get(cid, KEY)
				if(glyph and glyph.chainDot and isCreature(target) and getCreatureHealth(target) > 0) then
					local total = average(cid) * scale * glyph.chainDot.percent / 100
					total = math.abs(SpellBalance and SpellBalance.scale(cid, KEY, -total) or total)
					Glyphs.dot(cid, target, config.dotType, math.max(1, math.floor(total)), glyph.chainDot.ticks, glyph.chainDot.interval)
				end
			end)
		end

		return combat
	end

	local function getCombat(scale, distance, track)
		local name = string.format("%.4f", scale) .. (distance and "d" or "") .. (track and "t" or "")
		if(not combats[name]) then
			combats[name] = build(scale, distance, track)
		end

		return combats[name]
	end

	local function applyDot(cid, target, dealt, dot)
		if(not config.dotType or not alive(target) or not Glyphs.isEnemy(cid, target)) then
			return
		end

		Glyphs.dot(cid, target, config.dotType, math.max(1, math.floor(dealt * dot.percent / 100)), dot.ticks, dot.interval)
	end

	local function stunTarget(cid, target, stun)
		if(stun and alive(target) and math.random(100) <= stun.chance) then
			if(Glyphs.paralyze(cid, target, 0.99, stun.ms)) then
				doSendMagicEffect(getCreaturePosition(target), CONST_ME_STUN)
			end
		end
	end

	-- repeated hit (multi): same target, or the tile that was aimed at when there was no target
	-- `combat` is built by the cast (not here): SpellBalance finds the spell by walking the stack, and inside an addEvent there is no script
	local function repeatHit(cid, target, pos, left, interval, combat)
		if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
			return
		end

		if(target > 0) then
			if(not isCreature(target) or getCreatureHealth(target) <= 0) then
				return
			end

			local from, to = getCreaturePosition(cid), getCreaturePosition(target)
			if(from.z ~= to.z or getDistanceBetween(from, to) > 6) then
				return
			end

			if(isSightClear(from, to, true)) then
				doCombat(cid, combat, numberToVariant(target))
				local glyph = Glyphs.get(cid, KEY)
				if(glyph) then
					stunTarget(cid, target, glyph.stun)
				end
			end
		else
			doCombat(cid, combat, positionToVariant(pos))
		end

		if(left > 1) then
			addEvent(repeatHit, interval, cid, target, pos, left - 1, interval, combat)
		end
	end

	-- the strike that goes through the target (pierce)
	local function castLine(cid, var, glyph)
		local from = getCreaturePosition(cid)
		local target = Glyphs.aimed(var)
		local aim = target > 0 and getCreaturePosition(target) or variantToPosition(var)
		if(not aim or not aim.x or aim.x == 0) then
			return false
		end

		local list = linePositions(from, aim, glyph.pierce.length)
		local ramp = glyph.pierceRamp and glyph.pierceRamp / 100 or 0
		local hit, count = {}, 0
		for _, pos in ipairs(list) do
			local creature = creatureAt(pos)
			local enemy = creature and creature ~= cid and Glyphs.isEnemy(cid, creature)
			doCombat(cid, getCombat(1 + ramp * count, false, false), positionToVariant(pos))
			if(enemy) then
				count = count + 1
				table.insert(hit, creature)
			end
		end

		if(#list > 0) then
			doSendDistanceShoot(from, list[#list], config.animation)
		end

		if(glyph.lineSlow) then
			for _, creature in ipairs(hit) do
				if(alive(creature)) then
					Glyphs.paralyze(cid, creature, glyph.lineSlow.percent, glyph.lineSlow.duration)
				end
			end
		end

		return true
	end

	function engine.cast(cid, var)
		local glyph = Glyphs.get(cid, KEY)
		if(not glyph) then
			return doCombat(cid, getCombat(1, true, false), var)
		end

		if(glyph.pierce) then
			return castLine(cid, var, glyph)
		end

		local target = Glyphs.aimed(var)
		local valid = target > 0 and isCreature(target)
		local scale, stacks = 1, 0

		if(valid) then
			if(glyph.resist and Glyphs.reduceResistance(target, config.element, glyph.resist.percent, glyph.resist.duration)
				and config.resistEffect) then
				doSendMagicEffect(getCreaturePosition(target), config.resistEffect)
			end

			if(glyph.resistAll) then
				for _, element in ipairs(ALL_ELEMENTS) do
					Glyphs.reduceResistance(target, element, glyph.resistAll.percent, glyph.resistAll.duration)
				end
			end

			if(glyph.execute and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * glyph.execute.below) then
				scale = scale * glyph.execute.damage
			end

			if(glyph.afflicted and config.afflicted and getCreatureCondition(target, config.afflicted)) then
				scale = scale * (1 + glyph.afflicted.percent / 100)
			end

			if(glyph.focus) then
				local mark = marks[cid .. KEY]
				if(mark and mark.target == target and os.time() < mark.expires) then
					stacks = mark.stacks
				end

				scale = scale * (1 + glyph.focus.percent * stacks / 100)
			end
		end

		local pos = (not valid and glyph.multi) and variantToPosition(var) or nil
		local targetPos = valid and getCreaturePosition(target) or nil -- taken now: a target that dies stops existing
		local fromPos = valid and glyph.chain and targetPos or nil

		rolls[cid] = nil
		local ret = doCombat(cid, getCombat(scale, true, true), var)
		local value = rolls[cid]
		rolls[cid] = nil
		if(not ret) then
			return ret
		end

		if(glyph.multi and glyph.multi.hits > 1 and (valid or pos)) then
			addEvent(repeatHit, glyph.multi.interval, cid, valid and target or 0, pos, glyph.multi.hits - 1, glyph.multi.interval,
				getCombat(scale, true, false))
		end

		if(fromPos and glyph.chain.bounces > 0) then
			addEvent(Glyphs.ricochet, glyph.chain.delay or 150, cid, fromPos, {[target] = true}, glyph.chain.bounces, glyph.chain,
				getCombat(glyph.chain.damage or 1, false, false))
		end

		if(not valid) then
			return ret
		end

		local dealt = value and math.abs(SpellBalance and SpellBalance.scale(cid, KEY, value) or value)
		local dot = config.dotField and glyph[config.dotField]

		if(glyph.leech and dealt) then
			doCreatureAddHealth(cid, math.max(1, math.floor(dealt * glyph.leech.life / 100)))
		end

		if(alive(target)) then
			if(dot and dealt) then
				applyDot(cid, target, dealt, dot)

				if(glyph.splash) then
					local radius = glyph.splash.radius
					local share = {percent = dot.percent * glyph.splash.share, ticks = dot.ticks, interval = dot.interval}
					for _, tid in ipairs(getSpectators(targetPos, radius, radius, false) or {}) do
						if(tid ~= target and getDistanceBetween(targetPos, getCreaturePosition(tid)) <= radius) then
							applyDot(cid, tid, dealt, share)
						end
					end
				end

				-- the status is a debt: a target almost dead pays all of what is left at once
				if(glyph.detonate and config.dotType and getCreatureCondition(target, config.dotType)
					and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * glyph.detonate.below) then
					local rest = math.max(1, math.floor(dealt * dot.percent / 100))
					doRemoveCondition(target, config.dotType)
					doTargetCombatHealth(cid, target, config.element, -rest, -rest, config.effect)
				end
			end

			if(glyph.chill) then
				Glyphs.paralyze(cid, target, glyph.chill.percent, glyph.chill.duration)
			end

			if(glyph.paralyze and Glyphs.paralyze(cid, target, glyph.paralyze.percent, glyph.paralyze.duration)
				and config.slowEffect) then
				doSendMagicEffect(getCreaturePosition(target), config.slowEffect)
			end

			stunTarget(cid, target, glyph.stun)
		end

		if(glyph.focus) then
			marks[cid .. KEY] = {target = target, stacks = math.min(glyph.focus.max, stacks + 1), expires = os.time() + glyph.focus.duration}
			if(marks[cid .. KEY].stacks > 1 and alive(target)) then
				doSendAnimatedText(targetPos, "x" .. marks[cid .. KEY].stacks, TEXTCOLOR_ORANGE)
			end
		end

		-- a target that was killed no longer exists (or is at 0 health)
		if(glyph.onKill and (not isCreature(target) or getCreatureHealth(target) <= 0)) then
			Glyphs.haste(cid, glyph.onKill.haste)
		end

		return ret
	end

	return engine
end
