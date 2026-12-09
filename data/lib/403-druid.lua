-- Druid skill tree engine (data/lib/403-trees-druid.lua has the trees). The Druid spells are normal formula spells (SpellBalance) that read their
-- glyph with Glyphs.get(cid, KEY), so the fields written by the nodes reach them without any context. This file only holds the helpers that
-- the scripts of the 10 Druid spells with a tree call:
--   Druid.cast(cid, key)                          once per cast: effects on you and your party
--   Druid.strike(cid, key, enemies [, {fmin, fmax}])   after the damage, with the enemies hit (list taken from the target callback of the spell)
--   Druid.enemiesAround(cid, pos, radius)         enemies of the caster within radius sqm of pos
-- Generic fields (written by the nodes):
--   damage / healing (x, SpellBalance) with the dynamic nodes grove = {percent, max} (+percent% per party member within 5 sqm) and
--   solo = x (x times while nobody of your party is within 5 sqm), see 403-trees-druid.lua
--   on cast:  thrift (% of the mana back), mend (% of your health), partyMend (% of the health of the party within 5 sqm),
--             partyWard = {percent, duration} (less damage from every element on the party), aegis = {percent, duration} (the same, only on you),
--             partyHaste (ms)
--   on hit:   shred = {percent, duration} (ice and earth resistance of the monsters), slowAll = {percent, duration}, stunAll = {chance, ms},
--             rootAll = {ms} (monsters cannot walk), manaHit / sede = {percent, targets}, leechParty = {percent, targets, range} (the party
--             recovers % of its health per enemy hit), slain = {mana, heal}
--   healed (Mass Healing): hotAll = {percent, ticks}, cleanseHealed = true, hasteHealed = ms
Druid = {}

Druid.costs = {
	["attack/ice wave"] = 25, ["attack/stone shower"] = 75, ["attack/avalanche"] = 75, ["attack/terra wave"] = 210,
	["attack/wrath of nature"] = 770, ["attack/eternal winter"] = 1200, ["healing/heal friend"] = 140, ["healing/mass healing"] = 150,
	["summon/undead legion"] = 500
}

Druid.partyRadius = 5

function Druid.enemiesAround(cid, pos, radius)
	local list = {}
	for _, tid in ipairs(getSpectators(pos, radius, radius, false) or {}) do
		if(isCreature(tid) and getCreatureHealth(tid) > 0 and getDistanceBetween(pos, getCreaturePosition(tid)) <= radius and Glyphs.isEnemy(cid, tid)) then
			table.insert(list, tid)
		end
	end

	return list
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

local function ward(target, percent, ms, name, subId)
	Glyphs.statBuff(target, {
		name = name, duration = ms, subId = subId, effect = CONST_ME_MAGIC_GREEN,
		description = percent .. "% less damage from every element.", params = Glyphs.absorbAll(percent)
	})
end

function Druid.cast(cid, key)
	local glyph = Glyphs.get(cid, key)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local mana = glyph.thrift and math.floor((Druid.costs[key] or 0) * math.min(100, glyph.thrift) / 100) or 0
	local heal = glyph.mend and math.floor(getCreatureMaxHealth(cid) * glyph.mend / 100) or 0
	if(mana > 0 or heal > 0) then
		giveBack(cid, mana, heal)
	end

	if(glyph.aegis) then
		ward(cid, glyph.aegis.percent, glyph.aegis.duration, "Nature's Aegis", 8814)
	end

	if(glyph.partyMend or glyph.partyWard or glyph.partyHaste) then
		for _, tid in ipairs(Glyphs.allies(cid, Druid.partyRadius)) do
			if(glyph.partyMend) then
				doCreatureAddHealth(tid, math.max(1, math.floor(getCreatureMaxHealth(tid) * glyph.partyMend / 100)))
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_GREEN)
			end

			if(glyph.partyWard) then
				ward(tid, glyph.partyWard.percent, glyph.partyWard.duration, "Nature's Ward", 8813)
			end

			if(glyph.partyHaste) then
				Glyphs.haste(tid, glyph.partyHaste)
			end
		end
	end
end

local function root(target, ms)
	if(not isMonster(target) or getCreatureMaster(target)) then
		return false
	end

	doRemoveCondition(target, CONDITION_ROOT)
	local condition = createConditionObject(CONDITION_ROOT)
	setConditionParam(condition, CONDITION_PARAM_TICKS, ms)
	doAddCondition(target, condition)
	doSendMagicEffect(getCreaturePosition(target), CONST_ME_SMALLPLANTS)
	return true
end

function Druid.strike(cid, key, targets)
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
				Glyphs.reduceResistance(tid, COMBAT_ICEDAMAGE, glyph.shred.percent, glyph.shred.duration)
				Glyphs.reduceResistance(tid, COMBAT_EARTHDAMAGE, glyph.shred.percent, glyph.shred.duration)
			end

			if(glyph.slowAll and Glyphs.paralyze(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Glyphs.paralyze(cid, tid, 0.95, glyph.stunAll.ms)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.rootAll) then
				root(tid, glyph.rootAll.ms)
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

		if(glyph.leechParty) then
			local percent = glyph.leechParty.percent * math.min(hits, glyph.leechParty.targets)
			for _, tid in ipairs(Glyphs.allies(cid, glyph.leechParty.range)) do
				doCreatureAddHealth(tid, math.max(1, math.floor(getCreatureMaxHealth(tid) * percent / 100)))
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_GREEN)
			end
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
