-- Paladin helpers (Paladin 3 / Royal Paladin 7): the holy crusader. He fights with ANY weapon (sword, club, axe, bow, crossbow, spear), blesses it with
-- holy damage on hit, and builds FERVOR with basic attacks to power his finishers. Details in doc/sistemas/56-paladin.md.
--
-- Paladin.power(cid)                   skill of the weapon in the hands + attack of the weapon (fist skill without a weapon)
-- Paladin.stance(cid)                  "guardian" (melee weapon + shield), "crusader" (melee weapon, no shield), "sentinel" (bow / crossbow / spear), "bare"
-- Paladin.values(cid, fmin, fmax)      min/max = level/5 + power * factor, times the damage multiplier of the paladin (stance, aspect, Avenging Wrath)
-- Paladin.damageMultiplier(cid)        the multiplier above
-- Paladin.healMultiplier(cid)          multiplier of the heals (Guardian stance)
-- Paladin.fervor(cid)                  current Fervor (0 to 5; basic attacks give 1 each in src/weapons.cpp, lost after 8s without a hit)
-- Paladin.gain(cid, n)                 gives Fervor (the builder spells)
-- Paladin.consume(cid)                 returns the Fervor and sets it to 0 (the finishers)
-- Paladin.fervorMultiplier(stacks, per) 1 + stacks * per
-- Paladin.aspect(cid) / setAspect / toggleAspect   "wrath", "mercy", "vigil" or "none" (storage 54412; Mercy is applied by the source)
-- Paladin.addBuff(cid, key [, extra [, duration]])  gives one of Paladin.buffs (extra = more of each parameter, duration in ms replaces the normal one)
-- Paladin.refresh(cid)                 keeps the Fervor, Style and Aspect buffs in place (globalevent paladin.lua, once a second)
-- Paladin.valid / enemies / allies     targets (same rules as the Archer: no friends, no protection zones)
-- Paladin.hit(cid, key, target, min, max, combat, effect)   one hit of damage, scaled by SpellBalance, returns the damage or false

Paladin = {
	storageFervor = 54410,
	storageFervorTime = 54411, -- seconds (os.time) of the last Fervor gain, written by the source and by Paladin.gain
	storageAspect = 54412,
	maxFervor = 5,
	fervorSeconds = 8,
	seen = {} -- per player: the time of the last Fervor gain that the buff already shows
}

Paladin.aspects = {"wrath", "mercy", "vigil"}

-- Buffs ----------------------------------------------------------------------------------------------------------------------
Paladin.buffs = {
	sacred_weapon = {
		name = "Sacred Weapon", subId = 8330, duration = 120000,
		description = "Your weapon is blessed: basic attacks deal +15% of the damage as holy damage.",
		params = {[CONDITION_PARAM_ONHIT_HOLY] = 15}
	},
	aspect_wrath = {
		name = "Aspect of Wrath", category = "Aspect", subId = 8331, duration = 0, silent = true,
		description = "+6% holy damage on hit, +10% holy damage, +5% critical chance and +10% damage on spells.",
		params = {[CONDITION_PARAM_ONHIT_HOLY] = 6, [CONDITION_PARAM_ELEMENTAL_AMP_HOLY] = 10, [CONDITION_PARAM_CRITICALCHANCE] = 5}
	},
	aspect_mercy = {
		name = "Aspect of Mercy", category = "Aspect", subId = 8332, duration = 0, silent = true,
		description = "Basic attacks heal you for 4% of the damage, your healing spells also heal nearby party members a little, and +5% holy damage.",
		params = {[CONDITION_PARAM_ELEMENTAL_AMP_HOLY] = 5}
	},
	aspect_vigil = {
		name = "Aspect of Vigil", category = "Aspect", subId = 8333, duration = 0, silent = true,
		description = "You take 6% less damage from every element.",
		params = {
			[CONDITION_PARAM_ABSORB_PHYSICAL] = 6, [CONDITION_PARAM_ABSORB_ENERGY] = 6, [CONDITION_PARAM_ABSORB_EARTH] = 6,
			[CONDITION_PARAM_ABSORB_FIRE] = 6, [CONDITION_PARAM_ABSORB_ICE] = 6, [CONDITION_PARAM_ABSORB_HOLY] = 6,
			[CONDITION_PARAM_ABSORB_DEATH] = 6, [CONDITION_PARAM_ABSORB_DROWN] = 6
		}
	},
	style_guardian = {
		name = "Style: Guardian", category = "Style", subId = 8334, duration = 0, silent = true,
		description = "Melee weapon and shield: +4 armor, +4 defense, +15% healing.",
		params = {[CONDITION_PARAM_ARMOR] = 4, [CONDITION_PARAM_DEFENSE] = 4}
	},
	style_crusader = {
		name = "Style: Crusader", category = "Style", subId = 8335, duration = 0, silent = true,
		description = "Melee weapon without a shield: +8% damage on basic attacks and +10% damage on spells.",
		params = {[CONDITION_PARAM_BASE_DAMAGE] = 8}
	},
	style_sentinel = {
		name = "Style: Sentinel", category = "Style", subId = 8336, duration = 0, silent = true,
		description = "Bow, crossbow or spear: +6% critical chance on every attack.",
		params = {[CONDITION_PARAM_CRITICALCHANCE] = 6}
	},
	fervor = {
		name = "Fervor", subId = 8337, duration = 10000, stackable = true, maxStacks = 5, silent = true,
		description = "Every basic attack gives 1 Fervor (lost after 8s without hitting). +2% holy damage per stack. The finishers spend it.",
		params = {[CONDITION_PARAM_ELEMENTAL_AMP_HOLY] = 2}
	},
	shield_of_dawn = {
		name = "Shield of Dawn", subId = 8338, duration = 6000,
		description = "You take 25% less damage from every element.",
		params = {
			[CONDITION_PARAM_ABSORB_PHYSICAL] = 25, [CONDITION_PARAM_ABSORB_ENERGY] = 25, [CONDITION_PARAM_ABSORB_EARTH] = 25,
			[CONDITION_PARAM_ABSORB_FIRE] = 25, [CONDITION_PARAM_ABSORB_ICE] = 25, [CONDITION_PARAM_ABSORB_HOLY] = 25,
			[CONDITION_PARAM_ABSORB_DEATH] = 25, [CONDITION_PARAM_ABSORB_DROWN] = 25
		}
	},
	devotion = {
		name = "Aura of Devotion", subId = 8339, duration = 12000,
		description = "The aura of the paladin: 8% less damage from every element and +8% holy damage.",
		params = {
			[CONDITION_PARAM_ABSORB_PHYSICAL] = 8, [CONDITION_PARAM_ABSORB_ENERGY] = 8, [CONDITION_PARAM_ABSORB_EARTH] = 8,
			[CONDITION_PARAM_ABSORB_FIRE] = 8, [CONDITION_PARAM_ABSORB_ICE] = 8, [CONDITION_PARAM_ABSORB_HOLY] = 8,
			[CONDITION_PARAM_ABSORB_DEATH] = 8, [CONDITION_PARAM_ABSORB_DROWN] = 8, [CONDITION_PARAM_ELEMENTAL_AMP_HOLY] = 8
		}
	},
	avenging_wrath = {
		name = "Avenging Wrath", subId = 8340, duration = 12000,
		description = "+25% damage on spells, +15% holy damage, +10% critical chance and +10% attack speed.",
		params = {[CONDITION_PARAM_ELEMENTAL_AMP_HOLY] = 15, [CONDITION_PARAM_CRITICALCHANCE] = 10, [CONDITION_PARAM_SKILL_FIST] = 10}
	},
	divine_bulwark = {
		name = "Divine Bulwark", subId = 8341, duration = 5000,
		description = "You take 50% less damage from every element.",
		params = {
			[CONDITION_PARAM_ABSORB_PHYSICAL] = 50, [CONDITION_PARAM_ABSORB_ENERGY] = 50, [CONDITION_PARAM_ABSORB_EARTH] = 50,
			[CONDITION_PARAM_ABSORB_FIRE] = 50, [CONDITION_PARAM_ABSORB_ICE] = 50, [CONDITION_PARAM_ABSORB_HOLY] = 50,
			[CONDITION_PARAM_ABSORB_DEATH] = 50, [CONDITION_PARAM_ABSORB_DROWN] = 50
		}
	}
}

function Paladin.addBuff(cid, key, extra, duration)
	local def = Paladin.buffs[key]
	if(not def or not isPlayer(cid)) then
		return false
	end

	local length = duration or def.duration
	local ticks = length > 0 and length or -1
	return addCreatureBuff(cid, {
		name = def.name, category = def.category or def.name, duration = length, description = def.description,
		stackable = def.stackable, maxStacks = def.maxStacks,
		onActivate = function(id, stacks)
			local params = {}
			for param, value in pairs(def.params) do
				params[param] = value * (def.stackable and stacks or 1)
			end

			for param, value in pairs(extra or {}) do
				params[param] = (params[param] or 0) + value
			end

			if(next(params)) then
				local condition = createConditionObject(CONDITION_ATTRIBUTES, ticks, true, def.subId)
				for param, value in pairs(params) do
					setConditionParam(condition, param, value)
				end

				doAddCondition(id, condition)
			end

			if(not def.silent) then
				doSendMagicEffect(getCreaturePosition(id), CONST_ME_MAGIC_BLUE)
				doPlayerSendTextMessage(id, MESSAGE_STATUS_CONSOLE_BLUE, def.name .. " activated for " .. Buffs.formatTime(length / 1000) .. ".")
			end
		end,
		onRemove = function(id)
			if(isCreature(id)) then
				doRemoveCondition(id, CONDITION_ATTRIBUTES, def.subId)
			end
		end
	})
end

-- Equipment: power and stance --------------------------------------------------------------------------------------------------
local skillOf = {[WEAPON_SWORD] = SKILL_SWORD, [WEAPON_CLUB] = SKILL_CLUB, [WEAPON_AXE] = SKILL_AXE, [WEAPON_DIST] = SKILL_DISTANCE}

-- the weapon in the hands (info, item) and whether there is a shield in the other hand
function Paladin.weapon(cid)
	local weapon, shield
	for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
		local item = getPlayerSlotItem(cid, slot)
		if(item and item.uid ~= 0 and item.itemid ~= 0) then
			local info = getItemInfo(item.itemid)
			if(info) then
				if(skillOf[info.weaponType] and not weapon) then
					weapon = {info = info, item = item}
				elseif(info.weaponType == WEAPON_SHIELD) then
					shield = true
				end
			end
		end
	end

	return weapon, shield
end

function Paladin.stance(cid)
	local weapon, shield = Paladin.weapon(cid)
	if(not weapon) then
		return "bare"
	end

	if(weapon.info.weaponType == WEAPON_DIST) then
		return "sentinel"
	end

	return shield and "guardian" or "crusader"
end

-- the power comes from the weapon (a bow shoots with the attack of the bow, the ammunition has none: same rule as the basic attack)
function Paladin.power(cid)
	local weapon = Paladin.weapon(cid)
	if(not weapon) then
		return getPlayerSkillLevel(cid, SKILL_FIST) + 7
	end

	local custom = getItemAttribute(weapon.item.uid, "attack")
	local attack = (tonumber(custom) or weapon.info.attack or 0) + (weapon.info.extraAttack or 0)
	return getPlayerSkillLevel(cid, skillOf[weapon.info.weaponType]) + attack
end

function Paladin.damageMultiplier(cid)
	local mult = 1
	if(Paladin.stance(cid) == "crusader") then
		mult = mult * 1.10
	end

	if(Paladin.aspect(cid) == "wrath") then
		mult = mult * 1.10
	end

	if(hasCreatureBuff(cid, "Avenging Wrath")) then
		mult = mult * 1.25
	end

	return mult
end

function Paladin.healMultiplier(cid)
	return Paladin.stance(cid) == "guardian" and 1.15 or 1
end

function Paladin.values(cid, fmin, fmax)
	local power, base, mult = Paladin.power(cid), getPlayerLevel(cid) / 5, Paladin.damageMultiplier(cid)
	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

-- Fervor ---------------------------------------------------------------------------------------------------------------------
local function storageNumber(cid, key)
	local value = getPlayerStorageValue(cid, key)
	return (value and value > 0) and value or 0
end

function Paladin.fervor(cid)
	if(os.time() - storageNumber(cid, Paladin.storageFervorTime) > Paladin.fervorSeconds) then
		return 0
	end

	return math.min(Paladin.maxFervor, storageNumber(cid, Paladin.storageFervor))
end

function Paladin.fervorMultiplier(stacks, per)
	return 1 + stacks * per
end

-- brings the Fervor buff in line with the storage (stacks and time of the last gain)
function Paladin.refreshFervor(cid)
	local stacks, last = Paladin.fervor(cid), storageNumber(cid, Paladin.storageFervorTime)
	local current = getCreatureBuffStacks(cid, "Fervor")

	if(stacks == 0) then
		if(current > 0) then
			removeCreatureBuff(cid, "Fervor")
		end

		Paladin.seen[cid] = nil
		return
	end

	if(current == stacks and Paladin.seen[cid] == last and getCreatureCondition(cid, CONDITION_ATTRIBUTES, Paladin.buffs.fervor.subId)) then
		return
	end

	if(current > 0) then
		removeCreatureBuff(cid, "Fervor")
	end

	for _ = 1, stacks do
		Paladin.addBuff(cid, "fervor")
	end

	Paladin.seen[cid] = last
	if(stacks >= Paladin.maxFervor) then
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_FIREWORK_YELLOW)
	end
end

function Paladin.gain(cid, amount)
	if(not isPlayer(cid)) then
		return 0
	end

	local stacks = math.min(Paladin.maxFervor, Paladin.fervor(cid) + (amount or 1))
	doPlayerSetStorageValue(cid, Paladin.storageFervor, stacks)
	doPlayerSetStorageValue(cid, Paladin.storageFervorTime, os.time())
	Paladin.refreshFervor(cid)
	return stacks
end

function Paladin.consume(cid)
	local stacks = Paladin.fervor(cid)
	if(stacks > 0) then
		doPlayerSetStorageValue(cid, Paladin.storageFervor, 0)
		Paladin.refreshFervor(cid)
	end

	return stacks
end

-- Aspects --------------------------------------------------------------------------------------------------------------------
function Paladin.aspect(cid)
	return Paladin.aspects[storageNumber(cid, Paladin.storageAspect)] or "none"
end

function Paladin.setAspect(cid, key)
	local index = 0
	for i, name in ipairs(Paladin.aspects) do
		if(name == key) then
			index = i
		end
	end

	doPlayerSetStorageValue(cid, Paladin.storageAspect, index)
	Paladin.refresh(cid)
end

-- casting the aspect that is already active removes it
function Paladin.toggleAspect(cid, key)
	if(Paladin.aspect(cid) == key) then
		Paladin.setAspect(cid, "none")
		return "none"
	end

	Paladin.setAspect(cid, key)
	return key
end

-- Refresh --------------------------------------------------------------------------------------------------------------------
local function keepPermanent(cid, category, key)
	local buff = getCreatureBuffByCategory(cid, category)
	local active = type(buff) == "table"
	if(not key) then
		if(active) then
			removeCreatureBuff(cid, category)
		end

		return
	end

	local def = Paladin.buffs[key]
	-- the buff list is saved with the player but the condition is not: check both
	if(active and buff.name == def.name and getCreatureCondition(cid, CONDITION_ATTRIBUTES, def.subId)) then
		return
	end

	if(active) then
		removeCreatureBuff(cid, category)
	end

	Paladin.addBuff(cid, key)
end

function Paladin.refresh(cid)
	if(not isPaladin(cid)) then
		return
	end

	Paladin.refreshFervor(cid)

	local aspect = Paladin.aspect(cid)
	keepPermanent(cid, "Aspect", aspect ~= "none" and ("aspect_" .. aspect) or nil)

	local stance = Paladin.stance(cid)
	keepPermanent(cid, "Style", stance ~= "bare" and ("style_" .. stance) or nil)
end

-- Targets --------------------------------------------------------------------------------------------------------------------
function Paladin.valid(cid, tid)
	return Archer.valid(cid, tid)
end

function Paladin.enemies(cid, pos, radius, extra)
	return Archer.enemies(cid, pos, radius, extra)
end

function Paladin.allies(cid, pos, radius)
	return Cleric.allies(cid, pos, radius)
end

-- the current target if it is valid and within `maxDistance`; cancels the spell (returns nil) otherwise
function Paladin.target(cid, maxDistance)
	local target = getCreatureTarget(cid)
	if(target == 0 or target == cid or not isCreature(target) or getCreatureHealth(target) <= 0 or not Paladin.valid(cid, target)) then
		doPlayerSendCancel(cid, "You need a target.")
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
		return nil
	end

	local from, to = getCreaturePosition(cid), getCreaturePosition(target)
	if(from.z ~= to.z or getDistanceBetween(from, to) > maxDistance or not isSightClear(from, to, true)) then
		doPlayerSendCancel(cid, "Target out of range.")
		doSendMagicEffect(from, CONST_ME_POFF)
		return nil
	end

	return target
end

function Paladin.hit(cid, key, target, min, max, combat, effect)
	if(not isCreature(cid) or not Paladin.valid(cid, target)) then
		return false
	end

	local damage = math.random(math.min(min, max), math.max(min, max))
	damage = math.max(1, SpellBalance.scale(cid, key, damage, "damage"))
	if(not doTargetCombatHealth(cid, target, combat or COMBAT_HOLYDAMAGE, -damage, -damage, effect or CONST_ME_HOLYDAMAGE)) then
		return false
	end

	return damage
end

function Paladin.areaHit(cid, key, pos, radius, min, max, combat, effect)
	local total, hits = 0, 0
	for _, tid in ipairs(Paladin.enemies(cid, pos, radius)) do
		local damage = Paladin.hit(cid, key, tid, min, max, combat, effect)
		if(damage) then
			total, hits = total + damage, hits + 1
		end
	end

	return total, hits
end

-- heals for a random value between min and max (scaled by SpellBalance, Guardian stance and the Mercy aspect are applied by the caller)
function Paladin.heal(cid, targets, min, max, effect)
	for _, tid in ipairs(targets) do
		if(isPlayer(tid) and getCreatureHealth(tid) > 0) then
			local value = math.max(1, math.random(math.min(min, max), math.max(min, max)))
			doCreatureAddHealth(tid, value)
			doSendMagicEffect(getCreaturePosition(tid), effect or CONST_ME_MAGIC_BLUE)
		end
	end
end
