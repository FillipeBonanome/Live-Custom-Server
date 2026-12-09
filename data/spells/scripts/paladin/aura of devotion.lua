-- Aura of Devotion: you and the party members within 4 sqm take 8% less damage from every element and deal +8% holy damage for 12s.
-- A light group buff (the Cleric is the group specialist).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.radius   = n    the aura reaches n sqm
--   glyph.critical = n    the allies in the aura also get +n% critical chance for the same time (buff "Vengeful Aura", subId 8860)
local KEY = "paladin/aura of devotion"

function onCastSpell(cid, var)
	local glyph = Glyphs.get(cid, KEY)
	local radius = glyph and glyph.radius or 4
	local duration = Paladin.duration(cid, KEY, Paladin.buffs.devotion.duration) -- the node of the tree makes the aura last longer
	for _, tid in ipairs(Paladin.allies(cid, getCreaturePosition(cid), radius)) do
		Paladin.addBuff(tid, "devotion", nil, duration)
		doSendMagicEffect(getCreaturePosition(tid), CONST_ME_HOLYAREA)
		if(glyph and glyph.critical) then
			Glyphs.statBuff(tid, {
				name = "Vengeful Aura", duration = duration, subId = 8860, effect = CONST_ME_HOLYAREA,
				description = "+" .. glyph.critical .. "% critical chance.", params = {[CONDITION_PARAM_CRITICALCHANCE] = glyph.critical}
			})
		end
	end

	Paladin.cast(cid, KEY)
	return true
end
