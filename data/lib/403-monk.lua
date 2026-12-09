-- Monk skill tree engine (data/lib/403-trees-monk.lua has the trees). It extends the Monk table of data/lib/385-monk.lua. The spells read their glyph with Monk.glyph(cid, name)
-- (= Glyphs.get), so the fields written by the nodes reach them without any context; the 11 scripts call
--   Monk.cast(cid, name)                  once per cast, as soon as the target is valid. It stores the glyph in Monk.current (read by Monk.values / hit / gain / consume /
--                                         finisherMult / the Combo) and applies the effects of the cast (thrift, selfMend, purge, aegis, rush, comboStart)
--   Monk.strike(cid, name, enemies)       after the damage, with the enemies hit
--   Monk.select(cid, name) / restore      makes the spell the current one without any effect (timers: the kicks and punches of Whirling Kick / Hundred Fists, the second punch of Jab)
--   Monk.duration(cid, ms)                `ms` x lengthen of the nodes
--   Monk.healing(cid)                     multiplier of the healing of the spell being cast
-- Generic fields (written by the nodes, see 403-trees-monk.lua):
--   damage / healing (x, the glyph or the nodes), with the dynamic nodes rhythm = {percent} (+percent% per Combo point), poise = {percent} (+percent% while you hold a stance) and
--   kiBurn = {percent} (+percent% while Inner Focus lasts), and the per-target node breaker = {below, damage} (x damage against a target with `below`% of health or less)
--   Combo:    comboBonus = {chance} (chance of 1 extra point), comboLong (+ms), comboMax (+points), comboKeep (points the finisher keeps), comboStart (points when you cast it),
--             finisherPower (+% per point on the finishers)
--   Stances:  pushPlus (+% push chance of Tiger), craneShield (+% of the shield of Crane), dragonHeal (+% of health per point of Dragon)
--   on cast:  thrift (% of the mana back), selfMend (% of your health), purge, aegis = {percent, duration}, rush (ms of haste), lengthen (x the buffs of the spell), focusSkill (Inner Focus)
--   on hit:   slowAll = {percent, duration}, stunAll = {chance, ms} (bosses are immune), manaHit / sede = {percent, targets}, slain = {mana, heal}
Monk.costs = { -- mana of each spell in spells.xml
	["jab"] = 8, ["cross"] = 20, ["rising uppercut"] = 35, ["palm wave"] = 45, ["whirling kick"] = 60, ["pressure point"] = 50, ["meditation"] = 40, ["flying step"] = 35,
	["inner focus"] = 80, ["dragon fist"] = 90, ["hundred fists"] = 160
}

Monk.aegisSubId = 9303

-- mana and health come back a moment later (the cost of the spell is taken after the script)
local function giveBack(cid, mana, heal)
	if(mana <= 0 and heal <= 0) then
		return
	end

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

local function clearLater(token)
	addEvent(function()
		if(Monk.current == token) then
			Monk.current = nil
		end
	end, 1)
end

-- makes the spell the current one (see Monk.current in 385-monk.lua) and returns its glyph with the nodes. It is cleared right after the script
function Monk.select(cid, name)
	local glyph = isPlayer(cid) and Glyphs.get(cid, "monk/" .. name) or nil
	local token = {cid = cid, key = "monk/" .. name, name = name, glyph = glyph}
	Monk.current = token
	clearLater(token)
	return glyph
end

-- the spell of a timer is the current one again
function Monk.restore(token)
	Monk.current = token
	clearLater(token)
end

function Monk.duration(cid, ms)
	local lengthen = Monk.field(cid, "lengthen")
	return lengthen and math.floor(ms * lengthen) or ms
end

function Monk.healing(cid)
	local current = Monk.current
	if(current and current.cid == cid) then
		return Glyphs.multiplier(cid, current.key, "healing")
	end

	return 1
end

function Monk.cast(cid, name)
	local glyph = Monk.select(cid, name)
	if(not glyph) then
		return nil
	end

	local mana = glyph.thrift and math.floor((Monk.costs[name] or 0) * math.min(100, glyph.thrift) / 100) or 0
	local heal = glyph.selfMend and math.floor(getCreatureMaxHealth(cid) * glyph.selfMend / 100) or 0
	giveBack(cid, mana, heal)

	if(glyph.purge) then
		Glyphs.cleanse(cid)
	end

	if(glyph.aegis) then
		Glyphs.statBuff(cid, {
			name = "Monk Aegis", duration = glyph.aegis.duration, subId = Monk.aegisSubId, effect = CONST_ME_MAGIC_BLUE,
			description = glyph.aegis.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.aegis.percent)
		})
	end

	if(glyph.rush) then
		Glyphs.haste(cid, glyph.rush)
	end

	if(glyph.comboStart) then
		local total = math.min(Monk.maxCombo(cid), Monk.combo(cid) + glyph.comboStart)
		Monk.last[cid] = nil
		Monk.gain(cid, name .. " (start)", total - Monk.combo(cid))
		Monk.last[cid] = nil -- the next strike counts, whatever it is
	end

	return glyph
end

function Monk.strike(cid, name, targets)
	local glyph = Glyphs.get(cid, "monk/" .. name)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		else
			if(glyph.slowAll and Monk.slow(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Monk.slow(cid, tid, 0.95, glyph.stunAll.ms)) then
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
	end

	if(killed > 0 and glyph.slain) then
		mana = mana + math.floor(getCreatureMaxMana(cid) * (glyph.slain.mana or 0) * math.min(killed, 3) / 100)
		heal = heal + math.floor(getCreatureMaxHealth(cid) * (glyph.slain.heal or 0) * math.min(killed, 3) / 100)
	end

	giveBack(cid, mana, heal)
end
