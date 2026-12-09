-- Area engine: the common part of the area / wave / beam attack spells (Fire Wave, Energy Beam, Thunderstorm, Great Energy Beam, Great
-- Fireball, Energy Wave). A spell script only describes itself, the same idea as the Strike engine (data/lib/403-strike.lua):
--
--   local spell = AreaSpell.new({key = "attack/fire wave", element = COMBAT_FIREDAMAGE, effect = CONST_ME_HITBYFIRE, animation = CONST_ANI_FIRE,
--     formula = {minl = 5, maxl = 5, minm = 1.2, maxm = 2},               -- level / minl + magic * minm (floors minc / maxc optional)
--     areas = {default = {AREA_WAVE4, AREADIAGONAL_WAVE4}, wide = {...}},  -- area (and diagonal area) of each variant
--     dotField = "burn", dotType = CONDITION_FIRE, afflicted = CONDITION_FIRE})
--   function onCastSpell(cid, var) local ret = spell.cast(cid, var) return ret end   -- never "return spell.cast(...)": a tail call hides the script
--
-- Everything else comes from `Glyphs.get(cid, key)`: the glyph fields plus the fields of the spell tree nodes (data/lib/403-spelltree.lua).
-- "average" below is the average of the formula of the spell with SpellBalance applied. Fields it understands (all optional):
--
--   area variant: area = "name" | broad = true | long / wide / small = true   (the variant of config.areas; broad adds "+broad")
--   on each enemy hit (after the damage)
--     config.dotField = {percent, ticks, interval}   the status of the spell: a percent of the average damage over time
--     afflicted = {percent}, burnBonus = {percent}   extra hit of that % of the average against a target that has the condition `config.afflicted`
--     execute = {below, damage}              an enemy with `below`% of health or less takes an extra (damage - 1) of the average
--     resist = {percent, duration}           the monster loses resistance to the element of the spell;  resistAll = same for every element
--     chill / paralyze = {percent, duration} slows the target;   stun = {chance, ms}  chance to stop it
--     blast = {share}                        a burning target explodes (cross of 5 tiles) for `share` of the average
--   zone = {chance, ticks, interval, percent, slow}   a tile hit may keep zapping: `ticks` hits that deal `percent`% in total; `slow` = {percent, duration}
--   after the cast (everything that needs to know all the creatures hit)
--     crowdHaste = {min, duration}           haste when the spell hits `min` or more enemies
--     crowd = {percent, max}                 each enemy hit takes an extra `percent`% of the average per OTHER enemy hit (up to `max`%)
--     splash = {radius, share}               the status also lands on the creatures near each enemy hit, with `share` of it
--     chain = {bounces, damage, range, delay}   every enemy hit throws a lightning to creatures that were not hit;  chainDot = status of those
--     push = {chance} (+ pushSlow = {percent, duration}, pushTwice = true, wallHit = {percent})   pushes every creature hit
--     siphon = {percent, targets} (+ siphonParty = {share, radius}, siphonHeal = {share})   mana back for each enemy hit
--     bullseye = {percent}                   the creature aimed at takes an extra hit
--     echo = {delay, share}                  the spell is cast again `delay` ms later with `share` of the damage
--     haste = {chance, duration}             chance (%) of getting haste on each cast;  hasted = {percent} +damage while you have haste
--   the ultimates (Rage of the Skies, Hells Core)
--     rain = {radius, drops, duration, flight, share, ...}   replaces the blast by a rain of bolts (Glyphs.rain); the per-hit fields above act
--                                            on every creature a bolt hits, scaled by `share`. zone also works here (the tile of each bolt)
--     summon = {duration, max, tiers, effect, boost}   one creature next to each enemy hit; boost = n uses the kind n tiers above
--     config.buff(cid, glyph.buff) is called after the blast when the glyph has `buff` (the spell script defines what it does)
AreaSpell = {}

local ALL_ELEMENTS = {COMBAT_PHYSICALDAMAGE, COMBAT_FIREDAMAGE, COMBAT_EARTHDAMAGE, COMBAT_ENERGYDAMAGE, COMBAT_ICEDAMAGE, COMBAT_DEATHDAMAGE, COMBAT_HOLYDAMAGE}

-- the 3-wide version of a straight and a diagonal beam of `length` sqm (the diagonal one has the caster in the last corner)
function AreaSpell.broadBeam(length)
	local straight = {}
	for i = 1, length do
		table.insert(straight, {1, 1, 1})
	end

	table.insert(straight, {0, 3, 0})

	local size, diagonal = length + 1, {}
	for r = 1, size do
		local row = {}
		for c = 1, size do
			row[c] = 0
		end

		if(r < size) then
			for c = math.max(1, r - 1), math.min(size - 1, r + 1) do
				row[c] = 1
			end
		else
			row[size] = 3
		end

		diagonal[r] = row
	end

	return straight, diagonal
end

local function alive(target)
	return target and target > 0 and isCreature(target) and getCreatureHealth(target) > 0
end

function AreaSpell.new(config)
	local KEY = config.key
	local engine = {}
	local combats = {}
	local hitsOfCast = {} -- caster -> {{id, pos}} filled by the target callback during doCombat
	local single = createCombatArea(AREA_BEAM1)
	local cross = createCombatArea(AREA_CROSS1X1)

	-- --- numbers -------------------------------------------------------------------------------------------------------

	-- min and max of the formula (positive), before SpellBalance
	local function valuesOf(level, magic)
		local f = config.formula
		return math.max(f.minc or 0, level / f.minl + magic * f.minm), math.max(f.maxc or 0, level / f.maxl + magic * f.maxm)
	end

	local function values(cid)
		return valuesOf(getPlayerLevel(cid), getPlayerMagLevel(cid))
	end

	local function average(cid)
		local min, max = values(cid)
		return (min + max) / 2
	end

	-- damage range of `share` of the spell, with SpellBalance (negative numbers: damage)
	local function damageRange(cid, share)
		local min, max = values(cid)
		return SpellBalance.scale(cid, KEY, -min * share), SpellBalance.scale(cid, KEY, -max * share)
	end

	-- the status of the spell on one creature: `share` of the average damage of the cast, with SpellBalance
	local function applyDot(cid, target, dot, share)
		if(not config.dotType or not alive(target) or not Glyphs.isEnemy(cid, target)) then
			return
		end

		local dealt = math.abs(SpellBalance.scale(cid, KEY, -average(cid) * share))
		Glyphs.dot(cid, target, config.dotType, math.max(1, math.floor(dealt * dot.percent / 100)), dot.ticks, dot.interval)
	end

	local function extraHit(cid, target, share)
		if(share > 0 and alive(target)) then
			local min, max = damageRange(cid, share)
			doTargetCombatHealth(cid, target, config.element, min, max, config.effect)
		end
	end

	if(SpellInfo and SpellInfo.register) then
		SpellInfo.register(KEY, config.element, values)
	end

	-- --- zone (tiles that keep zapping) ----------------------------------------------------------------------------------

	local function creatureAt(pos)
		local thing = getThingFromPos({x = pos.x, y = pos.y, z = pos.z, stackpos = STACKPOS_TOP_CREATURE})
		if(thing and thing.uid and thing.uid > 0 and isCreature(thing.uid)) then
			return thing.uid
		end

		return nil
	end

	local function zap(cid, pos, left, zone)
		if(left <= 0 or not isCreature(cid) or getCreatureHealth(cid) <= 0) then
			return
		end

		local info = getTileInfo(pos)
		if(type(info) == "table" and not info.protection) then
			local min, max = damageRange(cid, zone.percent / 100 / zone.ticks)
			doAreaCombatHealth(cid, config.element, pos, single, min, max, config.effect)
			if(zone.slow) then
				local creature = creatureAt(pos)
				if(creature and creature ~= cid and Glyphs.isEnemy(cid, creature)) then
					Glyphs.paralyze(cid, creature, zone.slow.percent, zone.slow.duration)
				end
			end
		end

		addEvent(zap, zone.interval, cid, pos, left - 1, zone)
	end

	local function onTile(cid, pos)
		local glyph = Glyphs.get(cid, KEY)
		if(glyph and glyph.zone and math.random(100) <= glyph.zone.chance) then
			addEvent(zap, glyph.zone.interval, cid, {x = pos.x, y = pos.y, z = pos.z}, glyph.zone.ticks, glyph.zone)
		end

		return true
	end

	-- --- every enemy the spell really hit (after the damage) ---------------------------------------------------------------

	-- `mult` (default 1) scales the damage-based effects: a bolt of a rain only deals a share of the spell
	local function onTarget(cid, target, mult)
		mult = mult or 1
		local glyph = Glyphs.get(cid, KEY)
		if(not glyph or not isCreature(target) or not Glyphs.isEnemy(cid, target)) then
			return true
		end

		local hits = hitsOfCast[cid]
		if(hits) then
			table.insert(hits, {id = target, pos = getCreaturePosition(target)})
		end

		if(getCreatureHealth(target) <= 0) then
			return true
		end

		-- extra hits first (a status this very cast must not count as "already afflicted")
		local extra = 0
		if(glyph.execute and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * glyph.execute.below) then
			extra = extra + (glyph.execute.damage - 1)
		end

		local bonus = (glyph.afflicted and glyph.afflicted.percent or 0) + (glyph.burnBonus and glyph.burnBonus.percent or 0)
		if(bonus > 0 and config.afflicted and getCreatureCondition(target, config.afflicted)) then
			extra = extra + bonus / 100
		end

		extraHit(cid, target, extra * mult)

		if(glyph.blast and getCreatureCondition(target, CONDITION_FIRE) and alive(target)) then
			local min, max = damageRange(cid, glyph.blast.share * mult)
			doAreaCombatHealth(cid, config.element, getCreaturePosition(target), cross, min, max, config.effect)
		end

		local dot = config.dotField and glyph[config.dotField]
		if(dot) then
			applyDot(cid, target, dot, mult)
		end

		if(glyph.resist) then
			Glyphs.reduceResistance(target, config.element, glyph.resist.percent, glyph.resist.duration)
		end

		if(glyph.resistAll) then
			for _, element in ipairs(ALL_ELEMENTS) do
				Glyphs.reduceResistance(target, element, glyph.resistAll.percent, glyph.resistAll.duration)
			end
		end

		if(glyph.chill) then
			Glyphs.paralyze(cid, target, glyph.chill.percent, glyph.chill.duration)
		end

		if(glyph.paralyze) then
			Glyphs.paralyze(cid, target, glyph.paralyze.percent, glyph.paralyze.duration)
		end

		if(glyph.stun and alive(target) and math.random(100) <= glyph.stun.chance) then
			Glyphs.paralyze(cid, target, 0.99, glyph.stun.ms)
		end

		return true
	end

	-- the creatures a chain bounces to catch the status too
	local function onChainTarget(cid, target)
		local glyph = Glyphs.get(cid, KEY)
		if(glyph and glyph.chainDot and alive(target)) then
			applyDot(cid, target, glyph.chainDot, glyph.chain and glyph.chain.damage or 1)
		end

		return true
	end

	-- --- combats -------------------------------------------------------------------------------------------------------

	-- variant = name in config.areas (nil: no area, a single target, for the chain). Built by the cast and never inside an addEvent:
	-- SpellBalance finds the spell by walking the stack up to the script
	local function build(variant, scale, hooks)
		local combat = createCombatObject()
		setCombatParam(combat, COMBAT_PARAM_TYPE, config.element)
		setCombatParam(combat, COMBAT_PARAM_EFFECT, config.effect)
		if(variant and config.animation) then
			setCombatParam(combat, COMBAT_PARAM_DISTANCEEFFECT, config.animation)
		end

		-- the level and magic level come from the server (not getPlayerLevel): the same script may also be cast by a creature that is not a player
		Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, function(cid, level, maglevel)
			local min, max = valuesOf(level, maglevel)
			return -min * scale, -max * scale
		end)

		if(variant) then
			local def = config.areas[variant]
			setCombatArea(combat, createCombatArea(def[1], def[2]))
			if(hooks) then
				Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETCREATURE, onTarget)
				Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETTILE, onTile)
			end
		else
			Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETCREATURE, onChainTarget)
		end

		return combat
	end

	local function getCombat(variant, scale, hooks)
		local name = tostring(variant) .. ":" .. string.format("%.4f", scale) .. (hooks and "h" or "")
		if(not combats[name]) then
			combats[name] = build(variant, scale, hooks)
		end

		return combats[name]
	end

	local function variantOf(glyph)
		local base = glyph.area or (glyph.long and "long") or (glyph.wide and "wide") or (glyph.small and "small") or "default"
		if(not config.areas[base]) then
			base = "default"
		end

		if(glyph.broad and config.areas[base .. "+broad"]) then
			return base .. "+broad"
		end

		return base
	end

	-- --- after the cast ----------------------------------------------------------------------------------------------------

	local function pushAll(cid, hits, glyph)
		-- the farthest first, so the ones behind get out of the way of the ones in front
		local from, entries = getCreaturePosition(cid), {}
		for _, entry in ipairs(hits) do
			if(alive(entry.id)) then
				table.insert(entries, {id = entry.id, distance = getDistanceBetween(from, getCreaturePosition(entry.id))})
			end
		end

		table.sort(entries, function(a, b) return a.distance > b.distance end)
		for _, entry in ipairs(entries) do
			if(isCreature(entry.id)) then
				local moved = Push.away(cid, entry.id, glyph.push.chance)
				if(not moved and glyph.wallHit and glyph.push.chance >= 100) then
					extraHit(cid, entry.id, glyph.wallHit.percent / 100)
				end
			end
		end

		if(glyph.pushTwice) then
			for _, entry in ipairs(entries) do
				if(isCreature(entry.id)) then
					Push.away(cid, entry.id, glyph.push.chance)
				end
			end
		end

		if(glyph.pushSlow) then
			for _, entry in ipairs(entries) do
				if(alive(entry.id)) then
					Glyphs.paralyze(cid, entry.id, glyph.pushSlow.percent, glyph.pushSlow.duration)
				end
			end
		end
	end

	local function siphonAll(cid, hits, glyph)
		local enemies = 0
		for _, entry in ipairs(hits) do
			if(enemies < glyph.siphon.targets) then
				enemies = enemies + 1
			end
		end

		if(enemies == 0) then
			return
		end

		local dealt = math.abs(SpellBalance.scale(cid, KEY, -average(cid)))
		local mana = math.floor(dealt * glyph.siphon.percent / 100 * enemies)
		doPlayerAddMana(cid, mana)
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)

		if(glyph.siphonParty) then
			for _, ally in ipairs(Glyphs.allies(cid, glyph.siphonParty.radius)) do
				if(ally ~= cid) then
					doPlayerAddMana(ally, math.floor(mana * glyph.siphonParty.share))
				end
			end
		end

		if(glyph.siphonHeal) then
			for _, ally in ipairs(Glyphs.allies(cid, glyph.siphonParty and glyph.siphonParty.radius or 3)) do
				doCreatureAddHealth(ally, math.max(1, math.floor(mana * glyph.siphonHeal.share)))
			end
		end
	end

	-- a bolt of the rain landed on `pos`: the creatures of its cross get the effects of the nodes, scaled by the share of the bolt
	local function rainLanded(cid, pos, share)
		local glyph = Glyphs.get(cid, KEY)
		if(not glyph) then
			return
		end

		for _, tid in ipairs(getSpectators(pos, 1, 1, false) or {}) do
			local at = getCreaturePosition(tid)
			if(math.abs(at.x - pos.x) + math.abs(at.y - pos.y) <= 1) then
				onTarget(cid, tid, share)
			end
		end

		if(glyph.zone and math.random(100) <= glyph.zone.chance) then
			addEvent(zap, glyph.zone.interval, cid, {x = pos.x, y = pos.y, z = pos.z}, glyph.zone.ticks, glyph.zone)
		end
	end

	local function castRain(cid, glyph)
		local rain = {}
		for field, value in pairs(glyph.rain) do
			rain[field] = value
		end

		rain.landed = function(id, pos)
			rainLanded(id, pos, rain.share)
		end

		Glyphs.rain(cid, KEY, values, rain, cross)
		if(glyph.haste and math.random(100) <= glyph.haste.chance) then
			Glyphs.haste(cid, glyph.haste.duration)
		end

		return true
	end

	-- the same summon with the kinds `boost` tiers up
	local function boosted(summon)
		if(not summon.boost or summon.boost <= 0) then
			return summon
		end

		local tiers = {}
		for i, tier in ipairs(summon.tiers) do
			tiers[i] = {tier[1], summon.tiers[math.min(#summon.tiers, i + summon.boost)][2]}
		end

		return {duration = summon.duration, max = summon.max, effect = summon.effect, tiers = tiers}
	end

	local function echoCast(cid, combat, var)
		if(isCreature(cid) and getCreatureHealth(cid) > 0) then
			doCombat(cid, combat, var)
		end
	end

	function engine.cast(cid, var)
		local glyph = Glyphs.get(cid, KEY)
		if(not glyph) then
			return doCombat(cid, getCombat("default", 1, false), var)
		end

		if(glyph.rain) then
			return castRain(cid, glyph)
		end

		local variant = variantOf(glyph)
		local scale = 1
		if(glyph.hasted and getCreatureCondition(cid, CONDITION_HASTE)) then
			scale = 1 + glyph.hasted.percent / 100
		end

		local aimed = glyph.bullseye and Glyphs.aimed(var) or 0
		local echo = glyph.echo and getCombat(variant, glyph.echo.share, true) or nil
		local chainCombat = (glyph.chain and glyph.chain.bounces > 0) and getCombat(nil, glyph.chain.damage or 1, false) or nil

		hitsOfCast[cid] = {}
		local ret = doCombat(cid, getCombat(variant, scale, true), var)
		local hits = hitsOfCast[cid]
		hitsOfCast[cid] = nil
		if(not ret) then
			return ret
		end

		if(glyph.buff and config.buff) then
			config.buff(cid, glyph.buff)
		end

		if(echo) then
			addEvent(echoCast, glyph.echo.delay, cid, echo, var)
		end

		if(glyph.haste and math.random(100) <= glyph.haste.chance) then
			Glyphs.haste(cid, glyph.haste.duration)
		end

		if(aimed > 0 and glyph.bullseye) then
			extraHit(cid, aimed, glyph.bullseye.percent / 100)
		end

		if(not hits or #hits == 0) then
			return ret
		end

		if(glyph.summon) then
			local positions = {}
			for _, entry in ipairs(hits) do
				table.insert(positions, entry.pos)
			end

			Glyphs.summonAt(cid, positions, boosted(glyph.summon))
		end

		if(glyph.crowdHaste and #hits >= glyph.crowdHaste.min) then
			Glyphs.haste(cid, glyph.crowdHaste.duration)
		end

		if(glyph.crowd and #hits > 1) then
			local share = math.min(glyph.crowd.max, glyph.crowd.percent * (#hits - 1)) / 100
			for _, entry in ipairs(hits) do
				extraHit(cid, entry.id, share)
			end
		end

		local dot = config.dotField and glyph[config.dotField]
		if(dot and glyph.splash) then
			local hit = {}
			for _, entry in ipairs(hits) do
				hit[entry.id] = true
			end

			local share = {percent = dot.percent * glyph.splash.share, ticks = dot.ticks, interval = dot.interval}
			local radius = glyph.splash.radius
			for _, entry in ipairs(hits) do
				for _, tid in ipairs(getSpectators(entry.pos, radius, radius, false) or {}) do
					if(not hit[tid]) then
						hit[tid] = true
						applyDot(cid, tid, share, 1)
					end
				end
			end
		end

		if(chainCombat) then
			-- the creatures that were already hit are not hit again by any of the chains
			local hit = {}
			for _, entry in ipairs(hits) do
				hit[entry.id] = true
			end

			for _, entry in ipairs(hits) do
				addEvent(Glyphs.ricochet, glyph.chain.delay or 150, cid, entry.pos, hit, glyph.chain.bounces, glyph.chain, chainCombat)
			end
		end

		if(glyph.siphon) then
			siphonAll(cid, hits, glyph)
		end

		if(glyph.push) then
			pushAll(cid, hits, glyph)
		end

		return ret
	end

	return engine
end
