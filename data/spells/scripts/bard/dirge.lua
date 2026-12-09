-- Dirge: a death song at one enemy up to 4 sqm away: death damage (level/5 + magic level x 1.0 to 1.5) and 40% of it again over 4 seconds.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.linger = {percent, ticks}   the lingering damage is `percent`% of the hit, over `ticks` seconds (instead of 40% over 4)
--   glyph.siphon = {percent}          you are healed `percent`% of the damage of the hit
local config = {range = 4, damage = {1.0, 1.5}, percent = 40, ticks = 4}

local function tick(cid, target, amount, left)
	if(left <= 0 or not isCreature(cid) or not isCreature(target) or getCreatureHealth(target) <= 0) then
		return
	end

	doTargetCombatHealth(cid, target, COMBAT_DEATHDAMAGE, -amount, -amount, CONST_ME_SOUND_PURPLE)
	addEvent(tick, 1000, cid, target, amount, left - 1)
end

local function strike(cid, target, mult)
	if(not isCreature(cid) or not Archer.valid(cid, target)) then
		return false
	end

	local glyph = Bard.glyph(cid, "dirge")
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_DEATH)
	local ok, dealt = Bard.hit(cid, target, config.damage[1], config.damage[2], COMBAT_DEATHDAMAGE, {mult = mult})
	if(not ok) then
		return false
	end

	local percent = (glyph and glyph.linger) and glyph.linger.percent or config.percent
	local ticks = (glyph and glyph.linger) and glyph.linger.ticks or config.ticks
	addEvent(tick, 1000, cid, target, math.max(1, math.floor(dealt * percent / 100 / ticks)), ticks)
	if(glyph and glyph.siphon) then
		doCreatureAddHealth(cid, math.max(1, math.floor(dealt * glyph.siphon.percent / 100)))
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_RED)
	end

	Bard.strike(cid, "dirge", {target})
	return true
end

function onCastSpell(cid, var)
	local target = Bard.target(cid, config.range)
	if(not target) then
		return false
	end

	Bard.cast(cid, "dirge") -- skill tree (data/lib/403-bard.lua)
	strike(cid, target, 1)
	Bard.remember(cid, function(mult) return strike(cid, target, mult) end)
	return true
end
