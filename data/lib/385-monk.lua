-- Monk helpers shared by the Monk / Grandmaster spells (data/spells/scripts/monk/*). Spell ids 329 to 342. Design: doc/sistemas/61-monk.md
--
-- A bare-handed technician. He fights with his fists or with a FIST weapon (claws, sais, drachaku, twin hooks: weaponType fist, see doc/sistemas/62-armas-de-fist.md); no sword, axe or club, pays with mana and lives on RHYTHM:
--   * COMBO: every striker (Jab, Cross, Uppercut, Palm Wave, Whirling Kick, Pressure Point, Flying Step) adds 1 Combo point (max 5, Grandmaster 6)
--     for 4 seconds, renewed on every point. Using the SAME striker twice in a row gives no point (it only renews the timer), so he has to
--     rotate. The finishers (Dragon Fist, Hundred Fists) spend all the points: +25% damage per point. Without points they still work, weaker.
--   * STANCES: Tiger, Crane or Dragon (one at a time, switched by a spell). They change the damage, the defense and what the finishers do.
--       Tiger  +20% damage, the strikes push the enemy 1 sqm (30%, finishers always), the Combo lasts 3 s.
--       Crane  -10% damage, 15% less damage from every element, a finisher gives a short shield.
--       Dragon +0% damage, a finisher heals 2% of the max health per point, the Combo lasts 5 s.
--   Without a stance (just logged in) he fights at 100% with no extras.
-- Bosses are immune to being pushed, slowed and stunned by his spells (they still take the damage).
--
-- Monk.power(cid)                          fist skill + the attack of the fist weapon in the hands (at least Monk.handsBonus, the bare hands)
-- Monk.values(cid, fmin, fmax)             min/max = level/5 + power * factor, times the balance of the class and the stance
-- Monk.stance(cid)                         "tiger", "crane", "dragon" or nil
-- Monk.setStance(cid, name)                changes the stance (buff "Monk Stance" in !buffs)
-- Monk.combo(cid) / Monk.maxCombo(cid)     current points / maximum
-- Monk.gain(cid, key[, n])                 adds points for the striker `key` (no point when it repeats the last striker); returns the new total
-- Monk.consume(cid)                        spends all the points: returns how many; applies the effect of the stance
-- Monk.finisherMult(points)                1 + 0.25 * points
-- Monk.hit(cid, target, fmin, fmax[, o])   one physical hit (o.mult, o.effect, o.noPush); returns true when it hit
-- Monk.area(cid, pos, area, fmin, fmax[, o])
-- Monk.target(cid, distance)               current target (valid enemy, within distance) or nil with a cancel message
-- Monk.enemies(cid, pos, radius)           valid enemies around a position
-- Monk.isBoss / Monk.slow / Monk.push      control helpers (boss immune)
-- Monk.glyph(cid, name)                    active glyph of a spell (data/lib/403-glyphs.lua, key monk/<name>)
-- SubIds of the conditions: 9300 Crane Stance, 9301 Inner Focus, 9302 Crane Guard, 9303 Monk Aegis.
-- Skill tree (data/lib/403-monk.lua = engine, 403-trees-monk.lua = trees): Monk.cast(cid, name) at the start of each spell (after the target is valid), Monk.strike(cid, name, enemies)
-- after the damage. Monk.current / Monk.field(cid, name) give the fields of the nodes to values, hit, gain, consume, finisherMult and the Combo.

Monk = {
	basePoints = 5,
	promotedPoints = 6,
	comboMs = 4000,
	stanceMs = 6 * 60 * 60 * 1000, -- a stance lasts 6 hours (the buff and the Crane condition expire together)
	perPoint = 0.25,
	handsBonus = 15, -- the hands count as a weapon with this much attack
	pushChance = 30, -- % (Tiger)
	stanceCategory = "Monk Stance",
	comboCategory = "Combo",
	last = {}, -- per player: the key of the last striker (cleared when the Combo ends)
	current = nil -- {cid, key, name, glyph} of the spell being cast (glyph + nodes of the skill tree), set by Monk.select (data/lib/403-monk.lua); nil outside a cast
}

Monk.stances = {
	tiger = {name = "Tiger Stance", damage = 1.2, comboMs = 3000,
		description = "+20% damage. Your strikes can push the enemy 1 sqm and your finishers always do. The Combo lasts 3 seconds."},
	crane = {name = "Crane Stance", damage = 0.9, comboMs = 4000, subId = 9300, absorb = 15,
		description = "-10% damage and 15% less damage from every element. A finisher gives a short shield."},
	dragon = {name = "Dragon Stance", damage = 1.0, comboMs = 5000,
		description = "A finisher heals 2% of your maximum health for each Combo point spent. The Combo lasts 5 seconds."}
}

-- Basics ------------------------------------------------------------------------------------------------------------------------

-- field of the glyph (with the nodes of the tree) of the spell this caster is casting right now; nil outside a cast
local function field(cid, name)
	local current = Monk.current
	if(current and current.cid == cid and current.glyph) then
		return current.glyph[name]
	end

	return nil
end

Monk.field = field

function Monk.glyph(cid, name)
	return Glyphs and Glyphs.get and (Glyphs.get(cid, "monk/" .. name)) or nil
end

function Monk.cancel(cid, text)
	doPlayerSendCancel(cid, text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return false
end

-- attack of the fist weapon in the hands (claws, sais...; the best of the two hands), or nil with bare hands
function Monk.weaponAttack(cid)
	local best
	for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
		local item = getPlayerSlotItem(cid, slot)
		if(item and item.uid ~= 0 and item.itemid ~= 0) then
			local info = getItemInfo(item.itemid)
			if(info and info.weaponType == WEAPON_FIST) then
				local attack = (info.attack or 0) + (info.extraAttack or 0)
				if(not best or attack > best) then
					best = attack
				end
			end
		end
	end

	return best
end

-- fist skill + the attack of the fist weapon, or the bonus of the bare hands (a weapon is only better than the hands when its attack is higher)
function Monk.power(cid)
	local attack = Monk.weaponAttack(cid)
	return getPlayerSkillLevel(cid, SKILL_FIST) + math.max(Monk.handsBonus, attack or 0)
end

function Monk.stance(cid)
	local buff = getCreatureBuffByCategory(cid, Monk.stanceCategory)
	if(not buff) then
		return nil
	end

	for key, def in pairs(Monk.stances) do
		if(def.name == buff.name) then
			return key
		end
	end

	return nil
end

function Monk.damageMultiplier(cid)
	local stance = Monk.stance(cid)
	return stance and Monk.stances[stance].damage or 1
end

-- raw = true for the heals: no balance multiplier, no stance
function Monk.values(cid, fmin, fmax, raw)
	local base, power = getPlayerLevel(cid) / 5, Monk.power(cid)
	local mult = 1
	if(not raw) then
		mult = ((SpellBalance and SpellBalance.classDamage(cid)) or 1) * Monk.damageMultiplier(cid)
	end

	local current = Monk.current
	if(current and current.cid == cid) then
		mult = mult * Glyphs.multiplier(cid, current.key, raw and "healing" or "damage") -- glyph + nodes: damage, rhythm, poise, kiBurn (data/lib/403-trees-monk.lua)
	end

	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

-- for the spells that use a combat callback (Palm Wave): the SpellBalance wraps the callback and applies the balance of the class itself,
-- so only the stance is applied here (otherwise the balance would count twice)
function Monk.valuesNoBalance(cid, fmin, fmax)
	local base, power, mult = getPlayerLevel(cid) / 5, Monk.power(cid), Monk.damageMultiplier(cid)
	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

-- Stance -----------------------------------------------------------------------------------------------------------------------

function Monk.setStance(cid, name)
	local def = Monk.stances[name]
	if(not def or not isPlayer(cid)) then
		return false
	end

	return addCreatureBuff(cid, {
		name = def.name, category = Monk.stanceCategory, duration = Monk.stanceMs, description = def.description,
		onActivate = function(id)
			if(def.absorb) then
				local condition = createConditionObject(CONDITION_ATTRIBUTES, Monk.stanceMs, true, def.subId)
				for param, value in pairs(Glyphs.absorbAll(def.absorb)) do
					setConditionParam(condition, param, value)
				end

				doAddCondition(id, condition)
			end

			doSendMagicEffect(getCreaturePosition(id), name == "tiger" and CONST_ME_FIREAREA or (name == "crane" and CONST_ME_MAGIC_BLUE or CONST_ME_MAGIC_RED))
		end,
		onRemove = function(id)
			if(isCreature(id)) then
				doRemoveCondition(id, CONDITION_ATTRIBUTES, Monk.stances.crane.subId)
			end
		end
	})
end

-- Combo ------------------------------------------------------------------------------------------------------------------------

function Monk.combo(cid)
	return getCreatureBuffStacks(cid, Monk.comboCategory)
end

function Monk.maxCombo(cid)
	return (getPlayerVocation(cid) == 28 and Monk.promotedPoints or Monk.basePoints) + (field(cid, "comboMax") or 0)
end

-- cid is optional: with it the node finisherPower adds more damage per point
function Monk.finisherMult(points, cid)
	return 1 + (Monk.perPoint + (cid and (field(cid, "finisherPower") or 0) / 100 or 0)) * points
end

local function setCombo(cid, points)
	local stance = Monk.stance(cid)
	local duration = (stance and Monk.stances[stance].comboMs or Monk.comboMs) + (field(cid, "comboLong") or 0)
	local result = addCreatureBuff(cid, {
		name = "Combo", category = Monk.comboCategory, duration = duration, stacks = points,
		description = "Each point adds 25% damage to your next finisher (Dragon Fist, Hundred Fists). Use different strikers in a row to build it.",
		onRemove = function(id)
			Monk.last[id] = nil
		end
	})

	return result
end

-- points for a striker: nothing when it is the same one as the last (the timer is only renewed)
function Monk.gain(cid, key, amount)
	if(not isPlayer(cid)) then
		return 0
	end

	local current = Monk.combo(cid)
	local bonus = field(cid, "comboBonus") -- node: a chance of 1 extra point
	if(bonus and math.random(100) <= bonus.chance) then
		amount = (amount or 1) + 1
	end

	local repeated = (current > 0 and Monk.last[cid] == key)
	local total = repeated and current or math.min(Monk.maxCombo(cid), current + (amount or 1))
	if(total <= 0) then
		return 0
	end

	setCombo(cid, total)
	Monk.last[cid] = key -- after setCombo: the buff swap clears it
	if(total > current) then
		doSendAnimatedText(getCreaturePosition(cid), "Combo " .. total, TEXTCOLOR_ORANGE)
	end

	return total
end

-- spends every point and applies the effect of the stance; returns how many points there were
function Monk.consume(cid)
	local points = Monk.combo(cid)
	if(points > 0) then
		removeCreatureBuff(cid, Monk.comboCategory)
		Monk.last[cid] = nil
	end

	local stance = Monk.stance(cid)
	if(stance == "dragon" and points > 0) then
		doCreatureAddHealth(cid, math.max(1, math.floor(getCreatureMaxHealth(cid) * (0.02 + (field(cid, "dragonHeal") or 0) / 100) * points)))
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_RED)
	elseif(stance == "crane" and points > 0) then
		Monk.shield(cid, points, field(cid, "craneShield"))
	end

	local keep = field(cid, "comboKeep") -- node: the finisher keeps some of the points
	if(keep and points > 0) then
		setCombo(cid, math.min(points, keep))
		Monk.last[cid] = nil
	end

	return points
end

-- Crane: absorbs 8% of the max health per point for 4 seconds (a plain 100% physical-and-magic absorb until it is used up is not
-- possible in Lua, so it is a +40% resistance to every element while it lasts)
function Monk.shield(cid, points, extra)
	local percent = math.min(40, points * 8) + (extra or 0)
	Glyphs.statBuff(cid, {
		name = "Crane Guard", duration = 4000, subId = 9302, effect = CONST_ME_MAGIC_BLUE,
		description = "+" .. percent .. "% resistance to every element.",
		params = Glyphs.absorbAll(percent)
	})
end

-- Targets and control ----------------------------------------------------------------------------------------------------------

function Monk.target(cid, distance)
	return Archer.target(cid, distance or 1)
end

-- turns the monk to the target (the area spells use the direction he looks to)
function Monk.face(cid, target)
	if(isCreature(cid) and isCreature(target)) then
		local direction = getDirectionTo(getCreaturePosition(cid), getCreaturePosition(target))
		if(direction and direction >= 0 and direction <= 3) then
			doCreatureSetLookDirection(cid, direction)
		end
	end
end

function Monk.enemies(cid, pos, radius)
	return Archer.enemies(cid, pos, radius)
end

function Monk.isBoss(tid)
	return Hydromancer and Hydromancer.isBoss and Hydromancer.isBoss(tid) or false
end

function Monk.push(cid, tid, chance)
	if(Monk.isBoss(tid)) then
		return false
	end

	return Push.away(cid, tid, chance)
end

-- percent 0.3 = 30% slower
function Monk.slow(cid, tid, percent, ms)
	if(Monk.isBoss(tid)) then
		return false
	end

	return Glyphs.paralyze(cid, tid, percent, ms)
end

-- Damage -----------------------------------------------------------------------------------------------------------------------

-- the Tiger push, on a strike
local function tigerPush(cid, target, o)
	if(o and o.noPush) then
		return
	end

	if(Monk.stance(cid) == "tiger") then
		Monk.push(cid, target, (o and o.finisher) and 100 or Monk.pushChance + (field(cid, "pushPlus") or 0))
	end
end

function Monk.hit(cid, target, fmin, fmax, o)
	o = o or {}
	if(not isCreature(cid) or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return false
	end

	local min, max = Monk.values(cid, fmin, fmax)
	local mult = o.mult or 1
	local breaker = field(cid, "breaker") -- node: more damage against a target that is low on health
	if(breaker and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * breaker.below) then
		mult = mult * breaker.damage
	end

	doTargetCombatHealth(cid, target, COMBAT_PHYSICALDAMAGE, -math.floor(min * mult), -math.floor(max * mult), o.effect or CONST_ME_HITAREA)
	if(isCreature(target)) then
		tigerPush(cid, target, o)
	end

	return true
end

function Monk.area(cid, pos, area, fmin, fmax, o)
	o = o or {}
	if(not isCreature(cid)) then
		return false
	end

	local min, max = Monk.values(cid, fmin, fmax)
	local mult = o.mult or 1
	doAreaCombatHealth(cid, COMBAT_PHYSICALDAMAGE, pos, area, -math.floor(min * mult), -math.floor(max * mult), o.effect or CONST_ME_HITAREA)
	return true
end

-- cleanup: the Combo and the stance are buffs (the buff system clears them when the creature goes away); the table of the last striker
-- is cleared when the Combo ends. A death or a logout leaves at most one stale entry, replaced on the next login (new cid).
