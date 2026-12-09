-- Spiritblade helpers shared by the Spiritblade / Soulsworn spells (data/spells/scripts/spiritblade/*). Spell ids 360 to 373. Design: doc/sistemas/64-spiritblade.md
--
-- A swordsman who fights beside SPIRIT BLADES: floating swords that strike on their own. The blades are a counter per player (max 3, Soulsworn 5),
-- not creatures: they are visual effects around him and damage applied by a tick of one second (globalevent "spiritblade"), so they cannot be
-- attacked, do not take a sqm and cost nothing to the server.
--   * a Spiritblade starts with all the blades; a missing blade comes back every 8 seconds (Bind Blade brings one back at once);
--   * AUTO ATTACK: every blade strikes every 2 seconds (every second with Spirit Surge) at your target, or at the nearest enemy within 3 sqm
--     when you have no target; the strike is power x 0.25 to 0.35, physical (holy while the blades are Consecrated);
--   * the spells COMMAND the blades (Blade Volley, Spirit Lance, Blade Dance...), and the Shatter spends them.
-- Power = sword skill + the attack of the sword in the hands (7 without a sword).
-- Bosses are immune to being pushed by his spells (they still take the damage).
--
-- Spiritblade.power(cid)                        sword skill + attack of the sword
-- Spiritblade.values(cid, fmin, fmax[, raw])    min/max = level/5 + power * factor, times the balance of the class, the Surge and the holy bonus
-- Spiritblade.valuesNoBalance(cid, a, b)        the same without the balance (combat callbacks, which SpellBalance already wraps)
-- Spiritblade.combat(cid)                       COMBAT_HOLYDAMAGE while Consecrated, COMBAT_PHYSICALDAMAGE otherwise
-- Spiritblade.hit(cid, target, fmin, fmax[, o]) one hit (o.mult, o.combat, o.effect); returns true, average damage
-- Spiritblade.area(cid, pos, area, fmin, fmax[, o])
-- Spiritblade.strike(cid, target[, mult])       the strike of ONE blade
-- Spiritblade.blades(cid) / maxBlades(cid) / setBlades(cid, n) / need(cid, n)
-- Spiritblade.state(cid)                        {blades, nextRegen, holyUntil, holyBonus, surgeUntil, surgeRate, legionUntil}
-- Spiritblade.target / enemies / ally helpers
-- Spiritblade.tick(cid)                         once a second (globalevent "spiritblade")
-- Spiritblade.glyph(cid, name)                  active glyph of a spell (data/lib/403-glyphs.lua, key spiritblade/<name>)
-- SubIds of the conditions: 9500 Orbit Guard, 9501 Soulbind, 9503 Spirit Aegis.
-- Skill tree (data/lib/403-spiritblade.lua = engine, 403-trees-spiritblade.lua = trees): Spiritblade.cast(cid, name) at the start of each spell (after the target is valid),
-- Spiritblade.afterHit(cid, name, enemies) after the damage (Spiritblade.strike is already the strike of ONE blade). The passive strikes of the blades (the tick) run outside a cast: no nodes.

Spiritblade = {
	baseMax = 3,
	promotedMax = 5,
	regenSeconds = 8,
	strikeSeconds = 2,
	range = 3,
	strikeFactors = {0.25, 0.35}, -- factors of the strike of a blade
	promotedBonus = 1.05, -- Soulsworn: +5% on the strikes of the blades
	legionBlades = 3,
	promotedLegionBlades = 5,
	states = {},
	current = nil -- {cid, key, name, glyph} of the spell being cast (glyph + nodes of the skill tree), set by Spiritblade.select (data/lib/403-spiritblade.lua); nil outside a cast
}

local function now()
	return os.time()
end

-- field of the glyph (with the nodes of the tree) of the spell this caster is casting right now; nil outside a cast
local function field(cid, name)
	local current = Spiritblade.current
	if(current and current.cid == cid and current.glyph) then
		return current.glyph[name]
	end

	return nil
end

Spiritblade.field = field

function Spiritblade.glyph(cid, name)
	return Glyphs and Glyphs.get and (Glyphs.get(cid, "spiritblade/" .. name)) or nil
end

function Spiritblade.cancel(cid, text)
	doPlayerSendCancel(cid, text)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return false
end

function Spiritblade.promoted(cid)
	return getPlayerVocation(cid) == 32
end

function Spiritblade.baseBlades(cid)
	return Spiritblade.promoted(cid) and Spiritblade.promotedMax or Spiritblade.baseMax
end

-- State ---------------------------------------------------------------------------------------------------------------------------

function Spiritblade.state(cid)
	local st = Spiritblade.states[cid]
	if(not st) then
		st = {blades = Spiritblade.baseBlades(cid), nextRegen = 0, holyUntil = 0, holyBonus = 1, surgeUntil = 0, surgeRate = 2, legionUntil = 0, fast = false, acc = 0}
		Spiritblade.states[cid] = st
	end

	return st
end

local function legionActive(st)
	return now() < st.legionUntil
end

function Spiritblade.maxBlades(cid)
	local st = Spiritblade.state(cid)
	local extra = legionActive(st) and (Spiritblade.promoted(cid) and Spiritblade.promotedLegionBlades or Spiritblade.legionBlades) or 0
	return Spiritblade.baseBlades(cid) + extra
end

function Spiritblade.blades(cid)
	return Spiritblade.state(cid).blades
end

function Spiritblade.setBlades(cid, count)
	local st = Spiritblade.state(cid)
	st.blades = math.max(0, math.min(Spiritblade.maxBlades(cid), math.floor(count)))
	if(st.blades < Spiritblade.baseBlades(cid) and st.nextRegen <= now()) then
		st.nextRegen = now() + (st.fast and 3 or Spiritblade.regenSeconds)
	end

	return st.blades
end

-- cancels the spell when there are fewer than `count` blades
function Spiritblade.need(cid, count)
	if(Spiritblade.blades(cid) < (count or 1)) then
		return Spiritblade.cancel(cid, "You have no spirit blades.")
	end

	return true
end

function Spiritblade.surging(cid)
	return now() < Spiritblade.state(cid).surgeUntil
end

function Spiritblade.holy(cid)
	return now() < Spiritblade.state(cid).holyUntil
end

function Spiritblade.combat(cid)
	return Spiritblade.holy(cid) and COMBAT_HOLYDAMAGE or COMBAT_PHYSICALDAMAGE
end

-- Damage --------------------------------------------------------------------------------------------------------------------------

function Spiritblade.weaponAttack(cid)
	local best
	for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
		local item = getPlayerSlotItem(cid, slot)
		if(item and item.uid ~= 0 and item.itemid ~= 0) then
			local info = getItemInfo(item.itemid)
			if(info and info.weaponType == WEAPON_SWORD) then
				local attack = (info.attack or 0) + (info.extraAttack or 0)
				if(not best or attack > best) then
					best = attack
				end
			end
		end
	end

	return best
end

function Spiritblade.power(cid)
	return getPlayerSkillLevel(cid, SKILL_SWORD) + (Spiritblade.weaponAttack(cid) or 7)
end

local function multiplier(cid)
	local st = Spiritblade.state(cid)
	local mult = 1
	if(now() < st.surgeUntil) then
		mult = mult * (st.surgeBonus or 1.2)
	end

	if(now() < st.holyUntil) then
		mult = mult * st.holyBonus
	end

	return mult
end

function Spiritblade.values(cid, fmin, fmax, raw)
	local base, power = getPlayerLevel(cid) / 5, Spiritblade.power(cid)
	local mult = 1
	if(not raw) then
		mult = ((SpellBalance and SpellBalance.classDamage(cid)) or 1) * multiplier(cid)
	end

	local current = Spiritblade.current
	if(current and current.cid == cid) then
		mult = mult * Glyphs.multiplier(cid, current.key, raw and "healing" or "damage") -- glyph + nodes: damage, bladestorm, surgeBurn, holyFury (data/lib/403-trees-spiritblade.lua)
	end

	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

function Spiritblade.valuesNoBalance(cid, fmin, fmax)
	local base, power, mult = getPlayerLevel(cid) / 5, Spiritblade.power(cid), multiplier(cid)
	return math.floor((base + power * fmin) * mult), math.floor((base + power * fmax) * mult)
end

local function effectOf(combatType)
	return combatType == COMBAT_HOLYDAMAGE and CONST_ME_HOLYAREA or CONST_ME_BLOCKHIT
end

function Spiritblade.hit(cid, target, fmin, fmax, o)
	o = o or {}
	if(not isCreature(cid) or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return false
	end

	local combat = o.combat or Spiritblade.combat(cid)
	local min, max = Spiritblade.values(cid, fmin, fmax)
	local mult = o.mult or 1
	local breaker = field(cid, "breaker") -- node: more damage against a target that is low on health
	if(breaker and getCreatureHealth(target) * 100 <= getCreatureMaxHealth(target) * breaker.below) then
		mult = mult * breaker.damage
	end

	doTargetCombatHealth(cid, target, combat, -math.floor(min * mult), -math.floor(max * mult), o.effect or effectOf(combat))
	return true, math.floor((min + max) / 2 * mult)
end

function Spiritblade.area(cid, pos, area, fmin, fmax, o)
	o = o or {}
	if(not isCreature(cid)) then
		return false
	end

	local combat = o.combat or Spiritblade.combat(cid)
	local min, max = Spiritblade.values(cid, fmin, fmax)
	local mult = o.mult or 1
	doAreaCombatHealth(cid, combat, pos, area, -math.floor(min * mult), -math.floor(max * mult), o.effect or effectOf(combat))
	return true, math.floor((min + max) / 2 * mult)
end

-- the strike of one blade (a sword flies from you to the target)
function Spiritblade.strike(cid, target, mult)
	if(not isCreature(cid) or not isCreature(target) or getCreatureHealth(target) <= 0 or getTilePzInfo(getCreaturePosition(target))) then
		return false
	end

	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_WHIRLWINDSWORD)
	return Spiritblade.hit(cid, target, Spiritblade.strikeFactors[1], Spiritblade.strikeFactors[2], {mult = (mult or 1) * (Spiritblade.promoted(cid) and Spiritblade.promotedBonus or 1) * (1 + (field(cid, "bladeBoost") or 0) / 100)})
end

-- Targets -------------------------------------------------------------------------------------------------------------------------

function Spiritblade.target(cid, distance)
	return Archer.target(cid, distance)
end

function Spiritblade.enemies(cid, pos, radius)
	return Archer.enemies(cid, pos, radius)
end

function Spiritblade.isBoss(tid)
	return Hydromancer and Hydromancer.isBoss and Hydromancer.isBoss(tid) or false
end

function Spiritblade.push(cid, tid, chance)
	if(Spiritblade.isBoss(tid)) then
		return false
	end

	return Push.away(cid, tid, chance)
end

-- the target of the auto attack: your target if it is an enemy within 4 sqm, otherwise the nearest enemy within 3 sqm
function Spiritblade.bladeTarget(cid)
	local pos = getCreaturePosition(cid)
	local target = getCreatureTarget(cid)
	if(target and target ~= 0 and Archer.valid(cid, target) and not getTilePzInfo(getCreaturePosition(target))) then
		local tpos = getCreaturePosition(target)
		if(tpos.z == pos.z and getDistanceBetween(pos, tpos) <= Spiritblade.range + 1) then
			return target
		end
	end

	local best, bestDistance
	for _, tid in ipairs(Spiritblade.enemies(cid, pos, Spiritblade.range)) do
		local d = getDistanceBetween(pos, getCreaturePosition(tid))
		if(not getTilePzInfo(getCreaturePosition(tid)) and (not bestDistance or d < bestDistance)) then
			best, bestDistance = tid, d
		end
	end

	return best
end

-- Display -------------------------------------------------------------------------------------------------------------------------

function Spiritblade.showBlades(cid)
	local st = Spiritblade.state(cid)
	if(st.blades <= 0) then
		removeCreatureBuff(cid, "Spirit Blades")
		return
	end

	addCreatureBuff(cid, {
		name = "Spirit Blades", category = "Spirit Blades", duration = 3000, stacks = st.blades,
		description = "Each blade strikes your target every 2 seconds. A missing blade comes back every 8 seconds."
	})
end

function Spiritblade.timed(cid, name, seconds, description)
	addCreatureBuff(cid, {name = name, category = name, duration = seconds * 1000, description = description})
end

-- Tick ----------------------------------------------------------------------------------------------------------------------------

function Spiritblade.tick(cid)
	if(not isPlayer(cid) or getCreatureHealth(cid) <= 0) then
		Spiritblade.states[cid] = nil
		return
	end

	local st = Spiritblade.state(cid)
	local t = now()
	-- the Legion ends: the extra blades go away
	if(not legionActive(st) and st.blades > Spiritblade.baseBlades(cid)) then
		st.blades = Spiritblade.baseBlades(cid)
	end

	-- a missing blade comes back
	local base = Spiritblade.baseBlades(cid)
	if(st.blades < base) then
		if(st.nextRegen <= 0) then
			st.nextRegen = t + Spiritblade.regenSeconds
		elseif(t >= st.nextRegen) then
			st.blades = st.blades + 1
			st.nextRegen = (st.blades < base) and (t + (st.fast and 3 or Spiritblade.regenSeconds)) or 0
			if(st.blades >= base) then
				st.fast = false
			end
		end
	end

	-- auto attack: every blade strikes every `strikeSeconds` (twice as fast while surging)
	if(getTilePzInfo(getCreaturePosition(cid))) then
		-- the passive does not work inside a protection zone
		st.acc = 0
	elseif(st.blades > 0) then
		local rate = (t < st.surgeUntil) and st.surgeRate or 1
		st.acc = (st.acc or 0) + st.blades * rate / Spiritblade.strikeSeconds
		local strikes = math.floor(st.acc)
		st.acc = st.acc - strikes
		if(strikes > 0) then
			local target = Spiritblade.bladeTarget(cid)
			if(target) then
				for i = 1, math.min(strikes, 12) do
					addEvent(function(c, tid)
						if(isCreature(c) and isCreature(tid) and not getTilePzInfo(getCreaturePosition(c))) then
							Spiritblade.strike(c, tid, 1)
						end
					end, (i - 1) * 100, cid, target)
				end
			else
				st.acc = math.min(st.acc, 1)
			end
		end
	end

	Spiritblade.showBlades(cid)
end

function Spiritblade.clear(cid)
	Spiritblade.states[cid] = nil
end
