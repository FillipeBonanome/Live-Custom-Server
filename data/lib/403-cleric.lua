-- Cleric skill tree engine (data/lib/403-trees-cleric.lua has the trees). It extends the Cleric table of data/lib/372-cleric.lua. The Cleric spells read
-- their glyph with Glyphs.get(cid, KEY), so the fields written by the nodes reach them without any context; the scripts of the 19 spells call
--   Cleric.cast(cid, key)                         once per cast, right before Cleric.faith (it also stores the glyph in Cleric.current, which
--                                                 Cleric.addBuff and Cleric.faith read for lengthen / faithLong / faithMax)
--   Cleric.strike(cid, key, enemies)              after the damage, with the enemies hit
--   Cleric.enemiesAround(cid, pos, radius)        enemies of the caster within radius sqm of pos
-- Generic fields (written by the nodes):
--   damage / healing (x, SpellBalance or the script) with the dynamic nodes devotion = {percent} (+percent% per stack of Faith) and
--   fellowship = {percent, max} (+percent% per other party member within 5 sqm), see 403-trees-cleric.lua
--   Faith:    faithGain (extra stacks per cast), faithLong (x the time Faith lasts), faithMax (more stacks of Faith)
--   on cast:  thrift (% of the mana back), selfMend (% of your health; "mend" is a field of the glyph of Holy Ray), partyMend (% of the health of the party within 5 sqm),
--             partyWard = {percent, duration}, partyHaste (ms), partyMana (% of the maximum mana of the party), aegis = {percent, duration}
--             (only on you), lengthen (x the buffs of the spell)
--   on hit:   shred = {percent, duration} (holy resistance of the monsters), slowAll, stunAll = {chance, ms}, manaHit / sede = {percent, targets},
--             smite = {percent, targets} (you and your party within 5 sqm recover % of their health per enemy hit), slain = {mana, heal}
Cleric.costs = {
	["attack/holy ray"] = 16, ["attack/divine lance"] = 90, ["attack/holy nova"] = 120, ["attack/rain of light"] = 130,
	["attack/celestial hammer"] = 70, ["attack/judgment"] = 140, ["attack/pillar of light"] = 200, ["attack/sacred wave"] = 250,
	["attack/divine tempest"] = 600, ["healing/soothing touch"] = 100, ["healing/group blessing"] = 160, ["healing/purify"] = 90,
	["healing/final prayer"] = 450, ["support/shield of faith"] = 80, ["support/holy fury"] = 100, ["support/divine grace"] = 120,
	["support/wall of light"] = 140, ["support/divine vitality"] = 300, ["support/radiant strikes"] = 250
}

Cleric.partyRadius = 5

function Cleric.enemiesAround(cid, pos, radius)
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
		name = name, duration = ms, subId = subId, effect = CONST_ME_HOLYAREA,
		description = percent .. "% less damage from every element.", params = Glyphs.absorbAll(percent)
	})
end

function Cleric.cast(cid, key)
	local glyph = Glyphs.get(cid, key)
	Cleric.current = glyph
	if(not glyph or not isPlayer(cid)) then
		return
	end

	for i = 1, (glyph.faithGain or 0) do
		Cleric.faith(cid)
	end

	local mana = glyph.thrift and math.floor((Cleric.costs[key] or 0) * math.min(100, glyph.thrift) / 100) or 0
	local heal = glyph.selfMend and math.floor(getCreatureMaxHealth(cid) * glyph.selfMend / 100) or 0
	if(mana > 0 or heal > 0) then
		giveBack(cid, mana, heal)
	end

	if(glyph.aegis) then
		ward(cid, glyph.aegis.percent, glyph.aegis.duration, "Holy Aegis", 8836)
	end

	if(glyph.partyMend or glyph.partyWard or glyph.partyHaste or glyph.partyMana) then
		for _, tid in ipairs(Cleric.allies(cid, getCreaturePosition(cid), Cleric.partyRadius)) do
			if(glyph.partyMend) then
				doCreatureAddHealth(tid, math.max(1, math.floor(getCreatureMaxHealth(tid) * glyph.partyMend / 100)))
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
			end

			if(glyph.partyWard) then
				ward(tid, glyph.partyWard.percent, glyph.partyWard.duration, "Holy Ward", 8835)
			end

			if(glyph.partyHaste) then
				Glyphs.haste(tid, glyph.partyHaste)
			end

			if(glyph.partyMana) then
				doCreatureAddMana(tid, math.max(1, math.floor(getCreatureMaxMana(tid) * glyph.partyMana / 100)))
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
			end
		end
	end
end

function Cleric.strike(cid, key, targets)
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
				Glyphs.reduceResistance(tid, COMBAT_HOLYDAMAGE, glyph.shred.percent, glyph.shred.duration)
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

		if(glyph.smite) then
			local percent = glyph.smite.percent * math.min(hits, glyph.smite.targets)
			for _, tid in ipairs(Cleric.allies(cid, getCreaturePosition(cid), Cleric.partyRadius)) do
				doCreatureAddHealth(tid, math.max(1, math.floor(getCreatureMaxHealth(tid) * percent / 100)))
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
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
