-- Paladin skill tree engine (data/lib/403-trees-paladin.lua has the trees; extends the Paladin table of 384-paladin.lua). The Paladin (3 / 7) is the holy
-- crusader: any weapon, FERVOR (builders fill it, finishers spend it), the three Aspects and the stances. The 12 Paladin spells with a glyph read it with
-- Glyphs.get(cid, KEY), so the fields written by the nodes reach the scripts without any context. This file only holds the helpers the scripts call:
--   Paladin.cast(cid, key)                                once per cast (after the Fervor was spent): effects on you and on your party
--   Paladin.strike(cid, key, enemies [, {fmin, fmax}])    after the damage, with the enemies hit (fmin / fmax = factors of the formula, for the afterglow)
--   Paladin.finisher(cid, key, per)                       spends the Fervor of a finisher: returns the multiplier (1 + stacks * (per + fervorPower)) and the stacks
--   Paladin.duration(cid, key, ms)                        the duration of a buff with the node lengthen
-- Generic fields (written by the nodes):
--   damage (x, SpellBalance) with the dynamic nodes zeal = percent (+percent% per Fervor stack you have, builders only), stanceEdge = {guardian, crusader,
--   sentinel} (x in that stance), aspectEdge = {wrath, mercy, vigil} (x with that aspect) and crusade = {percent, max} (+percent% per ally within 5 sqm)
--   Fervor:   fervorGain (more Fervor on every cast), fervorPower (finishers: more damage per stack), fervorKeep (finishers: % of the Fervor spent that stays),
--             fervorKill (Fervor when the spell kills)
--   on cast:  thrift (% of the mana back), mend (% of your health), regrow = {percent, ticks}, cleanseSelf, aegis = {percent, duration}, rush (ms of haste),
--             partyMend / partyWard = {percent, duration} / partyHaste (ms) (you and the party within 4 sqm), lengthen (x the duration of the buff)
--   on hit:   shred = {percent, duration} (physical resistance with the spears, holy with the rest), slowAll = {percent, duration}, stunAll = {chance, ms},
--             afterglow = {percent, delay} (a second holy hit on every enemy hit), manaHit / sede = {percent, targets}, mercyHeal = {percent, targets}
--             (only with the Aspect of Mercy), slain = {mana, heal}
Paladin.costs = {
	["attack/ethereal spear"] = 25, ["attack/divine missile"] = 40, ["attack/divine caldera"] = 160, ["attack/divine grenade"] = 160,
	["attack/strong ethereal spear"] = 55, ["paladin/radiant strike"] = 15, ["paladin/sacred weapon"] = 80, ["paladin/shield of dawn"] = 120,
	["paladin/aura of devotion"] = 250, ["paladin/wrath of heaven"] = 300, ["paladin/avenging wrath"] = 350, ["paladin/divine bulwark"] = 280
}

Paladin.partyRadius = 4

-- the spears are physical, so their nodes take physical resistance; the rest is holy
Paladin.shredTypes = {["attack/ethereal spear"] = COMBAT_PHYSICALDAMAGE, ["attack/strong ethereal spear"] = COMBAT_PHYSICALDAMAGE}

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

function Paladin.duration(cid, key, ms)
	local glyph = Glyphs.get(cid, key)
	if(glyph and glyph.lengthen) then
		return math.floor(ms * glyph.lengthen)
	end

	return ms
end

function Paladin.finisher(cid, key, per)
	local glyph = Glyphs.get(cid, key)
	local stacks = Paladin.consume(cid)
	if(glyph and glyph.fervorKeep and stacks > 0) then
		-- the Fervor that stays is given back at once (the damage of this cast already counts the whole stack)
		local keep = math.floor(stacks * glyph.fervorKeep / 100 + 0.5)
		if(keep > 0) then
			Paladin.gain(cid, keep)
		end
	end

	return Paladin.fervorMultiplier(stacks, per + (glyph and glyph.fervorPower or 0)), stacks
end

function Paladin.cast(cid, key)
	local glyph = Glyphs.get(cid, key)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local mana = glyph.thrift and math.floor((Paladin.costs[key] or 0) * math.min(100, glyph.thrift) / 100) or 0
	local heal = glyph.mend and math.floor(getCreatureMaxHealth(cid) * glyph.mend / 100) or 0
	if(mana > 0 or heal > 0) then
		giveBack(cid, mana, heal)
	end

	if(glyph.fervorGain) then
		Paladin.gain(cid, glyph.fervorGain)
	end

	if(glyph.regrow) then
		Glyphs.regen(cid, glyph.regrow.percent, glyph.regrow.ticks, 1000)
	end

	if(glyph.cleanseSelf) then
		Glyphs.cleanse(cid)
	end

	if(glyph.aegis) then
		ward(cid, glyph.aegis.percent, glyph.aegis.duration, "Radiant Aegis", 9751)
	end

	if(glyph.rush) then
		Glyphs.haste(cid, glyph.rush)
	end

	if(glyph.partyMend or glyph.partyWard or glyph.partyHaste) then
		for _, tid in ipairs(Glyphs.allies(cid, Paladin.partyRadius)) do
			if(glyph.partyMend) then
				doCreatureAddHealth(tid, math.max(1, math.floor(getCreatureMaxHealth(tid) * glyph.partyMend / 100)))
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_GREEN)
			end

			if(glyph.partyWard) then
				ward(tid, glyph.partyWard.percent, glyph.partyWard.duration, "Shared Light", 9752)
			end

			if(glyph.partyHaste) then
				Glyphs.haste(tid, glyph.partyHaste)
			end
		end
	end
end

-- a second holy hit on the enemies that survived the spell
local function glow(cid, key, list, percent, fmin, fmax)
	if(not isCreature(cid) or getCreatureHealth(cid) <= 0) then
		return
	end

	local min, max = Paladin.values(cid, fmin, fmax)
	for _, tid in ipairs(list) do
		if(isCreature(tid) and getCreatureHealth(tid) > 0) then
			Paladin.hit(cid, key, tid, math.floor(min * percent / 100), math.floor(max * percent / 100), COMBAT_HOLYDAMAGE, CONST_ME_HOLYDAMAGE)
		end
	end
end

function Paladin.strike(cid, key, targets, factors)
	local glyph = Glyphs.get(cid, key)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local ctype = Paladin.shredTypes[key] or COMBAT_HOLYDAMAGE
	local hits, killed, alive = 0, 0, {}
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		else
			table.insert(alive, tid)
			if(glyph.shred) then
				Glyphs.reduceResistance(tid, ctype, glyph.shred.percent, glyph.shred.duration)
			end

			if(glyph.slowAll and Glyphs.paralyze(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Glyphs.paralyze(cid, tid, 0.95, glyph.stunAll.ms)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end
		end
	end

	if(glyph.afterglow and factors and #alive > 0) then
		addEvent(glow, glyph.afterglow.delay, cid, key, alive, glyph.afterglow.percent, factors[1], factors[2])
	end

	if(killed > 0 and glyph.fervorKill) then
		Paladin.gain(cid, glyph.fervorKill)
	end

	local mana, heal = 0, 0
	if(hits > 0) then
		if(glyph.manaHit) then
			mana = mana + math.floor(getCreatureMaxMana(cid) * glyph.manaHit.percent * math.min(hits, glyph.manaHit.targets) / 100)
		end

		if(glyph.sede) then
			heal = heal + math.floor(getCreatureMaxHealth(cid) * glyph.sede.percent * math.min(hits, glyph.sede.targets) / 100)
		end

		if(glyph.mercyHeal and Paladin.aspect(cid) == "mercy") then
			heal = heal + math.floor(getCreatureMaxHealth(cid) * glyph.mercyHeal.percent * math.min(hits, glyph.mercyHeal.targets) / 100)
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
