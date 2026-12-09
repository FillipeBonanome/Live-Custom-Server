-- Knight skill tree engine (data/lib/403-trees-knight.lua has the trees). The Knight (4 / 8) is the tank of the server: shield, armor, taunt and holding the
-- line. The Knight spells are normal formula spells (SpellBalance) that read their glyph with Glyphs.get(cid, KEY), so the fields written by the nodes
-- reach them without any context. This file only holds the helpers that the scripts of the 12 Knight spells with a tree call:
--   Knight.cast(cid, key)                                once per cast: effects on you and on your party
--   Knight.strike(cid, key, enemies [, {fmin, fmax}])    after the damage, with the enemies hit (fmin / fmax = factors of the formula, for the bleeding)
--   Knight.enemiesAround(cid, pos, radius)               enemies of the caster within radius sqm of pos
--   Knight.hasShield(cid)                                a shield in one of the hands
-- Generic fields (written by the nodes):
--   damage / healing (x, SpellBalance) with the dynamic nodes bastion = {percent, max} (+percent% per enemy within 2 sqm), shielded = x (x times with a
--   shield), bare = x (x times without a shield) and unbroken = x (x times while your health is 75% or more), see 403-trees-knight.lua
--   on cast:  thrift (% of the mana back), mend (% of your health), regrow = {percent, ticks} (health every second), cleanseSelf, aegis = {percent, duration}
--             (less damage from every element), plate = {percent, duration} (less physical damage), fortify = {percent, duration} (shield skill), rush (ms of
--             haste), taunt = {range} (the monsters near you attack you), partyMend / partyWard = {percent, duration} / partyHaste (ms) / cleanseParty
--             (you and the party within 4 sqm)
--   on hit:   shred = {percent, duration} (physical resistance of the monsters), slowAll = {percent, duration}, stunAll = {chance, ms}, provoke (every enemy
--             hit attacks you), bleedOn = {percent, ticks} (bleeding for % of the average damage of the spell), manaHit / sede = {percent, targets},
--             slain = {mana, heal}
Knight = {}

Knight.costs = {
	["attack/whirlwind throw"] = 40, ["attack/brutal strike"] = 30, ["attack/groundshaker"] = 160, ["attack/berserk"] = 115, ["attack/fierce berserk"] = 340,
	["healing/bruise bane"] = 40, ["healing/wound cleasing"] = 30, ["healing/fair wound cleansing"] = 110, ["healing/intense wound cleansing"] = 220,
	["support/charge"] = 100, ["support/protector"] = 200, ["support/blood rage"] = 290
}

Knight.partyRadius = 4

function Knight.enemiesAround(cid, pos, radius)
	local list = {}
	for _, tid in ipairs(getSpectators(pos, radius, radius, false) or {}) do
		if(isCreature(tid) and getCreatureHealth(tid) > 0 and getDistanceBetween(pos, getCreaturePosition(tid)) <= radius and Glyphs.isEnemy(cid, tid)) then
			table.insert(list, tid)
		end
	end

	return list
end

function Knight.hasShield(cid)
	for _, slot in ipairs({CONST_SLOT_LEFT, CONST_SLOT_RIGHT}) do
		local item = getPlayerSlotItem(cid, slot)
		if(item and item.uid ~= 0 and item.itemid ~= 0) then
			local info = getItemInfo(item.itemid)
			if(info and info.weaponType == WEAPON_SHIELD) then
				return true
			end
		end
	end

	return false
end

-- average damage of a spell with the formula level / 5 + power * factor (power = skill of the weapon + attack of the weapon), with SpellBalance applied
function Knight.average(cid, key, fmin, fmax)
	local power = Paladin.power(cid)
	local value = getPlayerLevel(cid) / 5 + power * (fmin + fmax) / 2
	return math.abs(SpellBalance.scale(cid, key, -value, "damage"))
end

-- mana and health come back a moment later (the cost of the spell is taken after the script)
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

local function ward(target, percent, ms, name, subId, params)
	Glyphs.statBuff(target, {
		name = name, duration = ms, subId = subId, effect = CONST_ME_MAGIC_BLUE,
		description = params and (percent .. "% less physical damage.") or (percent .. "% less damage from every element."),
		params = params or Glyphs.absorbAll(percent)
	})
end

local function taunt(cid, range)
	local pos = getCreaturePosition(cid)
	for _, tid in ipairs(getSpectators(pos, range, range, false) or {}) do
		if(isMonster(tid) and not getCreatureMaster(tid)) then
			doChallengeCreature(cid, tid)
		end
	end

	doSendMagicEffect(pos, CONST_ME_BLOCKHIT)
end

function Knight.cast(cid, key)
	local glyph = Glyphs.get(cid, key)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local mana = glyph.thrift and math.floor((Knight.costs[key] or 0) * math.min(100, glyph.thrift) / 100) or 0
	local heal = glyph.mend and math.floor(getCreatureMaxHealth(cid) * glyph.mend / 100) or 0
	if(mana > 0 or heal > 0) then
		giveBack(cid, mana, heal)
	end

	if(glyph.regrow) then
		Glyphs.regen(cid, glyph.regrow.percent, glyph.regrow.ticks, 1000)
	end

	if(glyph.cleanseSelf) then
		Glyphs.cleanse(cid)
	end

	if(glyph.aegis) then
		ward(cid, glyph.aegis.percent, glyph.aegis.duration, "Knight's Aegis", 9701)
	end

	if(glyph.plate) then
		ward(cid, glyph.plate.percent, glyph.plate.duration, "Iron Skin", 9702, {[CONDITION_PARAM_ABSORB_PHYSICAL] = glyph.plate.percent})
	end

	if(glyph.fortify) then
		Glyphs.statBuff(cid, {
			name = "Raised Shield", duration = glyph.fortify.duration, subId = 9703, effect = CONST_ME_MAGIC_BLUE,
			description = "+" .. glyph.fortify.percent .. "% shield skill.", params = {[CONDITION_PARAM_SKILL_SHIELDPERCENT] = 100 + glyph.fortify.percent}
		})
	end

	if(glyph.rush) then
		Glyphs.haste(cid, glyph.rush)
	end

	if(glyph.taunt) then
		taunt(cid, glyph.taunt.range)
	end

	if(glyph.partyMend or glyph.partyWard or glyph.partyHaste or glyph.cleanseParty) then
		for _, tid in ipairs(Glyphs.allies(cid, Knight.partyRadius)) do
			if(glyph.partyMend) then
				doCreatureAddHealth(tid, math.max(1, math.floor(getCreatureMaxHealth(tid) * glyph.partyMend / 100)))
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_GREEN)
			end

			if(glyph.partyWard) then
				ward(tid, glyph.partyWard.percent, glyph.partyWard.duration, "Shield Wall", 9704)
			end

			if(glyph.partyHaste) then
				Glyphs.haste(tid, glyph.partyHaste)
			end

			if(glyph.cleanseParty) then
				Glyphs.cleanse(tid)
			end
		end
	end
end

function Knight.strike(cid, key, targets, factors)
	local glyph = Glyphs.get(cid, key)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local average = (glyph.bleedOn and factors) and Knight.average(cid, key, factors[1], factors[2]) or 0
	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		else
			if(glyph.shred) then
				Glyphs.reduceResistance(tid, COMBAT_PHYSICALDAMAGE, glyph.shred.percent, glyph.shred.duration)
			end

			if(glyph.slowAll and Glyphs.paralyze(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Glyphs.paralyze(cid, tid, 0.95, glyph.stunAll.ms)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.provoke and isMonster(tid) and not getCreatureMaster(tid)) then
				doChallengeCreature(cid, tid)
			end

			if(average > 0) then
				Glyphs.bleed(cid, tid, average * glyph.bleedOn.percent / 100, glyph.bleedOn.ticks, 1000)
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
	end

	if(killed > 0 and glyph.slain) then
		mana = mana + math.floor(getCreatureMaxMana(cid) * (glyph.slain.mana or 0) * math.min(killed, 3) / 100)
		heal = heal + math.floor(getCreatureMaxHealth(cid) * (glyph.slain.heal or 0) * math.min(killed, 3) / 100)
	end

	if(mana > 0 or heal > 0) then
		giveBack(cid, mana, heal)
	end
end
