-- Tame: tries to tame the target monster (range 6, +2 with Eagle Eye). It must be below 30% of its health: the chance is 30% at 30% of the health and goes up
-- to 100% near 0%. Not bosses, not summons, not a monster stronger than your level (MonsterLevels). The pet goes to the database (table player_pets);
-- the first one becomes your active pet, the others are changed by the pet keeper. A monster that breaks free keeps fighting.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.patient = {chance}   +`chance` points of chance
local config = {range = 6}

function onCastSpell(cid, var)
	local target = Hunter.target(cid, config.range)
	if(not target) then
		return false
	end

	Hunter.cast(cid, "tame") -- skill tree (data/lib/403-hunter.lua)
	local glyph = Hunter.glyph(cid, "tame")
	return HunterPets.tame(cid, target, (glyph and glyph.patient and glyph.patient.chance or 0) + ((glyph and glyph.tameBonus) or 0))
end
