-- Necromancer helpers shared by the Necromancer spells (data/spells/scripts/necromancer/*) and by the attacks of the summons
-- (data/spells/scripts/necromancer/summon/*).
--
-- Necro.power(cid)                    "necromancer power" P = level/5 + magic level*1.4; every damage is P * a factor
-- Necro.values(cid, fmin, fmax)       min and max damage = floor(P * factor)
-- Necro.formula(fmin, fmax)           the same as arguments for setAttackFormula(combat, COMBAT_FORMULA_LEVELMAGIC, Necro.formula(a, b))
-- Necro.summonCap(cid)                2 + 1 per 25 magic level (max 6)
-- Necro.summons(cid, noDragon, temporary)  list of summons of the player (the temporary ones of Army of the Dead only with `temporary`)
-- Necro.summon(cid, key)              summon spell: needs a corpse (3 SQM), 6 soul and a free slot
-- Necro.dragon(cid)                   Summon Dragon Skeleton: consumes every summon (4 or more)
-- Necro.army(cid)                     Army of the Dead (Lich): 3 temporary skeletons, 12 soul, no slot
-- Necro.addBuff(cid, key)             gives one of the Necromancer buffs (Necro.buffs)
-- Necro.sacrifice(cid)                consumes the weakest summon (Soul Sacrifice / Bone Shell)
-- Necro.harvest(cid, target)          passive Soul Harvest: chance of getting soul when a monster dies
-- Necro.summonValues(summon, fmin, fmax)  damage of an attack of a summon (uses the level/magic level of the owner, Unholy Frenzy)
-- Necro.hit(summon, target, type, fmin, fmax, effect, shoot)  damage of a summon in a single target
-- Glyphs (data/lib/403-glyphs.lua, doc/sistemas/42-glifos.md): Necro.glyph(cid, "name") is the active glyph of the spell "necromancer/<name>";
--   Necro.ownerGlyph(summon, "name") is the one of the owner of a summon (used by the attacks of the summons)

Necro = {}
Necro.casting = {} -- cid -> glyph (with the nodes of the tree) of the spell of the moment, set by Necro.cast

Necro.soulCost = 6
Necro.soulRefund = 3          -- soul given back by Soul Sacrifice and Bone Shell
Necro.maxSummons = 6
Necro.baseSummons = 2
Necro.summonsPerMagic = 25
Necro.corpseRadius = 3
Necro.dragonMinSummons = 4
Necro.dragonBonusPerExtra = 0.20   -- +20% health for each summon consumed beyond the minimum
Necro.dragonDrainPercent = 1.5     -- % of the max health lost per second (the Dragon Skeleton does not heal)
Necro.frenzyMultiplier = 1.2
Necro.armySoul = 12                -- Army of the Dead (Lich)
Necro.armyCount = 3
Necro.armyDuration = 20000         -- ms the temporary skeletons last

-- monster = monster file; hp / speed = {base, per level (hp) or per magic level (speed), limit}  (hp = base + level*a + magic*b)
Necro.defs = {
	skeleton = {monster = "Necro Skeleton", hp = {300, 4, 10}, speed = {180, 1, 300}},
	ghoul = {monster = "Necro Ghoul", hp = {500, 6, 15}, speed = {160, 0.7, 300}},
	banshee = {monster = "Necro Banshee", hp = {200, 2, 5}, speed = {200, 1, 300}},
	phantasm = {monster = "Necro Phantasm", hp = {250, 3, 6}, speed = {220, 1, 300}},
	dragon = {monster = "Necro Dragon Skeleton", hp = {2500, 25, 30}, speed = {200, 0, 200}},
	-- Lich
	abomination = {monster = "Necro Bone Abomination", hp = {1000, 12, 30}, speed = {130, 0.5, 220}},
	-- temporary skeletons of Army of the Dead: they do not use a summon slot
	soldier = {monster = "Necro Bone Soldier", hp = {150, 2, 5}, speed = {200, 1, 300}, temporary = true}
}

-- Glyph helpers -------------------------------------------------------------------------------------------------------------
-- glyph of the spell "necromancer/<name>" of a player (nil without glyph)
function Necro.glyph(cid, name)
	return Glyphs.get(cid, "necromancer/" .. name)
end

-- summon monster name -> spell that raised it (the glyphs of that spell change the summon)
Necro.summonSpells = {
	["Necro Skeleton"] = "summon skeleton", ["Necro Ghoul"] = "summon ghoul", ["Necro Banshee"] = "summon banshee",
	["Necro Phantasm"] = "summon phantasm", ["Necro Dragon Skeleton"] = "summon dragon skeleton",
	["Necro Bone Abomination"] = "summon bone abomination", ["Necro Bone Soldier"] = "army of the dead"
}

-- the glyph that the owner of `summon` carved on the spell that raised it (nil when it is not a summon of a player)
function Necro.ownerGlyph(summon, name)
	local master = getCreatureMaster(summon)
	if(not master or master == summon or not isPlayer(master)) then
		return nil, nil
	end

	return Necro.glyph(master, name or Necro.summonSpells[getCreatureName(summon)] or ""), master
end

-- same damage type list for effects that touch every element
Necro.allTypes = {COMBAT_PHYSICALDAMAGE, COMBAT_ENERGYDAMAGE, COMBAT_EARTHDAMAGE, COMBAT_FIREDAMAGE, COMBAT_ICEDAMAGE, COMBAT_HOLYDAMAGE, COMBAT_DEATHDAMAGE, COMBAT_DROWNDAMAGE}

-- `percent`% less damage of every element on a summon for `ms` (CONDITION_ATTRIBUTES with positive CONDITION_PARAM_ABSORB_*, which
-- Monster::blockHit reads like the resistance of the xml)
function Necro.guard(summon, percent, ms, subId)
	if(not isCreature(summon)) then
		return false
	end

	local condition = createConditionObject(CONDITION_ATTRIBUTES, ms, true, subId or 8335)
	for param, value in pairs(Glyphs.absorbAll(percent)) do
		setConditionParam(condition, param, value)
	end

	return doAddCondition(summon, condition)
end

-- the enemies (monsters that are not summons) around a position
function Necro.enemiesAround(pos, radius)
	local list = {}
	for _, tid in ipairs(getSpectators(pos, radius, radius, false) or {}) do
		if(isCreature(tid) and isMonster(tid) and not getCreatureMaster(tid) and getCreatureHealth(tid) > 0
			and getDistanceBetween(pos, getCreaturePosition(tid)) <= radius) then
			table.insert(list, tid)
		end
	end

	return list
end

-- poison of the spells of the Necromancer (Venom Touch/Orb/Wave, fmin/fmax = factors of the hit that poisons) with the glyph: glyph.poison = {ticks, mult} (longer / stronger
-- poison) and glyph.slow = {percent, duration} (the poisoned creature is slowed)
Necro.poisonTicks = 4 -- default duration of the poison in ticks of 1s (was 10)

function Necro.poisonTarget(cid, target, glyph, fmin, fmax)
	local ticks, mult = Necro.poisonTicks, 1
	if(glyph and glyph.poison) then
		ticks, mult = glyph.poison.ticks or Necro.poisonTicks, glyph.poison.mult or 1
	end

	local condition = createConditionObject(CONDITION_POISON)
	setConditionParam(condition, CONDITION_PARAM_DELAYED, 1)
	addDamageCondition(condition, ticks, 1000, -math.max(1, math.floor(Necro.poisonTick(cid, fmin, fmax) * mult)))
	doTargetCombatCondition(cid, target, condition, CONST_ME_NONE)

	if(glyph and glyph.slow) then
		Glyphs.paralyze(cid, target, glyph.slow.percent, glyph.slow.duration)
	end
end

local DIRECTION_OFFSET = {[0] = {0, -1}, [1] = {1, 0}, [2] = {0, 1}, [3] = {-1, 0}}

function Necro.positionInFront(cid, steps)
	local pos = getCreaturePosition(cid)
	local offset = DIRECTION_OFFSET[getCreatureLookDirection(cid)] or {0, 1}
	return {x = pos.x + offset[1] * (steps or 1), y = pos.y + offset[2] * (steps or 1), z = pos.z}
end

local function cancel(cid, text)
	doPlayerSendCancel(cid, text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return false
end

-- Damage ---------------------------------------------------------------------------------------------------------------------

function Necro.power(cid)
	return getPlayerLevel(cid) / 5 + getPlayerMagLevel(cid) * 1.4
end

function Necro.values(cid, fmin, fmax)
	local power = Necro.power(cid)
	return math.floor(power * fmin), math.floor(power * fmax)
end

-- damage of the spells that read their own values (Corpse Explosion, Death Tornado, Rain of Poison, Soul Siphon): Necro.values with the balance
-- multiplier of the spell (data/lib/402-spell-balance.lua). The formula spells already go through the SpellBalance by themselves.
function Necro.damageValues(cid, key, fmin, fmax)
	local min, max = Necro.values(cid, fmin, fmax)
	local mult = SpellBalance and SpellBalance.multiplier(cid, key, "damage") or 1
	return math.floor(min * mult), math.floor(max * mult)
end

function Necro.formula(fmin, fmax)
	return 5 / fmin, 5 / fmax, 1.4 * fmin, 1.4 * fmax
end

-- Standard poison: every tick deals Necro.poisonPercent % of the damage of the spell that poisoned (average of P x fmin to fmax), at least 1.
-- Without fmin/fmax (poison that does not come from a spell hit) it is level/15 + magic level/3.
Necro.poisonPercent = 30

function Necro.poisonTick(cid, fmin, fmax)
	if(fmin and fmax) then
		local min, max = Necro.values(cid, fmin, fmax)
		local mult = SpellBalance and SpellBalance.classDamage(cid) or 1 -- the poison follows the balance of the damage
		return math.max(1, math.floor((min + max) / 2 * Necro.poisonPercent / 100 * mult))
	end

	return math.max(1, math.floor(getPlayerLevel(cid) / 15 + getPlayerMagLevel(cid) / 3))
end

function Necro.poisonCondition(cid, ticks, fmin, fmax)
	local condition = createConditionObject(CONDITION_POISON)
	setConditionParam(condition, CONDITION_PARAM_DELAYED, 1)
	addDamageCondition(condition, ticks or Necro.poisonTicks, 1000, -Necro.poisonTick(cid, fmin, fmax))
	return condition
end

-- Summons --------------------------------------------------------------------------------------------------------------------

function Necro.summonCap(cid)
	return math.min(Necro.maxSummons, Necro.baseSummons + math.floor(getPlayerMagLevel(cid) / Necro.summonsPerMagic))
end

function Necro.isDragon(cid)
	return getCreatureName(cid) == Necro.defs.dragon.monster
end

function Necro.isTemporary(cid)
	return getCreatureName(cid) == Necro.defs.soldier.monster
end

function Necro.summons(cid, noDragon, temporary)
	local list = {}
	local summons = getCreatureSummons(cid)
	if(type(summons) == 'table') then
		for _, sid in ipairs(summons) do
			if(isCreature(sid) and getCreatureHealth(sid) > 0 and not (noDragon and Necro.isDragon(sid))
				and (temporary or not Necro.isTemporary(sid))) then
				table.insert(list, sid)
			end
		end
	end

	return list
end

function Necro.hasDragon(cid)
	for _, sid in ipairs(Necro.summons(cid)) do
		if(Necro.isDragon(sid)) then
			return true
		end
	end

	return false
end

-- Closest corpse (an item the engine sees as a corpse) at most `radius` tiles from the player, in line of sight.
-- With `near` (a position) it picks the corpse closest to that position instead.
function Necro.findCorpse(cid, radius, near)
	radius = radius or Necro.corpseRadius
	local from = getCreaturePosition(cid)
	local bestPos, bestUid, bestDistance

	for dx = -radius, radius do
		for dy = -radius, radius do
			local pos = {x = from.x + dx, y = from.y + dy, z = from.z}
			-- quiet ground probe first: getTileInfo logs "Tile not found" for void tiles (map edges, holes)
			pos.stackpos = 0
			local ground = getThingFromPos(pos, false)
			pos.stackpos = nil
			local info = (type(ground) == 'table' and ground.uid > 0) and getTileInfo(pos) or false
			if(type(info) == 'table' and info.items > 0 and not info.protection and isSightClear(from, pos, false)) then
				for stackpos = 1, info.things do
					pos.stackpos = stackpos
					local thing = getThingFromPos(pos)
					if(thing.uid > 0 and not isCreature(thing.uid) and isCorpse(thing.uid) and isMoveable(thing.uid)) then
						local distance = near and math.max(math.abs(pos.x - near.x), math.abs(pos.y - near.y)) or math.max(math.abs(dx), math.abs(dy))
						if(not bestDistance or distance < bestDistance) then
							bestDistance, bestUid = distance, thing.uid
							bestPos = {x = pos.x, y = pos.y, z = pos.z}
						end
						break
					end
				end
			end
		end
	end

	return bestPos, bestUid
end

-- Health and speed of a summon grow with the level and the magic level of the owner.
function Necro.scale(cid, summon, key)
	local def = Necro.defs[key]
	local level, magic = getPlayerLevel(cid), getPlayerMagLevel(cid)

	local hp = math.floor(def.hp[1] + def.hp[2] * level + def.hp[3] * magic)
	if(key == "dragon") then
		hp = math.floor(hp * (1 + Necro.dragonBonusPerExtra * math.max(0, (def.consumed or Necro.dragonMinSummons) - Necro.dragonMinSummons)))
	end

	setCreatureMaxHealth(summon, hp)
	doCreatureAddHealth(summon, hp)

	local speed = math.min(def.speed[3], math.floor(def.speed[1] + def.speed[2] * magic))
	local delta = speed - getCreatureSpeed(summon)
	if(delta ~= 0) then
		doChangeSpeed(summon, delta)
	end

	Necro.applyGlyph(cid, summon, key)
end

-- the spell that raises each kind of summon (Necro.defs key -> spell name)
local KEY_SPELL = {skeleton = "summon skeleton", ghoul = "summon ghoul", banshee = "summon banshee", phantasm = "summon phantasm",
	dragon = "summon dragon skeleton", abomination = "summon bone abomination", soldier = "army of the dead"}
Necro.keySpell = KEY_SPELL

-- glyph.vitality = x         the summon has x times the health   (Skeleton A, Ghoul A)
-- glyph.regen = n            the summon recovers n% of its health per second (Ghoul A)
-- Bone Armor glyphs: glyph.later = true gives the armor to the summons raised while the buff lasts, glyph.spikes = percent sets the
-- thorns (event NecroSpikes) on them
function Necro.applyGlyph(cid, summon, key)
	local glyph = Necro.glyph(cid, KEY_SPELL[key] or "")
	if(glyph) then
		if(glyph.vitality) then
			local hp = math.floor(getCreatureMaxHealth(summon) * glyph.vitality)
			setCreatureMaxHealth(summon, hp)
			doCreatureAddHealth(summon, hp)
		end

		if(glyph.regen) then
			Glyphs.regen(summon, glyph.regen, 3600, 1000)
		end

		-- tree: summonArmor = % of physical resistance, bornGuard = % less damage from every element, bornHaste = true (haste)
		if(glyph.summonArmor) then
			doMonsterSetElementMod(summon, COMBAT_PHYSICALDAMAGE, glyph.summonArmor)
		end

		if(glyph.bornGuard) then
			Necro.guard(summon, glyph.bornGuard, 3600000, 8341)
		end

		if(glyph.bornHaste) then
			Glyphs.haste(summon, 3600000)
		end
	end

	if(key ~= "dragon" and hasCreatureBuff(cid, "Bone Armor")) then
		local armor = Necro.glyph(cid, "bone armor")
		if(armor and armor.later) then
			doMonsterSetElementMod(summon, COMBAT_PHYSICALDAMAGE, Necro.armorPercent(cid))
		end

		if(armor and armor.spikes) then
			registerCreatureEvent(summon, "NecroSpikes")
		end
	end
end

-- % of physical resistance given by Bone Armor (25, or the glyph)
function Necro.armorPercent(cid)
	local armor = Necro.glyph(cid, "bone armor")
	return armor and armor.armor or 25
end

function Necro.summon(cid, key)
	local def = Necro.defs[key]
	if(Necro.hasDragon(cid)) then
		return cancel(cid, "No other summon can be raised while the Dragon Skeleton is active.")
	end

	if(#Necro.summons(cid) >= Necro.summonCap(cid)) then
		return cancel(cid, "You cannot control more summons (limit: " .. Necro.summonCap(cid) .. ").")
	end

	if(getPlayerSoul(cid) < Necro.soulCost) then
		return cancel(cid, "You need " .. Necro.soulCost .. " soul.")
	end

	local pos, corpse = Necro.findCorpse(cid)
	if(not pos) then
		return cancel(cid, "You need a corpse near you.")
	end

	local summon = doCreateMonster(def.monster, pos, true, true)
	if(not summon) then
		return cancel(cid, "There is no room for the summon.")
	end

	local glyph = Necro.glyph(cid, Necro.keySpell[key] or "")
	-- tree: glyph.corpseSave = n: n% chance of the corpse staying where it is
	if(not (glyph and glyph.corpseSave and math.random(100) <= math.min(100, glyph.corpseSave))) then
		doRemoveItem(corpse)
	end

	doConvinceCreature(cid, summon)

	-- glyph.soulSave = n: n% chance of not spending the soul (Summon Skeleton B)
	if(glyph and glyph.soulSave and math.random(100) <= math.min(100, glyph.soulSave)) then
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "The soul was not spent.")
	else
		doPlayerAddSoul(cid, -Necro.soulCost)
	end

	Necro.scale(cid, summon, key)
	Necro.cast(cid, "necromancer/" .. (Necro.keySpell[key] or ""))

	doSendMagicEffect(pos, CONST_ME_MORTAREA)
	doSendMagicEffect(getCreaturePosition(summon), CONST_ME_SMALLCLOUDS)
	return true
end

-- The Dragon Skeleton never heals and loses part of its max health every second until it dies.
function Necro.drain(id, percent)
	if(not isCreature(id) or getCreatureHealth(id) <= 0) then
		return
	end

	percent = percent or Necro.dragonDrainPercent
	local loss = math.max(1, math.floor(getCreatureMaxHealth(id) * percent / 100))
	doSendMagicEffect(getCreaturePosition(id), CONST_ME_MORTAREA)
	doCreatureAddHealth(id, -math.min(loss, getCreatureHealth(id)))
	addEvent(Necro.drain, 1000, id, percent)
end

-- Grave Burst of the Dragon Skeleton (ring of death around it). glyph.burst = {damage, every} of Summon Dragon Skeleton B: more damage
-- and an extra burst between the normal ones (the normal one is an attack of the monster file, every 10s)
function Necro.graveBurst(summon)
	if(not isCreature(summon) or getCreatureHealth(summon) <= 0) then
		return
	end

	local glyph = Necro.ownerGlyph(summon, "summon dragon skeleton")
	local min, max = Necro.summonValues(summon, 1.0, 1.8)
	if(glyph and glyph.burst) then
		min, max = math.floor(min * glyph.burst.damage), math.floor(max * glyph.burst.damage)
	end

	RingAttack.execute(summon, {
		holeRadius = 1, ringThickness = 2, sweepDuration = 1000,
		elements = {{combatType = COMBAT_DEATHDAMAGE, effect = CONST_ME_MORTAREA}},
		damageMin = min, damageMax = max
	})
end

function Necro.extraBurst(id, every)
	if(not isCreature(id) or getCreatureHealth(id) <= 0) then
		return
	end

	Necro.graveBurst(id)
	addEvent(Necro.extraBurst, every, id, every)
end

function Necro.dragon(cid)
	if(Necro.hasDragon(cid)) then
		return cancel(cid, "You already have a Dragon Skeleton.")
	end

	local list = Necro.summons(cid, true)
	if(#list < Necro.dragonMinSummons) then
		return cancel(cid, "You need at least " .. Necro.dragonMinSummons .. " summons.")
	end

	local dragon = doCreateMonster(Necro.defs.dragon.monster, Necro.positionInFront(cid, 1), true, true)
	if(not dragon) then
		return cancel(cid, "There is no room for the Dragon Skeleton.")
	end

	for _, sid in ipairs(list) do
		doSendMagicEffect(getCreaturePosition(sid), CONST_ME_MORTAREA)
		doRemoveCreature(sid)
	end

	doConvinceCreature(cid, dragon)
	Necro.defs.dragon.consumed = #list
	Necro.scale(cid, dragon, "dragon")
	doSendMagicEffect(getCreaturePosition(dragon), CONST_ME_MORTAREA)

	local glyph = Necro.glyph(cid, "summon dragon skeleton")
	Necro.cast(cid, "necromancer/summon dragon skeleton")
	addEvent(Necro.drain, 1000, dragon, glyph and glyph.drain or Necro.dragonDrainPercent)
	if(glyph and glyph.burst) then
		addEvent(Necro.extraBurst, glyph.burst.every, dragon, glyph.burst.every * 2) -- between the normal bursts: one every `every` ms
	end

	return true
end

-- the soldiers of Army of the Dead B keep challenging the monsters around them
function Necro.soldierTaunt(id, taunt)
	if(not isCreature(id) or getCreatureHealth(id) <= 0) then
		return
	end

	for _, tid in ipairs(Necro.enemiesAround(getCreaturePosition(id), taunt.radius)) do
		doChallengeCreature(id, tid)
	end

	addEvent(Necro.soldierTaunt, taunt.every, id, taunt)
end

function Necro.expire(id)
	if(isCreature(id) and getCreatureHealth(id) > 0) then
		doSendMagicEffect(getCreaturePosition(id), CONST_ME_POFF)
		doRemoveCreature(id)
	end
end

-- Army of the Dead (Lich): raises Necro.armyCount temporary skeletons from a corpse for Necro.armyDuration ms. They use no summon
-- slot (and are not consumed by the Dragon Skeleton, Soul Sacrifice and Bone Shell). Costs Necro.armySoul soul.
function Necro.army(cid)
	if(Necro.hasDragon(cid)) then
		return cancel(cid, "No other summon can be raised while the Dragon Skeleton is active.")
	end

	if(getPlayerSoul(cid) < Necro.armySoul) then
		return cancel(cid, "You need " .. Necro.armySoul .. " soul.")
	end

	local pos, corpse = Necro.findCorpse(cid)
	if(not pos) then
		return cancel(cid, "You need a corpse near you.")
	end

	-- glyph = {count, duration, taunt = {radius, every}} (Army of the Dead A and B)
	local glyph = Necro.glyph(cid, "army of the dead")
	local count = glyph and glyph.count or Necro.armyCount
	local duration = glyph and glyph.duration or Necro.armyDuration

	local raised = {}
	for i = 1, count do
		local summon = doCreateMonster(Necro.defs.soldier.monster, pos, true, true)
		if(summon) then
			table.insert(raised, summon)
		end
	end

	if(#raised == 0) then
		return cancel(cid, "There is no room for the summons.")
	end

	doRemoveItem(corpse)
	doPlayerAddSoul(cid, -Necro.armySoul)
	for _, summon in ipairs(raised) do
		doConvinceCreature(cid, summon)
		Necro.scale(cid, summon, "soldier")
		doSendMagicEffect(getCreaturePosition(summon), CONST_ME_MORTAREA)
		addEvent(Necro.expire, duration, summon)
		if(glyph and glyph.taunt) then
			Necro.soldierTaunt(summon, glyph.taunt)
		end
	end

	Necro.cast(cid, "necromancer/army of the dead")
	doSendMagicEffect(pos, CONST_ME_MORTAREA)
	return true
end

-- Consumes the summon with the least health (never the Dragon Skeleton). Returns false when there is none.
function Necro.sacrifice(cid, refund)
	local weakest, weakestHealth
	for _, sid in ipairs(Necro.summons(cid, true)) do
		local health = getCreatureHealth(sid)
		if(not weakestHealth or health < weakestHealth) then
			weakest, weakestHealth = sid, health
		end
	end

	if(not weakest) then
		return cancel(cid, "You have no summon to sacrifice.")
	end

	doSendMagicEffect(getCreaturePosition(weakest), CONST_ME_MORTAREA)
	doRemoveCreature(weakest)
	doPlayerAddSoul(cid, refund or Necro.soulRefund)
	return true
end

-- Heals the summons of the player (not the Dragon Skeleton) around the player.
function Necro.mend(cid, fmin, fmax, radius)
	local min, max = Necro.values(cid, fmin, fmax)
	local from = getCreaturePosition(cid)
	local healed = 0
	for _, sid in ipairs(Necro.summons(cid, true)) do
		if(getDistanceBetween(getCreaturePosition(sid), from) <= radius) then
			doCreatureAddHealth(sid, math.random(min, max))
			doSendMagicEffect(getCreaturePosition(sid), CONST_ME_MAGIC_GREEN)
			healed = healed + 1
		end
	end

	return healed
end

-- Buffs ----------------------------------------------------------------------------------------------------------------------
-- Same format as Cleric.buffs (data/lib/372-cleric.lua). Bone Armor and Unholy Frenzy have no condition: Bone Armor gives
-- physical resistance to the summons (doMonsterSetElementMod) and the attacks of the summons look for Unholy Frenzy.
Necro.buffs = {
	bone_armor = {
		name = "Bone Armor", duration = 20000, description = "+25% physical resistance on the summons.",
		onStart = function(cid)
			local armor = Necro.glyph(cid, "bone armor")
			for _, sid in ipairs(Necro.summons(cid, false, true)) do
				doMonsterSetElementMod(sid, COMBAT_PHYSICALDAMAGE, Necro.armorPercent(cid))
				if(armor and armor.spikes) then
					registerCreatureEvent(sid, "NecroSpikes") -- Spiked Bones: attackers take part of the damage back
				end

				doSendMagicEffect(getCreaturePosition(sid), CONST_ME_MAGIC_BLUE)
			end
		end,
		onEnd = function(cid)
			for _, sid in ipairs(Necro.summons(cid, false, true)) do
				doMonsterSetElementMod(sid, COMBAT_PHYSICALDAMAGE, 0)
			end
		end
	},
	unholy_frenzy = {
		name = "Unholy Frenzy", duration = 10000, description = "+20% damage and +50% speed on the summons.",
		onStart = function(cid)
			for _, sid in ipairs(Necro.summons(cid, false, true)) do
				doSendMagicEffect(getCreaturePosition(sid), CONST_ME_MAGIC_RED)
				-- strong haste (+50%) on the summons while the frenzy lasts
				local condition = createConditionObject(CONDITION_HASTE)
				setConditionParam(condition, CONDITION_PARAM_TICKS, 10000)
				setConditionFormula(condition, 0.5, -24, 0.5, -24)
				doAddCondition(sid, condition)
			end
		end
	},
	-- versions of the buffs given by the glyphs (the same category, so they replace the normal one)
	unholy_frenzy_dire = {
		name = "Unholy Frenzy", duration = 12000, description = "+45% damage on the summons (Dire Frenzy).",
		onStart = function(cid)
			for _, sid in ipairs(Necro.summons(cid, false, true)) do
				doSendMagicEffect(getCreaturePosition(sid), CONST_ME_MAGIC_RED)
			end
		end
	},
	soul_sacrifice_pact = {
		name = "Soul Sacrifice", subId = 8332, duration = 15000, description = "+60% death and poison damage (Dark Pact).",
		params = {[CONDITION_PARAM_ELEMENTAL_AMP_DEATH] = 60, [CONDITION_PARAM_ELEMENTAL_AMP_EARTH] = 60}
	},
	bone_shell_reinforced = {
		name = "Bone Shell", subId = 8333, duration = 15000, description = "+24 armor and +18 defense (Reinforced Shell).",
		params = {[CONDITION_PARAM_ARMOR] = 24, [CONDITION_PARAM_DEFENSE] = 18}
	},
	-- Shell Burst: when the shell ends it explodes in death (radius 2, P x 1.5 to 2.5)
	bone_shell_burst = {
		name = "Bone Shell", subId = 8333, duration = 15000, description = "+14 armor and +10 defense; explodes in death when it ends (Shell Burst).",
		params = {[CONDITION_PARAM_ARMOR] = 14, [CONDITION_PARAM_DEFENSE] = 10},
		onEnd = function(cid)
			if(not isPlayer(cid) or getCreatureHealth(cid) <= 0) then
				return
			end

			local pos = getCreaturePosition(cid)
			local min, max = Necro.values(cid, 1.5, 2.5)
			local shell = Necro.glyph(cid, "bone shell")
			local burst = shell and shell.burstDamage or 1 -- tree
			doAreaCombatHealth(cid, COMBAT_DEATHDAMAGE, pos, Necro.shellArea, -math.floor(min * burst), -math.floor(max * burst), CONST_ME_MORTAREA)
			VFX.Explosion(pos, CONST_ANI_DEATH, {radius = 2, points = 12, rings = 2, ringInterval = 120, skipVoid = true})
		end
	},
	venom_corrosion_strong = {
		name = "Venom Corrosion", subId = 8334, duration = 20000, description = "+40% poison penetration (Corrosive Rain).",
		params = {[CONDITION_PARAM_PENETRATION_EARTH] = 40}
	},
	soul_sacrifice = {
		name = "Soul Sacrifice", subId = 8332, duration = 15000, description = "+40% death and poison damage.",
		params = {[CONDITION_PARAM_ELEMENTAL_AMP_DEATH] = 40, [CONDITION_PARAM_ELEMENTAL_AMP_EARTH] = 40}
	},
	bone_shell = {
		name = "Bone Shell", subId = 8333, duration = 15000, description = "+14 armor and +10 defense.",
		params = {[CONDITION_PARAM_ARMOR] = 14, [CONDITION_PARAM_DEFENSE] = 10}
	},
	venom_corrosion = {
		name = "Venom Corrosion", subId = 8334, duration = 10000, description = "+25% poison penetration (ignores part of the poison resistance).",
		params = {[CONDITION_PARAM_PENETRATION_EARTH] = 25}
	}
}

Necro.shellArea = createCombatArea(AREA_CIRCLE2X2)

function Necro.addBuff(cid, key)
	local def = Necro.buffs[key]
	if(not def or not isPlayer(cid)) then
		return false
	end

	-- tree: lengthen (x) of the spell that is being cast (Necro.cast stores its glyph)
	local casting = Necro.casting[cid]
	local duration = math.floor(def.duration * ((casting and casting.lengthen) or 1))
	return addCreatureBuff(cid, {
		name = def.name, category = def.name, duration = duration, description = def.description,
		onActivate = function(id)
			if(def.params) then
				local condition = createConditionObject(CONDITION_ATTRIBUTES, duration, true, def.subId)
				for param, value in pairs(def.params) do
					setConditionParam(condition, param, value)
				end

				doAddCondition(id, condition)
			end

			if(def.onStart) then
				def.onStart(id)
			end

			doSendMagicEffect(getCreaturePosition(id), CONST_ME_MAGIC_RED)
			doPlayerSendTextMessage(id, MESSAGE_STATUS_CONSOLE_BLUE, def.name .. " activated for " .. Buffs.formatTime(duration / 1000) .. ".")
		end,
		onRemove = function(id)
			if(not isCreature(id)) then
				return
			end

			if(def.params) then
				doRemoveCondition(id, CONDITION_ATTRIBUTES, def.subId)
			end

			if(def.onEnd) then
				def.onEnd(id)
			end
		end
	})
end

-- Soul Harvest (passive) -----------------------------------------------------------------------------------------------------
Necro.harvestBase = 25      -- % chance
Necro.harvestPerMagic = 0.25 -- % chance per magic level
Necro.harvestMax = 50
Necro.harvestAmount = 2     -- soul given by each successful harvest
Necro.harvestBigAmount = 4  -- soul given by monsters with harvestBigExperience or more
Necro.harvestBigExperience = 1000   -- monsters with this much experience (or more) give harvestBigAmount soul

function Necro.harvest(cid, target)
	if(not isPlayer(cid) or not isMonster(target) or getCreatureMaster(target)) then
		return false -- not a player, or the target is not a monster / is a summon (getCreatureMaster is nil without an owner)
	end

	local info = getTileInfo(getCreaturePosition(cid))
	if(type(info) == 'table' and info.protection) then
		return false
	end

	local chance = math.min(Necro.harvestMax, Necro.harvestBase + getPlayerMagLevel(cid) * Necro.harvestPerMagic)
	if(math.random(1, 10000) > chance * 100) then
		return false
	end

	local monster = getMonsterInfo(getCreatureName(target))
	local amount = (type(monster) == 'table' and monster.experience and monster.experience >= Necro.harvestBigExperience) and Necro.harvestBigAmount or Necro.harvestAmount

	doPlayerAddSoul(cid, amount)
	doSendMagicEffect(getCreaturePosition(target), CONST_ME_SMALLCLOUDS)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MORTAREA)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "You absorbed " .. amount .. " soul.")
	return true
end

-- Tree: generic fields -------------------------------------------------------------------------------------------------------------
-- The nodes of the skill trees (data/lib/403-trees-necromancer.lua) write these fields into the glyph. Most Necromancer scripts read their glyph with
-- Glyphs.get(cid, KEY) by themselves, so the fields are there. The damage of the spells is the `damage` field (SpellBalance), with the dynamic
-- nodes legion / soulful / lone (403-trees-necromancer.lua); the summons read the fields of the spell that raised them.
--   on cast  (Necro.cast):   thrift (% of the mana back), mend (% of your health), soulCast = {chance, amount}, summonMend (% of the health of every
--                            summon), summonGuard = {percent, duration} (less damage on every summon), summonHaste (ms), lengthen (x the buffs)
--   on hit   (Necro.strike): shred = {percent, duration} (death, earth and physical resistance of the monsters), slowAll, stunAll = {chance, ms},
--                            poisonOn = {ticks, mult}, manaHit / sede = {percent, targets}, feedAll = {percent, targets} (heals the summons),
--                            soulHit = {chance, amount, targets}, slain = {soul, mana, heal}
--   summons: vitality, regen, summonDamage, soulSave (existing), corpseSave (% the corpse stays), summonArmor (% physical resistance),
--            bornGuard (% less damage on every summon raised), bornHaste = true, pack = {percent, max} (damage per other summon),
--            summonSlow = {percent, duration}, summonPoison = {ticks, mult}, summonLeech (% of the damage back), summonShred = {percent, duration}
Necro.costs = {
	["necromancer/summon skeleton"] = 60, ["necromancer/summon ghoul"] = 100, ["necromancer/summon banshee"] = 160, ["necromancer/summon phantasm"] = 250,
	["necromancer/summon dragon skeleton"] = 600, ["necromancer/death touch"] = 15, ["necromancer/venom touch"] = 25, ["necromancer/dark orb"] = 90,
	["necromancer/venom orb"] = 90, ["necromancer/death wave"] = 110, ["necromancer/venom wave"] = 110, ["necromancer/rain of poison"] = 250,
	["necromancer/death tornado"] = 400, ["necromancer/bone armor"] = 60, ["necromancer/unholy frenzy"] = 80, ["necromancer/soul sacrifice"] = 60,
	["necromancer/bone shell"] = 60, ["necromancer/bone mend"] = 60, ["necromancer/recall"] = 40, ["necromancer/soul siphon"] = 220,
	["necromancer/summon bone abomination"] = 400, ["necromancer/corpse explosion"] = 350, ["necromancer/army of the dead"] = 600
}

-- mana and health the tree gives back come a moment later (the cost of the spell is taken after the script)
local function giveBack(cid, mana, heal)
	addEvent(function()
		if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
			return
		end

		if(mana > 0) then
			doPlayerAddMana(cid, mana)
			doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
		end

		if(heal > 0) then
			doCreatureAddHealth(cid, heal)
			doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
		end
	end, 300)
end

local function giveSoul(cid, amount)
	doPlayerAddSoul(cid, amount)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MORTAREA)
	doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, "You absorbed " .. amount .. " soul.")
end

-- Once per cast (call it in the script of every spell with a tree): effects on you and on the summons. Also stores the glyph for Necro.addBuff.
function Necro.cast(cid, key)
	local glyph = Glyphs.get(cid, key)
	Necro.casting[cid] = glyph
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local mana = glyph.thrift and math.floor((Necro.costs[key] or 0) * math.min(100, glyph.thrift) / 100) or 0
	local heal = glyph.mend and math.floor(getCreatureMaxHealth(cid) * glyph.mend / 100) or 0
	if(mana > 0 or heal > 0) then
		giveBack(cid, mana, heal)
	end

	if(glyph.soulCast and math.random(100) <= glyph.soulCast.chance) then
		giveSoul(cid, glyph.soulCast.amount)
	end

	if(glyph.summonMend or glyph.summonHaste or (glyph.summonGuard and glyph.summonGuard.duration)) then
		for _, sid in ipairs(Necro.summons(cid, true, true)) do
			if(glyph.summonMend) then
				doCreatureAddHealth(sid, math.max(1, math.floor(getCreatureMaxHealth(sid) * glyph.summonMend / 100)))
				doSendMagicEffect(getCreaturePosition(sid), CONST_ME_MAGIC_GREEN)
			end

			if(glyph.summonGuard and glyph.summonGuard.duration) then
				Necro.guard(sid, glyph.summonGuard.percent, glyph.summonGuard.duration, 8342)
			end

			if(glyph.summonHaste) then
				Glyphs.haste(sid, glyph.summonHaste)
			end
		end
	end
end

local function weakenMonster(tid, percent, ms)
	for _, combat in ipairs({COMBAT_DEATHDAMAGE, COMBAT_EARTHDAMAGE, COMBAT_PHYSICALDAMAGE}) do
		Glyphs.reduceResistance(tid, combat, percent, ms)
	end
end

-- After the damage, with the enemies hit (a creature that died is not a creature anymore: that is a kill). factors = {fmin, fmax} of the spell.
function Necro.strike(cid, key, targets, factors)
	local glyph = Glyphs.get(cid, key)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		else
			if(glyph.shred) then
				weakenMonster(tid, glyph.shred.percent, glyph.shred.duration)
			end

			if(glyph.poisonOn) then
				Necro.poisonTarget(cid, tid, {poison = glyph.poisonOn}, factors and factors[1], factors and factors[2])
			end

			if(glyph.slowAll and Glyphs.paralyze(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Glyphs.paralyze(cid, tid, 0.95, glyph.stunAll.ms)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end
		end
	end

	local mana, heal = 0, 0
	if(hits > 0) then
		if(glyph.manaHit) then
			mana = mana + math.floor(getCreatureMaxMana(cid) * glyph.manaHit.percent * math.min(hits, glyph.manaHit.targets) / 100)
		end

		if(glyph.sede) then
			heal = heal + math.floor(getCreatureMaxHealth(cid) * glyph.sede.percent * math.min(hits, glyph.sede.targets) / 100)
		end

		if(glyph.feedAll) then
			local percent = glyph.feedAll.percent * math.min(hits, glyph.feedAll.targets)
			for _, sid in ipairs(Necro.summons(cid, true, true)) do
				doCreatureAddHealth(sid, math.max(1, math.floor(getCreatureMaxHealth(sid) * percent / 100)))
				doSendMagicEffect(getCreaturePosition(sid), CONST_ME_MAGIC_GREEN)
			end
		end

		if(glyph.soulHit and hits >= (glyph.soulHit.targets or 1) and math.random(100) <= glyph.soulHit.chance) then
			giveSoul(cid, glyph.soulHit.amount)
		end
	end

	if(killed > 0 and glyph.slain) then
		if(glyph.slain.soul) then
			giveSoul(cid, glyph.slain.soul * math.min(killed, 3))
		end

		mana = mana + math.floor(getCreatureMaxMana(cid) * (glyph.slain.mana or 0) * math.min(killed, 3) / 100)
		heal = heal + math.floor(getCreatureMaxHealth(cid) * (glyph.slain.heal or 0) * math.min(killed, 3) / 100)
	end

	if(mana > 0 or heal > 0) then
		giveBack(cid, mana, heal)
	end
end

-- Effects of the glyph of the spell that raised a summon, after each hit of it (Necro.hit and the scripts of the summons that do not use it).
function Necro.afterSummonHit(summon, target, min, max)
	local glyph, master = Necro.ownerGlyph(summon)
	if(not glyph or not isCreature(summon) or not isCreature(target)) then
		return
	end

	if(glyph.summonLeech and not Necro.isDragon(summon) and getCreatureHealth(summon) > 0) then
		doCreatureAddHealth(summon, math.max(1, math.floor((min + max) / 2 * glyph.summonLeech / 100)))
	end

	if(getCreatureHealth(target) <= 0) then
		return
	end

	if(glyph.summonSlow) then
		Glyphs.paralyze(summon, target, glyph.summonSlow.percent, glyph.summonSlow.duration)
	end

	if(glyph.summonPoison) then
		Necro.poisonTarget(master, target, {poison = glyph.summonPoison})
	end

	if(glyph.summonShred) then
		weakenMonster(target, glyph.summonShred.percent, glyph.summonShred.duration)
	end
end

-- Attacks of the summons -----------------------------------------------------------------------------------------------------

function Necro.summonValues(summon, fmin, fmax)
	local master = getCreatureMaster(summon)
	if(not master or master == summon or not isPlayer(master)) then
		return 1, 1
	end

	local min, max = Necro.values(master, fmin, fmax)
	if(hasCreatureBuff(master, "Unholy Frenzy")) then
		-- glyph of Unholy Frenzy: .frenzy = multiplier (Dire Frenzy), .leech = % of the damage of the attack that heals the summon
		local frenzy = Necro.glyph(master, "unholy frenzy")
		local multiplier = frenzy and frenzy.frenzy or Necro.frenzyMultiplier
		min, max = math.floor(min * multiplier), math.floor(max * multiplier)
		if(frenzy and frenzy.leech and isCreature(summon) and getCreatureHealth(summon) > 0) then
			doCreatureAddHealth(summon, math.max(1, math.floor((min + max) / 2 * frenzy.leech / 100)))
		end
	end

	-- glyph of the spell that raised the summon: .summonDamage = multiplier of every attack (Bone Fencer)
	local own = Necro.ownerGlyph(summon)
	if(own and own.summonDamage) then
		min, max = math.floor(min * own.summonDamage), math.floor(max * own.summonDamage)
	end

	-- tree: .pack = {percent, max}: +percent% damage for each OTHER summon of the owner alive (up to max)
	if(own and own.pack) then
		local others = math.max(0, #Necro.summons(master, false, true) - 1)
		local factor = 1 + own.pack.percent / 100 * math.min(others, own.pack.max)
		min, max = math.floor(min * factor), math.floor(max * factor)
	end

	return math.max(1, min), math.max(1, max)
end

function Necro.hit(summon, target, combatType, fmin, fmax, effect, shoot)
	if(not isCreature(target)) then
		return false
	end

	local min, max = Necro.summonValues(summon, fmin, fmax)
	if(shoot) then
		doSendDistanceShoot(getCreaturePosition(summon), getCreaturePosition(target), shoot)
	end

	doTargetCombatHealth(summon, target, combatType, -min, -max, effect or CONST_ME_NONE)
	Necro.afterSummonHit(summon, target, min, max)
	return true
end
