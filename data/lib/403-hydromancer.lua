-- Hydromancer skill tree engine (data/lib/403-trees-hydromancer.lua has the trees). It extends the Hydromancer table of data/lib/383-hydromancer.lua. The spells read their
-- glyph with Hydromancer.glyph(cid, name) (= Glyphs.get), so the fields written by the nodes reach them without any context; the 15 scripts call
--   Hydromancer.cast(cid, name)                 once per cast, as soon as the target is valid. It stores the glyph in Hydromancer.current (read by Hydromancer.values / hit /
--                                               addStacks / limit / exhaust) and applies the effects of the cast (thrift, selfMend, purge, aegis, party*)
--   Hydromancer.strike(cid, name, enemies)      after the damage, with the enemies hit
--   Hydromancer.select(cid, name) / restore     makes the spell the current one without any effect (timers: the pulses of Maelstrom and Abyssal Torrent, the wake of Current Rush)
--   Hydromancer.duration(cid, ms)               `ms` x lengthen of the nodes
-- Generic fields (written by the nodes, see 403-trees-hydromancer.lua):
--   damage / healing (x, the glyph or the nodes), with the dynamic node fellowship = {percent, max} (+percent% damage and healing per other party member within 5 sqm) and the
--   per-target nodes drench = {percent, max} (+percent% per stack of Drowning on the target) and ebb = {below, damage} (x damage against a target with `below`% of health or less)
--   Drowning: stackPlus (extra stacks on every hit), stackMax (+stacks), stackLong (+seconds), tickPower (+% of the tick)
--   on cast:  thrift (% of the mana back), selfMend (% of your health), purge (cleans you), aegis = {percent, duration} (only you), lengthen (x the buffs of the spell),
--             partyMend (% of the health), partyWard = {percent, duration}, partyHaste (ms), partyMana (% of the maximum mana) of you and the party within 5 sqm
--   on hit:   slowAll = {percent, duration}, stunAll = {chance, ms}, expose = {percent, duration} (more damage of every element, also for the party), drown (extra stacks),
--             manaHit = {percent, targets}, sede = {percent, targets}, slain = {mana, heal}
--   exhaustLong (+ms of the exhaust of Silencing Brine / Waterlogged)
Hydromancer.costs = { -- mana of each spell in spells.xml
	["tidal lash"] = 10, ["soothing tide"] = 25, ["tidal shove"] = 30, ["drag down"] = 40, ["undertow wave"] = 50, ["ebb and flow"] = 60, ["crashing surge"] = 70,
	["silencing brine"] = 80, ["riptide burst"] = 90, ["healing rain"] = 120, ["current rush"] = 100, ["maelstrom"] = 200, ["waterlogged"] = 200, ["tide veil"] = 150,
	["abyssal torrent"] = 300
}

Hydromancer.wardSubId = 9203
Hydromancer.aegisSubId = 9204
Hydromancer.partyRadius = 5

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
			doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
		end
	end, 300)
end

local function clearLater(token)
	addEvent(function()
		if(Hydromancer.current == token) then
			Hydromancer.current = nil
		end
	end, 1)
end

-- makes the spell the current one (see Hydromancer.current in 383-hydromancer.lua) and returns its glyph with the nodes. It is cleared right after the script
function Hydromancer.select(cid, name)
	local glyph = isPlayer(cid) and Glyphs.get(cid, "hydromancer/" .. name) or nil
	local token = {cid = cid, key = "hydromancer/" .. name, name = name, glyph = glyph}
	Hydromancer.current = token
	clearLater(token)
	return glyph
end

-- the spell of a timer is the current one again
function Hydromancer.restore(token)
	Hydromancer.current = token
	clearLater(token)
end

function Hydromancer.duration(cid, ms)
	local lengthen = Hydromancer.field(cid, "lengthen")
	return lengthen and math.floor(ms * lengthen) or ms
end

-- number of party members other than you within Hydromancer.partyRadius (cached for the cast)
function Hydromancer.companions(cid)
	local current = Hydromancer.current
	if(current and current.cid == cid) then
		if(not current.companions) then
			current.companions = math.max(0, #Hydromancer.allies(cid, Hydromancer.partyRadius) - 1)
		end

		return current.companions
	end

	return math.max(0, #Hydromancer.allies(cid, Hydromancer.partyRadius) - 1)
end

function Hydromancer.cast(cid, name)
	local glyph = Hydromancer.select(cid, name)
	if(not glyph) then
		return nil
	end

	local mana = glyph.thrift and math.floor((Hydromancer.costs[name] or 0) * math.min(100, glyph.thrift) / 100) or 0
	local heal = glyph.selfMend and math.floor(getCreatureMaxHealth(cid) * glyph.selfMend / 100) or 0
	giveBack(cid, mana, heal)

	if(glyph.purge) then
		Glyphs.cleanse(cid)
	end

	if(glyph.aegis) then
		Glyphs.statBuff(cid, {
			name = "Tide Aegis", duration = glyph.aegis.duration, subId = Hydromancer.aegisSubId, effect = CONST_ME_LOSEENERGY,
			description = glyph.aegis.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.aegis.percent)
		})
	end

	if(glyph.partyMend or glyph.partyWard or glyph.partyHaste or glyph.partyMana) then
		for _, tid in ipairs(Hydromancer.allies(cid, Hydromancer.partyRadius)) do
			if(glyph.partyMend) then
				doCreatureAddHealth(tid, math.max(1, math.floor(getCreatureMaxHealth(tid) * glyph.partyMend / 100)))
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
			end

			if(glyph.partyWard) then
				Glyphs.statBuff(tid, {
					name = "Tide Ward", duration = glyph.partyWard.duration, subId = Hydromancer.wardSubId, effect = CONST_ME_LOSEENERGY,
					description = glyph.partyWard.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.partyWard.percent)
				})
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

	return glyph
end

function Hydromancer.strike(cid, name, targets)
	local glyph = Glyphs.get(cid, "hydromancer/" .. name)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		else
			if(glyph.expose) then
				Archer.weaken(tid, glyph.expose.percent, glyph.expose.duration)
			end

			if(glyph.drown) then
				Hydromancer.addStacks(cid, tid, glyph.drown)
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
	end

	if(killed > 0 and glyph.slain) then
		mana = mana + math.floor(getCreatureMaxMana(cid) * (glyph.slain.mana or 0) * math.min(killed, 3) / 100)
		heal = heal + math.floor(getCreatureMaxHealth(cid) * (glyph.slain.heal or 0) * math.min(killed, 3) / 100)
	end

	giveBack(cid, mana, heal)
end
