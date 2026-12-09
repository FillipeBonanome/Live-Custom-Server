-- What each Hunter trap does when a monster steps on it (Hunter.defineTrap, data/lib/388-hunter.lua). The spells only PUT the trap (data/spells/scripts/hunter/*
-- trap.lua); the loop of the hunter (a half second addEvent chain in the spells Lua state) springs it, so the springs live here, in the lib.
-- Glyphs (data/lib/403-glyphs.lua, key hunter/<spell>) are read from trap.glyph, the table of the glyph the hunter had when he put the trap.
--   fields:  area = radius, damage = multiplier, ...  (see each trap)
-- Damage = power factors, like every spell (Hunter.values). All the traps hit only creatures Archer.valid allows (no friends, no summons of friends, no PZ).

-- every trap hit is scaled by Hunter.trapDamage (data/lib/388-hunter.lua): the traps are free damage on top of the shots and the pet
local function trapHit(owner, target, fmin, fmax, o)
	o = o or {}
	o.mult = (o.mult or 1) * Hunter.trapDamage
	return Hunter.hit(owner, target, fmin, fmax, o)
end

local function glyphOf(trap, field)
	return trap.glyph and trap.glyph[field] or nil
end

-- the nearest enemy within `radius` of a position (nil if none)
local function nearestEnemy(owner, pos, radius)
	local best, bestDistance
	for _, tid in ipairs(Hunter.enemies(owner, pos, radius)) do
		local d = getDistanceBetween(pos, getCreaturePosition(tid))
		if(not bestDistance or d < bestDistance) then
			best, bestDistance = tid, d
		end
	end

	return best
end

-- the victims of an area trap: everybody within `radius` of the trap
local function victims(owner, trap, radius)
	return Hunter.enemies(owner, trap.pos, radius)
end

-- Snare: the monster is held in place for 3 s (bosses are only slowed) and takes a small hit. Glyphs: wide = {radius}, barbs = {percent}
Hunter.defineTrap("snare", function(owner, trap, victim)
	local wide, barbs = glyphOf(trap, "wide"), glyphOf(trap, "barbs")
	local targets = wide and victims(owner, trap, wide.radius) or {victim}
	for _, tid in ipairs(targets) do
		local ok, avg = trapHit(owner, tid, 0.5, 0.8, {effect = CONST_ME_GREEN_RINGS})
		Hunter.slow(owner, tid, 0.95, 3000)
		if(ok and barbs and isCreature(tid)) then
			Glyphs.bleed(owner, tid, math.floor(avg * barbs.percent / 100), 4, 1000)
		end
	end
end)

-- Spike: a big physical hit and bleeding. Glyphs: deep = {damage}, venom = {percent}
Hunter.defineTrap("spike", function(owner, trap, victim)
	local deep, venom = glyphOf(trap, "deep"), glyphOf(trap, "venom")
	local ok, avg = trapHit(owner, victim, 1.6, 2.4, {mult = deep and deep.damage or 1, effect = CONST_ME_DRAWBLOOD})
	if(ok and isCreature(victim)) then
		Glyphs.bleed(owner, victim, math.floor(avg * 0.5), 5, 1000)
		if(venom) then
			Glyphs.poison(owner, victim, math.floor(avg * venom.percent / 100), 5, 1000)
		end
	end
end)

-- Frost: ice damage in an area of 1 sqm and a 50% slow for 5 s. Glyphs: deep = {radius}, brittle = {percent}
Hunter.defineTrap("frost", function(owner, trap, victim)
	local deep, brittle = glyphOf(trap, "deep"), glyphOf(trap, "brittle")
	for _, tid in ipairs(victims(owner, trap, deep and deep.radius or 1)) do
		trapHit(owner, tid, 1.0, 1.5, {combat = COMBAT_ICEDAMAGE, effect = CONST_ME_ICEATTACK})
		if(isCreature(tid)) then
			Hunter.slow(owner, tid, 0.5, 5000)
			if(brittle) then
				Hunter.weaken(tid, brittle.percent, 8000)
			end
		end
	end
end)

-- Fire: the ground burns for 4 s (a pulse per second). Glyphs: wide = {radius}, long = {pulses}
local function firePulse(owner, pos, radius, left, token)
	if(left <= 0 or not isPlayer(owner) or getCreatureHealth(owner) <= 0) then
		return
	end

	if(token) then
		Hunter.restore(token) -- skill tree: the pulses run in addEvents, with the nodes of the trap
	end

	Hunter.area(owner, pos, radius, 0.6, 0.9, {combat = COMBAT_FIREDAMAGE, effect = CONST_ME_HITBYFIRE, mult = Hunter.trapDamage})
	for dx = -radius, radius do
		for dy = -radius, radius do
			doSendMagicEffect({x = pos.x + dx, y = pos.y + dy, z = pos.z}, CONST_ME_FIREAREA)
		end
	end

	addEvent(firePulse, 1000, owner, pos, radius, left - 1, token)
end

Hunter.defineTrap("fire", function(owner, trap, victim)
	local wide, long = glyphOf(trap, "wide"), glyphOf(trap, "long")
	firePulse(owner, trap.pos, wide and wide.radius or 1, long and long.pulses or 4, trap.token)
end)

-- Poison: a cloud of 1 sqm, a hit and poison for 150% of it over 6 s. Glyphs: thick = {radius}, corrosive = {percent}
Hunter.defineTrap("poison", function(owner, trap, victim)
	local thick, corrosive = glyphOf(trap, "thick"), glyphOf(trap, "corrosive")
	for _, tid in ipairs(victims(owner, trap, thick and thick.radius or 1)) do
		local ok, avg = trapHit(owner, tid, 0.5, 0.8, {combat = COMBAT_EARTHDAMAGE, effect = CONST_ME_POISONAREA})
		if(ok and isCreature(tid)) then
			Glyphs.poison(owner, tid, math.floor(avg * 1.5), 6, 1000)
			if(corrosive) then
				Hunter.weaken(tid, corrosive.percent, 8000)
			end
		end
	end
end)

-- Shock: energy hit, paralysis of 1.5 s and the discharge jumps to 2 more enemies within 3 sqm (60%). Glyphs: web = {ms}, forked = {jumps}
Hunter.defineTrap("shock", function(owner, trap, victim)
	local web, forked = glyphOf(trap, "web"), glyphOf(trap, "forked")
	trapHit(owner, victim, 1.4, 2.0, {combat = COMBAT_ENERGYDAMAGE, effect = CONST_ME_ENERGYHIT})
	if(isCreature(victim)) then
		Hunter.slow(owner, victim, 0.9, web and web.ms or 1500)
	end

	local from, hit = isCreature(victim) and getCreaturePosition(victim) or trap.pos, {[victim] = true}
	for jump = 1, forked and forked.jumps or 2 do
		local next
		local best
		for _, tid in ipairs(Hunter.enemies(owner, from, 3)) do
			local d = getDistanceBetween(from, getCreaturePosition(tid))
			if(not hit[tid] and (not best or d < best)) then
				next, best = tid, d
			end
		end

		if(not next) then
			break
		end

		hit[next] = true
		doSendDistanceShoot(from, getCreaturePosition(next), CONST_ANI_ENERGY)
		trapHit(owner, next, 1.4, 2.0, {combat = COMBAT_ENERGYDAMAGE, mult = 0.6, effect = CONST_ME_ENERGYHIT})
		from = isCreature(next) and getCreaturePosition(next) or from
	end
end)

-- Lure: every monster within 5 sqm is forced to attack the pet (or the hunter without a pet). Glyphs: long = {radius}, armor = {percent}
Hunter.defineTrap("lure", function(owner, trap, victim)
	local long, armor = glyphOf(trap, "long"), glyphOf(trap, "armor")
	local challenger = HunterPets and HunterPets.petCid and HunterPets.petCid(owner) or owner
	for _, tid in ipairs(Hunter.enemies(owner, trap.pos, long and long.radius or 5)) do
		if(isMonster(tid) and not Hunter.isBoss(tid)) then
			doChallengeCreature(challenger, tid)
		end
	end

	if(armor and challenger ~= owner) then
		Glyphs.statBuff(challenger, {name = "Armored Lure", duration = 6000, subId = 9603, params = Glyphs.absorbAll(armor.percent), description = armor.percent .. "% less damage."})
	end
end)

-- Blast: a big explosion of 2 sqm, and it sets off the other traps within 4 sqm that have an enemy within 3 sqm of them. Glyphs: big = {radius}, chain = {damage}
Hunter.defineTrap("blast", function(owner, trap, victim)
	local big, chain = glyphOf(trap, "big"), glyphOf(trap, "chain")
	for _, tid in ipairs(victims(owner, trap, big and big.radius or 2)) do
		trapHit(owner, tid, 2.8, 4.0, {combat = COMBAT_FIREDAMAGE, effect = CONST_ME_EXPLOSIONHIT})
	end

	doSendMagicEffect(trap.pos, CONST_ME_EXPLOSIONAREA)
	for _, other in ipairs(Hunter.trapsOf(owner)) do
		if(other.id ~= trap.id and getDistanceBetween(other.pos, trap.pos) <= 4 and other.armAt <= os.time()) then
			local near = nearestEnemy(owner, other.pos, 3)
			if(near) then
				Hunter.spring(other, near)
				if(chain) then
					trapHit(owner, near, 0.8, 1.2, {combat = COMBAT_FIREDAMAGE, mult = chain.damage, effect = CONST_ME_EXPLOSIONHIT})
				end
			end
		end
	end
end)
