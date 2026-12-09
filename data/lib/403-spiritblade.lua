-- Spiritblade skill tree engine (data/lib/403-trees-spiritblade.lua has the trees). It extends the Spiritblade table of data/lib/387-spiritblade.lua. The spells read their glyph with
-- Spiritblade.glyph(cid, name) (= Glyphs.get), so the fields written by the nodes reach them without any context; the 11 scripts call
--   Spiritblade.cast(cid, name)                 once per cast, as soon as the target is valid. It stores the glyph in Spiritblade.current (read by Spiritblade.values / hit / strike)
--                                               and applies the effects of the cast (thrift, selfMend, purge, aegis, rush, bladeGain, quickRegen)
--   Spiritblade.afterHit(cid, name, enemies)    after the damage, with the enemies hit
--   Spiritblade.select(cid, name) / restore     makes the spell the current one without any effect (timers: the strikes of the blades, the spins of the dance...)
--   Spiritblade.duration(cid, n)                `n` x lengthen of the nodes
--   Spiritblade.healing(cid)                    multiplier of the healing of the spell being cast
-- Bind Blade, Soulbind and Spectral Legion have no glyphs, so no trees. The passive strikes of the blades (Spiritblade.tick) run outside a cast and get no nodes.
-- Generic fields (written by the nodes, see 403-trees-spiritblade.lua):
--   damage / healing (x, the glyph or the nodes), with the dynamic nodes bladestorm = {percent} (+percent% per blade you have), surgeBurn = {percent} (+percent% while Spirit Surge lasts)
--   and holyFury = {percent} (+percent% while the blades are Consecrated), the per-target node breaker = {below, damage}, and bladeBoost (+% on the strikes of the blades of the spell)
--   Blades:   bladeGain (blades when you cast it), bladeKeep (blades that Sheathe / Shatter leave), quickRegen (the blades come back every 3 s until they are all back)
--   on cast:  thrift (% of the mana back), selfMend (% of your health), purge, aegis = {percent, duration} (only you), rush (ms of haste), lengthen (x the buffs of the spell)
--   on hit:   slowAll = {percent, duration}, stunAll = {chance, ms} (bosses are immune), shred = {percent, duration} (resistance of the damage type of your blades), manaHit / sede = {percent, targets},
--             slain = {mana, heal}
--   own:      guardPlus (+% per blade of Orbit Guard), holyPlus (+ of the bonus of Consecrate), surgePlus (+% of the damage of Spirit Surge)
Spiritblade.costs = { -- mana of each spell in spells.xml
	["spirit slash"] = 10, ["blade volley"] = 40, ["orbit guard"] = 50, ["spirit lance"] = 55, ["cleaving arc"] = 60, ["blade dance"] = 80, ["consecrate"] = 60,
	["sheathe"] = 40, ["piercing flurry"] = 90, ["spirit surge"] = 100, ["shatter"] = 200
}

Spiritblade.aegisSubId = 9503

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
		if(Spiritblade.current == token) then
			Spiritblade.current = nil
		end
	end, 1)
end

-- makes the spell the current one (see Spiritblade.current in 387-spiritblade.lua) and returns its glyph with the nodes. It is cleared right after the script
function Spiritblade.select(cid, name)
	local glyph = isPlayer(cid) and Glyphs.get(cid, "spiritblade/" .. name) or nil
	local token = {cid = cid, key = "spiritblade/" .. name, name = name, glyph = glyph}
	Spiritblade.current = token
	clearLater(token)
	return glyph
end

-- the spell of a timer is the current one again
function Spiritblade.restore(token)
	Spiritblade.current = token
	clearLater(token)
end

function Spiritblade.duration(cid, n)
	local lengthen = Spiritblade.field(cid, "lengthen")
	return lengthen and math.floor(n * lengthen) or n
end

function Spiritblade.healing(cid)
	local current = Spiritblade.current
	if(current and current.cid == cid) then
		return Glyphs.multiplier(cid, current.key, "healing")
	end

	return 1
end

-- the blades that Sheathe / Shatter leave (field bladeKeep)
function Spiritblade.keep(cid)
	return Spiritblade.field(cid, "bladeKeep") or 0
end

function Spiritblade.cast(cid, name)
	local glyph = Spiritblade.select(cid, name)
	if(not glyph) then
		return nil
	end

	local mana = glyph.thrift and math.floor((Spiritblade.costs[name] or 0) * math.min(100, glyph.thrift) / 100) or 0
	local heal = glyph.selfMend and math.floor(getCreatureMaxHealth(cid) * glyph.selfMend / 100) or 0
	giveBack(cid, mana, heal)

	if(glyph.purge) then
		Glyphs.cleanse(cid)
	end

	if(glyph.bladeGain) then
		Spiritblade.setBlades(cid, Spiritblade.blades(cid) + glyph.bladeGain)
		Spiritblade.showBlades(cid)
	end

	if(glyph.quickRegen) then
		Spiritblade.state(cid).fast = true
	end

	if(glyph.aegis) then
		Glyphs.statBuff(cid, {
			name = "Spirit Aegis", duration = glyph.aegis.duration, subId = Spiritblade.aegisSubId, effect = CONST_ME_MAGIC_BLUE,
			description = glyph.aegis.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.aegis.percent)
		})
	end

	if(glyph.rush) then
		Glyphs.haste(cid, glyph.rush)
	end

	return glyph
end

function Spiritblade.afterHit(cid, name, targets)
	local glyph = Glyphs.get(cid, "spiritblade/" .. name)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local combat = Spiritblade.combat(cid)
	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		elseif(not Spiritblade.isBoss(tid)) then
			if(glyph.slowAll and Glyphs.paralyze(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Glyphs.paralyze(cid, tid, 0.95, glyph.stunAll.ms)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end
		end

		if(glyph.shred and isCreature(tid) and getCreatureHealth(tid) > 0) then
			Glyphs.reduceResistance(tid, combat, glyph.shred.percent, glyph.shred.duration)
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
