-- Radiant Hymn: a hymn of light at one enemy up to 4 sqm away, holy damage (level/5 + magic level x 1.0 to 1.5).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.mend = {percent}      the ally (or you) with the lowest health within 5 sqm is healed `percent`% of the damage dealt
--   glyph.twin = {mult, delay}  a second hymn on the same enemy `delay` ms later, for `mult` of the damage
local config = {range = 4, damage = {1.0, 1.5}}

local function strike(cid, target, mult)
	if(not isCreature(cid) or not Archer.valid(cid, target)) then
		return false
	end

	local glyph = Bard.glyph(cid, "radiant hymn")
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_HOLY)
	local ok, dealt = Bard.hit(cid, target, config.damage[1], config.damage[2], COMBAT_HOLYDAMAGE, {mult = mult})
	if(ok and glyph and glyph.mend) then
		local lowest, ratio = nil, 2
		for _, tid in ipairs(Bard.allies(cid)) do
			local r = getCreatureHealth(tid) / math.max(1, getCreatureMaxHealth(tid))
			if(r < ratio) then
				lowest, ratio = tid, r
			end
		end

		if(lowest) then
			doCreatureAddHealth(lowest, math.max(1, math.floor(dealt * glyph.mend.percent / 100)))
			doSendMagicEffect(getCreaturePosition(lowest), CONST_ME_MAGIC_BLUE)
		end
	end

	if(ok) then
		Bard.strike(cid, "radiant hymn", {target})
	end

	return ok
end

local function twin(cid, target, mult)
	if(isCreature(cid) and isCreature(target)) then
		Bard.hit(cid, target, config.damage[1], config.damage[2], COMBAT_HOLYDAMAGE, {mult = mult})
	end
end

function onCastSpell(cid, var)
	local target = Bard.target(cid, config.range)
	if(not target) then
		return false
	end

	Bard.cast(cid, "radiant hymn") -- skill tree (data/lib/403-bard.lua)
	local glyph = Bard.glyph(cid, "radiant hymn")
	strike(cid, target, 1)
	if(glyph and glyph.twin) then
		addEvent(twin, glyph.twin.delay, cid, target, glyph.twin.mult)
	end

	Bard.remember(cid, function(mult) return strike(cid, target, mult) end)
	return true
end
