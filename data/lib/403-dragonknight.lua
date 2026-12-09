-- Dragon Knight skill tree engine (data/lib/403-trees-dragonknight.lua has the trees). It extends the DragonKnight table of data/lib/382-dragonknight.lua. The spells read their
-- glyph with DragonKnight.glyph(cid, name) (= Glyphs.get), so the fields written by the nodes reach them without any context; the 15 scripts call
--   DragonKnight.cast(cid, name)                once per cast, as soon as the target is valid. It stores the glyph in DragonKnight.current (read by DragonKnight.values / hit /
--                                               applyStatus / heal / the statuses / zone) and applies the effects of the cast (thrift, furyGain, regen, aegis, rush, purge)
--   DragonKnight.strike(cid, name, enemies)     after the damage, with the enemies hit
--   DragonKnight.select(cid, name) / restore    makes the spell the current one without any effect (timers: the pulses of the zones)
--   DragonKnight.duration(cid, ms)              `ms` x lengthen of the nodes
-- Generic fields (written by the nodes, see 403-trees-dragonknight.lua):
--   damage / healing (x, the glyph or the nodes), with the dynamic nodes furor = {percent} (+percent% per 10 points of fury), dominion = {percent, max} (+percent% per enemy
--   within 2 sqm) and formMight = {percent} (more damage in Dragon Form), and the per-target nodes exploit = {percent, max} (+percent% per status on the target) and
--   hunger = {below, damage} (x damage against a target with `below`% of health or less)
--   Statuses: statusAll (extra stacks of the status of the bond on every hit), dotPower (+% damage), dotLong (+seconds), poisonMax (+stacks of venom)
--   on cast:  thrift (% of the mana back), furyGain (fury), regen (% of your health over 3s), aegis = {percent, duration}, rush (ms of haste), purge (cleans the harmful conditions),
--             lengthen (x the buffs of the spell), scaleGuard (physical resistance of Dragon Scales), rageFist / rageBond (Dragonrage), reflectHeal (Dragon Scales)
--   on hit:   shred = {percent, duration} (resistance of the element of the bond), slowAll = {percent, duration}, stunAll = {chance, ms}, expose = {percent, duration} (more
--             damage of every element), sede = {percent, targets}, slain = {heal, fury}
DragonKnight.costs = { -- mana of each spell in spells.xml
	["draconic strike"] = 10, ["dragon mend"] = 25, ["wyrm cleave"] = 30, ["scale bash"] = 35, ["tail sweep"] = 45, ["draconic charge"] = 55, ["dragon breath"] = 70,
	["roar"] = 60, ["greater dragon mend"] = 100, ["dragon scales"] = 90, ["dragonrage"] = 120, ["dragon hide"] = 150, ["wing gust"] = 150, ["wyrmfang finisher"] = 200,
	["draconic cataclysm"] = 400
}

DragonKnight.aegisSubId = 9111
DragonKnight.nearRadius = 2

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
		if(DragonKnight.current == token) then
			DragonKnight.current = nil
		end
	end, 1)
end

-- makes the spell the current one (see DragonKnight.current in 382-dragonknight.lua) and returns its glyph with the nodes. It is cleared right after the script
function DragonKnight.select(cid, name)
	local glyph = isPlayer(cid) and Glyphs.get(cid, "dragonknight/" .. name) or nil
	local token = {cid = cid, key = "dragonknight/" .. name, name = name, glyph = glyph}
	DragonKnight.current = token
	clearLater(token)
	return glyph
end

-- the spell of a timer (the pulses of a zone) is the current one again
function DragonKnight.restore(token)
	DragonKnight.current = token
	clearLater(token)
end

function DragonKnight.duration(cid, ms)
	local lengthen = DragonKnight.field(cid, "lengthen")
	return lengthen and math.floor(ms * lengthen) or ms
end

-- multiplier of the healing of the spell being cast (glyph + nodes: healing)
function DragonKnight.healing(cid)
	local current = DragonKnight.current
	if(current and current.cid == cid) then
		return Glyphs.multiplier(cid, current.key, "healing")
	end

	return 1
end

-- number of enemies within DragonKnight.nearRadius of the caster (cached for the cast: a hit asks for it once per enemy)
function DragonKnight.nearby(cid)
	local current = DragonKnight.current
	if(current and current.cid == cid) then
		if(not current.near) then
			current.near = #DragonKnight.enemies(cid, getCreaturePosition(cid), DragonKnight.nearRadius)
		end

		return current.near
	end

	return #DragonKnight.enemies(cid, getCreaturePosition(cid), DragonKnight.nearRadius)
end

function DragonKnight.cast(cid, name)
	local glyph = DragonKnight.select(cid, name)
	if(not glyph) then
		return nil
	end

	if(glyph.furyGain) then
		DragonKnight.addFury(cid, glyph.furyGain)
	end

	local mana = glyph.thrift and math.floor((DragonKnight.costs[name] or 0) * math.min(100, glyph.thrift) / 100) or 0
	giveBack(cid, mana, 0)

	if(glyph.regen) then
		Glyphs.healOverTime(cid, math.max(3, math.floor(getCreatureMaxHealth(cid) * glyph.regen / 100)), 3, 1000, CONST_ME_MAGIC_GREEN)
	end

	if(glyph.aegis) then
		Glyphs.statBuff(cid, {
			name = "Dragon Aegis", duration = glyph.aegis.duration, subId = DragonKnight.aegisSubId, effect = CONST_ME_MAGIC_BLUE,
			description = glyph.aegis.percent .. "% less damage from every element.", params = Glyphs.absorbAll(glyph.aegis.percent)
		})
	end

	if(glyph.rush) then
		Glyphs.haste(cid, glyph.rush)
	end

	if(glyph.purge) then
		Glyphs.cleanse(cid)
	end

	return glyph
end

function DragonKnight.strike(cid, name, targets)
	local glyph = Glyphs.get(cid, "dragonknight/" .. name)
	if(not glyph or not isPlayer(cid)) then
		return
	end

	local combat = DragonKnight.def(cid).combat
	local hits, killed = 0, 0
	for _, tid in ipairs(targets or {}) do
		hits = hits + 1
		if(not isCreature(tid) or getCreatureHealth(tid) <= 0) then
			killed = killed + 1
		else
			if(glyph.shred) then
				Glyphs.reduceResistance(tid, combat, glyph.shred.percent, glyph.shred.duration)
			end

			if(glyph.expose) then
				DragonKnight.weaken(tid, glyph.expose.percent, glyph.expose.duration)
			end

			if(glyph.slowAll and Glyphs.paralyze(cid, tid, glyph.slowAll.percent, glyph.slowAll.duration)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end

			if(glyph.stunAll and math.random(100) <= glyph.stunAll.chance and Glyphs.paralyze(cid, tid, 0.95, glyph.stunAll.ms)) then
				doSendMagicEffect(getCreaturePosition(tid), CONST_ME_STUN)
			end
		end
	end

	local heal = 0
	if(hits > 0 and glyph.sede) then
		heal = heal + math.floor(getCreatureMaxHealth(cid) * glyph.sede.percent * math.min(hits, glyph.sede.targets) / 100)
	end

	if(killed > 0 and glyph.slain) then
		heal = heal + math.floor(getCreatureMaxHealth(cid) * (glyph.slain.heal or 0) * math.min(killed, 3) / 100)
		DragonKnight.addFury(cid, (glyph.slain.fury or 0) * math.min(killed, 3))
	end

	giveBack(cid, 0, heal)
end
