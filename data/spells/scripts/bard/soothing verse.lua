-- Soothing Verse: a gentle verse that heals your ally target (party member, up to 5 sqm) or yourself (level/5 + magic level x 1.2 to 1.8).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.lifeline = {percent, heal}   `heal` times the heal on a target below `percent`% health
--   glyph.shared   = {self}            when you heal an ally you also heal yourself for `self` of the heal
local config = {range = 5, heal = {1.2, 1.8}}

local function verse(cid, tid, mult)
	if(not isCreature(cid) or not isCreature(tid) or getCreatureHealth(tid) <= 0) then
		return false
	end

	local glyph = Bard.glyph(cid, "soothing verse")
	local boost = mult
	if(glyph and glyph.lifeline and getCreatureHealth(tid) < getCreatureMaxHealth(tid) * glyph.lifeline.percent / 100) then
		boost = boost * glyph.lifeline.heal
	end

	local amount = Bard.heal(cid, tid, config.heal[1], config.heal[2], boost)
	if(glyph and glyph.shared and tid ~= cid) then
		doCreatureAddHealth(cid, math.max(1, math.floor(amount * glyph.shared.self)))
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_BLUE)
	end

	return true
end

function onCastSpell(cid, var)
	local tid = Bard.healTarget(cid, config.range)
	Bard.cast(cid, "soothing verse") -- skill tree (data/lib/403-bard.lua)
	verse(cid, tid, 1)
	Bard.remember(cid, function(mult) return verse(cid, tid, mult) end)
	return true
end
