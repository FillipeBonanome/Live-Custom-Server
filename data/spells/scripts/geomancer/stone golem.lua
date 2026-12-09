-- Stone Golem: raises a golem of rock next to you for 60s (only one at a time: a new cast replaces the old one). It challenges the monsters around
-- it every 3s to protect you and hits slowly (data/spells/scripts/geomancer/golem slam.lua). Its health grows with your level and power.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.bulwark = {vitality}      tank: the golem has `vitality` times the health
--   glyph.quake   = {damage}        damage: the slam of the golem is `damage` times bigger and hits the enemies around the target
local config = {monster = "Geomancer Golem", duration = 60000, hp = {800, 15, 25}, taunt = 3000, tauntRadius = 3}

local function expire(id)
	if(isCreature(id) and getCreatureHealth(id) > 0) then
		doSendMagicEffect(getCreaturePosition(id), CONST_ME_BLOCKHIT)
		doRemoveCreature(id)
	end
end

local function taunt(id)
	if(not isCreature(id) or getCreatureHealth(id) <= 0) then
		return
	end

	for _, tid in ipairs(Attacks.around(getCreatureMaster(id) or id, getCreaturePosition(id), config.tauntRadius)) do
		if(isMonster(tid)) then
			doChallengeCreature(id, tid)
		end
	end

	addEvent(taunt, config.taunt, id)
end

function onCastSpell(cid, var)
	-- one golem at a time
	for _, sid in ipairs(getCreatureSummons(cid) or {}) do
		if(isCreature(sid) and getCreatureName(sid) == config.monster) then
			doRemoveCreature(sid)
		end
	end

	local pos = getCreaturePosition(cid)
	local summon = doCreateMonster(config.monster, pos, true, true)
	if(not summon) then
		return Geomancer.cancel(cid, "There is no room for the golem.") or false
	end

	doConvinceCreature(cid, summon)

	local glyph = Geomancer.glyph(cid, "stone golem")
	local hp = config.hp[1] + config.hp[2] * getPlayerLevel(cid) + config.hp[3] * Geomancer.power(cid)
	hp = math.floor(hp * (glyph and glyph.bulwark and glyph.bulwark.vitality or 1))
	setCreatureMaxHealth(summon, hp)
	doCreatureAddHealth(summon, hp)

	doSendMagicEffect(getCreaturePosition(summon), CONST_ME_GROUNDSHAKER)
	doSendMagicEffect(getCreaturePosition(summon), CONST_ME_STONES)
	Geomancer.cast(cid)
	addEvent(expire, config.duration, summon)
	addEvent(taunt, 1000, summon)
	return true
end
