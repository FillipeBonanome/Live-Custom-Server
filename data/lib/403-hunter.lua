-- Hunter skill tree engine (data/lib/403-trees-hunter.lua has the trees). It extends the Hunter table of data/lib/388-hunter.lua. The spells read their glyph with Hunter.glyph(cid, name)
-- (= Glyphs.get), so the fields written by the nodes reach them without any context; the 21 scripts call
--   Hunter.cast(cid, name)                    once per cast, as soon as the target is valid. It stores the glyph in Hunter.current (read by Hunter.values / hit / addFocus / focusMult /
--                                             mark / placeTrap / placeTraps / maxTraps) and applies the effects of the cast (thrift, selfMend, aegis, rush, focusStart, petMend, petAegis, petHaste)
--   Hunter.strike(cid, name, enemies)         after the damage, with the enemies hit
--   Hunter.select(cid, name) / restore        makes the spell the current one without any effect (timers: the second shot of Swift Shot, the waves of Hail of Bolts, the fire of the traps...)
--   Hunter.duration(cid, n)                   `n` x lengthen of the nodes
--   Hunter.healing(cid)                       multiplier of the healing of the spell being cast
--   Hunter.afterSpring(owner, trap, victim)   called by Hunter.spring after the effect of a trap (the nodes of the trap are in trap.glyph, the glyph it was put with)
-- Call Pet, Pet: Attack, Pet: Heel, Field Dressing and Healing Salve have no glyphs, so no trees.
-- Generic fields (written by the nodes, see 403-trees-hunter.lua):
--   damage / healing (x, the glyph or the nodes), with the dynamic nodes focusFire = {percent} (+percent% per point of Focus), packFury = {percent} (+percent% while your pet is in the field)
--   and ambush = {percent, max} (+percent% per trap in the ground, up to max), and the per-target nodes markHunter = {percent} (against a marked prey) and hunger = {below, damage}
--   Focus:    focusPlus (extra points when you hit a marked prey), focusCap (more points at most), focusPower (+% per point on the big shots), focusStart (points when you cast it)
--   Marks:    markPlus (+% of the mark), markLong (+seconds), markMax (more marks at once), markHit = {seconds} (a prey you hit that is not marked gets marked)
--   Traps:    trapMore (more traps per cast), trapMax (more traps in the ground), trapLong (+seconds), trapQuick (armed at once), salvage = {percent} (mana per trap that springs),
--             slowAll / stunAll (on the monsters around a trap that springs)
--   on cast:  thrift (% of the mana back), selfMend (% of your health), aegis = {percent, duration} (only you), rush (ms of haste), lengthen (x the buffs of the spell),
--             petMend (% of the health of the pet), petAegis = {percent, duration}, petHaste (ms of haste of the pet)
--   on hit:   slowAll = {percent, duration}, stunAll = {chance, ms}, manaHit / sede = {percent, targets}, slain = {mana, heal}
--   own:      eagleAmp (Eagle Eye), bondBonus (Wild Bond), tameBonus (Tame)
Hunter.costs = { -- mana of each spell in spells.xml
	["swift shot"] = 10, ["mark prey"] = 25, ["snare trap"] = 30, ["tame"] = 60, ["eagle eye"] = 50, ["spike trap"] = 40, ["pet skill 1"] = 40, ["pet heal"] = 60, ["impaling shot"] = 70,
	["frost trap"] = 60, ["hail of bolts"] = 110, ["pet skill 2"] = 80, ["fire trap"] = 80, ["poison trap"] = 90, ["pack tactics"] = 100, ["shock trap"] = 100, ["kill shot"] = 130,
	["lure trap"] = 80, ["pet skill 3"] = 150, ["wild bond"] = 150, ["blast trap"] = 180
}

Hunter.aegisSubId = 9610
Hunter.petAegisSubId = 9611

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

Hunter.giveBack = giveBack

local function clearLater(token)
	addEvent(function()
		if(Hunter.current == token) then
			Hunter.current = nil
		end
	end, 1)
end

-- makes the spell the current one (see Hunter.current in 388-hunter.lua) and returns its glyph with the nodes. It is cleared right after the script
function Hunter.select(cid, name)
	local glyph = isPlayer(cid) and Glyphs.get(cid, "hunter/" .. name) or nil
	local token = {cid = cid, key = "hunter/" .. name, name = name, glyph = glyph}
	Hunter.current = token
	clearLater(token)
	return glyph
end

-- the spell of a timer (or of a trap that is working) is the current one again
function Hunter.restore(token)
	Hunter.current = token
	clearLater(token)
end

function Hunter.duration(cid, n)
	local lengthen = Hunter.field(cid, "lengthen")
	return lengthen and math.floor(n * lengthen) or n
end

function Hunter.healing(cid)
	local current = Hunter.current
	if(current and current.cid == cid) then
		return Glyphs.multiplier(cid, current.key, "healing")
	end

	return 1
end

local function petOf(cid)
	return HunterPets and HunterPets.petCid and HunterPets.petCid(cid) or nil
end

function Hunter.cast(cid, name)
	local glyph = Hunter.select(cid, name)
	if(not glyph) then
		return nil
	end

	local mana = glyph.thrift and math.floor((Hunter.costs[name] or 0) * math.min(100, glyph.thrift) / 100) or 0
	local heal = glyph.selfMend and math.floor(getCreatureMaxHealth(cid) * glyph.selfMend / 100) or 0
	giveBack(cid, mana, heal)

	if(glyph.focusStart) then
		Hunter.addFocus(cid, glyph.focusStart)
	end

	if(glyph.aegis) then
		Glyphs.statBuff(cid, {
			name = "Hunter Aegis", duration = glyph.aegis.duration, subId = Hunter.aegisSubId, effect = CONST_ME_MAGIC_GREEN,
			description = glyph.aegis.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.aegis.percent)
		})
	end

	if(glyph.rush) then
		Glyphs.haste(cid, glyph.rush)
	end

	local pet = (glyph.petMend or glyph.petAegis or glyph.petHaste) and petOf(cid) or nil
	if(pet) then
		if(glyph.petMend) then
			doCreatureAddHealth(pet, math.max(1, math.floor(getCreatureMaxHealth(pet) * glyph.petMend / 100)))
			doSendMagicEffect(getCreaturePosition(pet), CONST_ME_MAGIC_GREEN)
		end

		if(glyph.petAegis) then
			Glyphs.statBuff(pet, {
				name = "Pet Ward", duration = glyph.petAegis.duration, subId = Hunter.petAegisSubId, effect = CONST_ME_MAGIC_BLUE,
				description = glyph.petAegis.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.petAegis.percent)
			})
		end

		if(glyph.petHaste) then
			Glyphs.haste(pet, glyph.petHaste)
		end
	end

	return glyph
end

-- slowAll, stunAll and markHit on the enemies that are still alive; mana and health per hit and per kill
function Hunter.strike(cid, name, targets)
	local glyph = Glyphs.get(cid, "hunter/" .. name)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		else
			if(glyph.markHit and not Hunter.isMarked(cid, tid)) then
				Hunter.mark(cid, tid, glyph.markHit.seconds)
			end

			if(glyph.slowAll and Hunter.slow(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Hunter.slow(cid, tid, 0.95, glyph.stunAll.ms)) then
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

-- a trap has sprung (see Hunter.spring): the nodes of the trap are in trap.glyph
function Hunter.afterSpring(owner, trap, victim)
	local glyph = trap.glyph
	if(not glyph) then
		return
	end

	if(glyph.slowAll or glyph.stunAll) then
		local list = Hunter.enemies(owner, trap.pos, 1)
		if(isCreature(victim)) then
			table.insert(list, victim)
		end

		local seen = {}
		for _, tid in ipairs(list) do
			if(not seen[tid] and isCreature(tid) and getCreatureHealth(tid) > 0) then
				seen[tid] = true
				if(glyph.slowAll) then
					Hunter.slow(owner, tid, glyph.slowAll.percent, glyph.slowAll.duration)
				end

				if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance) then
					Hunter.slow(owner, tid, 0.95, glyph.stunAll.ms)
				end
			end
		end
	end

	local mana = glyph.salvage and math.floor(getCreatureMaxMana(owner) * glyph.salvage.percent / 100) or 0
	local heal = glyph.sede and math.floor(getCreatureMaxHealth(owner) * glyph.sede.percent / 100) or 0
	giveBack(owner, mana, heal)
end
