-- Discordant Note: a hard note at one enemy up to 4 sqm away, physical damage (level/5 + magic level x 0.9 to 1.3). The main (spam) verse of the Bard.
-- With a song playing it gives 1 extra point of Tempo.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.pierce = {chance, mult}   chance (%) that the note also hits another enemy within 2 sqm of the target, for `mult` of the damage
--   glyph.tempo  = {points}         points of Tempo given by the note (instead of 1)
local config = {range = 4, damage = {0.9, 1.3}}

local function strike(cid, target, mult)
	if(not isCreature(cid) or not Archer.valid(cid, target)) then
		return false
	end

	local glyph = Bard.glyph(cid, "discordant note")
	local hit = {target}
	doSendDistanceShoot(getCreaturePosition(cid), getCreaturePosition(target), CONST_ANI_SMALLSTONE)
	local ok = Bard.hit(cid, target, config.damage[1], config.damage[2], COMBAT_PHYSICALDAMAGE, {mult = mult})
	if(ok and glyph and glyph.pierce and math.random(100) <= glyph.pierce.chance) then
		for _, tid in ipairs(Bard.enemies(cid, getCreaturePosition(target), 2)) do
			if(tid ~= target) then
				Bard.hit(cid, tid, config.damage[1], config.damage[2], COMBAT_PHYSICALDAMAGE, {mult = mult * glyph.pierce.mult})
				table.insert(hit, tid)
				break
			end
		end
	end

	if(ok) then
		Bard.strike(cid, "discordant note", hit)
	end

	return ok
end

function onCastSpell(cid, var)
	local target = Bard.target(cid, config.range)
	if(not target) then
		return false
	end

	Bard.cast(cid, "discordant note") -- skill tree (data/lib/403-bard.lua)
	local glyph = Bard.glyph(cid, "discordant note")
	strike(cid, target, 1)
	if(#Bard.songs(cid) > 0) then
		Bard.setTempo(cid, Bard.tempo(cid) + ((glyph and glyph.tempo) and glyph.tempo.points or 1))
	end

	Bard.remember(cid, function(mult) return strike(cid, target, mult) end)
	return true
end
