-- Bard skill tree engine (data/lib/403-trees-bard.lua has the trees). It extends the Bard table of data/lib/386-bard.lua. The spells read their glyph with Bard.glyph(cid, name)
-- (= Glyphs.get), so the fields written by the nodes reach them without any context; the 13 scripts call
--   Bard.cast(cid, name)                once per cast, as soon as the target is valid. It stores the glyph in Bard.current (read by Bard.values / hit / maxTempo) and applies the
--                                       effects of the cast (thrift, selfMend, purge, aegis, rush, tempoGain, party*)
--   Bard.strike(cid, name, enemies)     after the damage, with the enemies hit
--   Bard.select(cid, name) / restore    makes the spell the current one without any effect (the Encore repeats a verse with the nodes of that verse)
--   Bard.duration(cid, ms)              `ms` x lengthen of the nodes
-- The songs (War March, Lullaby, Ballad of Iron, Dissonant Chant), the pulses and the Requiem have no glyphs, so no trees.
-- Generic fields (written by the nodes, see 403-trees-bard.lua):
--   damage / healing (x, the glyph or the nodes), with the dynamic nodes cadence = {percent} (+percent% per point of Tempo), accompany = {percent} (+percent% while a song plays) and
--   ensemble = {percent, max} (+percent% damage and healing per other ally within the radius of the songs), and the per-target node breaker = {below, damage}
--   Tempo:    tempoGain (points when a song plays), tempoMax (+points of the maximum)
--   on cast:  thrift (% of the mana back), selfMend (% of your health), purge, aegis = {percent, duration} (only you), rush (ms of haste), lengthen (x the buffs of the spell),
--             partyMend (% of the health), partyWard = {percent, duration}, partyHaste (ms), partyMana (% of the maximum mana) of you and the allies in the radius of the songs
--   on hit:   slowAll = {percent, duration}, stunAll = {chance, ms} (bosses are immune), manaHit / sede = {percent, targets}, slain = {mana, heal}
--   own:      rallyGuard (+% of the shield of Rally), finale (+% per point of Tempo of the Crescendo), replayPlus (+% of the effect of the Encore)
Bard.costs = { -- mana of each spell in spells.xml
	["discordant note"] = 10, ["resonance"] = 50, ["radiant hymn"] = 25, ["choir of light"] = 70, ["dirge"] = 30, ["funeral march"] = 90, ["soothing verse"] = 25,
	["grand verse"] = 90, ["rally"] = 50, ["quickstep"] = 60, ["silencing chord"] = 80, ["encore"] = 40, ["crescendo"] = 120
}

Bard.aegisSubId = 9403
Bard.wardSubId = 9404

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
		if(Bard.current == token) then
			Bard.current = nil
		end
	end, 1)
end

-- makes the spell the current one (see Bard.current in 386-bard.lua) and returns its glyph with the nodes. It is cleared right after the script
function Bard.select(cid, name)
	local glyph = isPlayer(cid) and Glyphs.get(cid, "bard/" .. name) or nil
	local token = {cid = cid, key = "bard/" .. name, name = name, glyph = glyph}
	Bard.current = token
	clearLater(token)
	return glyph
end

function Bard.restore(token)
	Bard.current = token
	clearLater(token)
end

function Bard.duration(cid, ms)
	local lengthen = Bard.field(cid, "lengthen")
	return lengthen and math.floor(ms * lengthen) or ms
end

-- number of allies other than you within the radius of the songs (cached for the cast)
function Bard.companions(cid)
	local current = Bard.current
	if(current and current.cid == cid) then
		if(not current.companions) then
			current.companions = math.max(0, #Bard.allies(cid) - 1)
		end

		return current.companions
	end

	return math.max(0, #Bard.allies(cid) - 1)
end

function Bard.cast(cid, name)
	local glyph = Bard.select(cid, name)
	if(not glyph) then
		return nil
	end

	local mana = glyph.thrift and math.floor((Bard.costs[name] or 0) * math.min(100, glyph.thrift) / 100) or 0
	local heal = glyph.selfMend and math.floor(getCreatureMaxHealth(cid) * glyph.selfMend / 100) or 0
	giveBack(cid, mana, heal)

	if(glyph.purge) then
		Glyphs.cleanse(cid)
	end

	if(glyph.tempoGain and #Bard.songs(cid) > 0) then
		Bard.setTempo(cid, Bard.tempo(cid) + glyph.tempoGain)
	end

	if(glyph.aegis) then
		Glyphs.statBuff(cid, {
			name = "Bard Aegis", duration = glyph.aegis.duration, subId = Bard.aegisSubId, effect = CONST_ME_SOUND_BLUE,
			description = glyph.aegis.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.aegis.percent)
		})
	end

	if(glyph.rush) then
		Glyphs.haste(cid, glyph.rush)
	end

	if(glyph.partyMend or glyph.partyWard or glyph.partyHaste or glyph.partyMana) then
		for _, tid in ipairs(Bard.allies(cid)) do
			if(glyph.partyMend) then
				doCreatureAddHealth(tid, math.max(1, math.floor(getCreatureMaxHealth(tid) * glyph.partyMend / 100)))
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_MAGIC_BLUE)
			end

			if(glyph.partyWard) then
				Glyphs.statBuff(tid, {
					name = "Bard Ward", duration = glyph.partyWard.duration, subId = Bard.wardSubId, effect = CONST_ME_SOUND_BLUE,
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

function Bard.strike(cid, name, targets)
	local glyph = Glyphs.get(cid, "bard/" .. name)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		else
			if(glyph.slowAll and Bard.slow(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Bard.slow(cid, tid, 0.95, glyph.stunAll.ms)) then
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
