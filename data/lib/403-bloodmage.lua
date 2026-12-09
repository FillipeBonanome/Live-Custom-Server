-- Blood Mage skill tree engine (data/lib/403-trees-bloodmage.lua has the trees). It extends the BloodMage table of data/lib/379-bloodmage.lua. The spells read their glyph
-- with Glyphs.get(cid, KEY) (BloodMage.glyph), so the fields written by the nodes reach them without any context; the 11 scripts call
--   BloodMage.cast(cid, name)                  once per cast, as soon as the target is valid. It stores the glyph in BloodMage.current (read by BloodMage.values / hit / leech /
--                                              heal / addBleed / frenzy for damage, healing, frenzyEdge, frenzyBoost, rending, scent, bleedLong, bleedMax, bleedPower) and applies the
--                                              effects of the cast (taste, rebate, selfMend, aegis, rush, thorns)
--   BloodMage.strike(cid, name, enemies)       after the damage, with the enemies hit
--   BloodMage.debuff(cid, name, enemies)       only shred / slowAll / stunAll (used by the pulses of Blood Rain)
--   BloodMage.select(cid, name)                makes the spell the current one without any effect (the pulses of Blood Rain, which run in an addEvent)
--   BloodMage.duration(cid, ms)                `ms` x lengthen of the nodes
-- Generic fields (written by the nodes, see 403-trees-bloodmage.lua):
--   damage / healing (x, the glyph or the nodes), with the dynamic nodes gorge = {percent} (+percent% per 10 points of Satiety) and desperation = {percent, max}
--   (+percent% per 10% of health you have lost, up to max%), and the per-target nodes rending = {percent, max} (+percent% per stack of Bleeding on the target) and
--   scent = {below, damage} (x damage against a target with `below`% of health or less)
--   Frenzy:   frenzyEdge (more % of health where the Frenzy starts), frenzyBoost (more % of damage in the Frenzy)
--   Bleeding: bleedLong (+seconds), bleedMax (+stacks), bleedPower (+% of the damage), bleedAll = {stacks} (every enemy hit gets stacks)
--   on cast:  taste (points of Satiety), rebate (% of the health the spell cost comes back), selfMend (% of your health), aegis = {percent, duration} (only you),
--             rush (ms of haste), thorns = {radius, stacks} (the enemies around you start to bleed), lengthen (x the buffs of the spell)
--   on hit:   shred = {percent, duration} (physical resistance of the monsters), slowAll = {percent, duration}, stunAll = {chance, ms}, sede = {percent, targets},
--             feed = {satiety, targets}, slain = {heal, satiety}
BloodMage.costs = { -- healthpercent of each spell in spells.xml
	["blood bolt"] = 4, ["hemorrhage"] = 5, ["blood lance"] = 7, ["crimson pact"] = 6, ["sanguine burst"] = 9, ["sanguine shield"] = 12, ["bloodletting"] = 5,
	["blood wave"] = 10, ["blood feast"] = 6, ["blood rain"] = 15, ["last rite"] = 30
}

BloodMage.aegisSubId = 8954

-- the health comes back a moment later (the cost of the spell is taken after the script)
local function giveBack(cid, heal)
	if(heal <= 0) then
		return
	end

	addEvent(function()
		if(isCreature(cid) and getCreatureHealth(cid) > 0) then
			doCreatureAddHealth(cid, heal)
			doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_RED)
		end
	end, 300)
end

-- makes the spell the current one (see BloodMage.current in 379-bloodmage.lua) and returns its glyph with the nodes. It is cleared right after the script
function BloodMage.select(cid, name)
	local glyph = isPlayer(cid) and Glyphs.get(cid, "bloodmage/" .. name) or nil
	local token = {cid = cid, key = "bloodmage/" .. name, name = name, glyph = glyph}
	BloodMage.current = token
	addEvent(function()
		if(BloodMage.current == token) then
			BloodMage.current = nil
		end
	end, 1)

	return glyph
end

function BloodMage.duration(cid, ms)
	local lengthen = BloodMage.field(cid, "lengthen")
	return lengthen and math.floor(ms * lengthen) or ms
end

function BloodMage.cast(cid, name)
	local glyph = BloodMage.select(cid, name)
	if(not glyph) then
		return nil
	end

	if(glyph.taste) then
		BloodMage.addSatiety(cid, glyph.taste)
	end

	local heal = 0
	if(glyph.rebate) then
		heal = heal + math.floor(getCreatureMaxHealth(cid) * (BloodMage.costs[name] or 0) / 100 * math.min(100, glyph.rebate) / 100)
	end

	if(glyph.selfMend) then
		heal = heal + math.floor(getCreatureMaxHealth(cid) * glyph.selfMend / 100)
	end

	giveBack(cid, heal)
	if(glyph.aegis) then
		Glyphs.statBuff(cid, {
			name = "Blood Aegis", duration = glyph.aegis.duration, subId = BloodMage.aegisSubId, effect = CONST_ME_MAGIC_RED,
			description = glyph.aegis.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.aegis.percent)
		})
	end

	if(glyph.rush) then
		BloodMage.haste(cid, 0.2, glyph.rush)
	end

	if(glyph.thorns) then
		for _, tid in ipairs(BloodMage.enemiesAround(cid, getCreaturePosition(cid), glyph.thorns.radius)) do
			BloodMage.addBleed(cid, tid, glyph.thorns.stacks)
		end
	end

	return glyph
end

-- shred, slowAll and stunAll on the enemies that are still alive
function BloodMage.debuff(cid, name, targets)
	local glyph = Glyphs.get(cid, "bloodmage/" .. name)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	for _, tid in ipairs(targets or {}) do
		if(isCreature(tid) and getCreatureHealth(tid) > 0) then
			if(glyph.shred) then
				Glyphs.reduceResistance(tid, COMBAT_PHYSICALDAMAGE, glyph.shred.percent, glyph.shred.duration)
			end

			if(glyph.slowAll and Glyphs.paralyze(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Glyphs.paralyze(cid, tid, 0.95, glyph.stunAll.ms)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end
		end
	end
end

function BloodMage.strike(cid, name, targets)
	local glyph = Glyphs.get(cid, "bloodmage/" .. name)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		elseif(glyph.bleedAll) then
			BloodMage.addBleed(cid, tid, glyph.bleedAll.stacks)
		end
	end

	BloodMage.debuff(cid, name, targets)
	local heal, satiety = 0, 0
	if(hits > 0) then
		if(glyph.sede) then
			heal = heal + math.floor(getCreatureMaxHealth(cid) * glyph.sede.percent * math.min(hits, glyph.sede.targets) / 100)
		end

		if(glyph.feed) then
			satiety = satiety + glyph.feed.satiety * math.min(hits, glyph.feed.targets)
		end
	end

	if(killed > 0 and glyph.slain) then
		heal = heal + math.floor(getCreatureMaxHealth(cid) * (glyph.slain.heal or 0) * math.min(killed, 3) / 100)
		satiety = satiety + (glyph.slain.satiety or 0) * math.min(killed, 3)
	end

	if(satiety > 0) then
		BloodMage.addSatiety(cid, satiety)
	end

	giveBack(cid, heal)
end
