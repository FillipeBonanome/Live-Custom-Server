-- Pet Skill 1: your pet uses ability number 1 of its archetype (beast, fire, ice, earth, energy, death, holy or winged; list in data/lib/389-hunter-pets.lua,
-- HunterPets.archetypes). Ability 1 is known from level 1, ability 2 from pet level 20 and ability 3 from pet level 40. The damage is yours: power x the
-- factors of the ability x the level of the pet. The pet must be in the field.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.power = {mult}      the ability is `mult` times stronger
--   glyph.echo  = {mult}      the ability is repeated 1.5 s later with `mult` of the strength
--   glyph.leech = {percent}   you recover `percent`% of the damage the ability does
function onCastSpell(cid, var)
	local glyph = Hunter.glyph(cid, "pet skill 1")
	local opts = {mult = glyph and glyph.power and glyph.power.mult or 1, leech = glyph and glyph.leech and glyph.leech.percent or 0}
	if(not HunterPets.cast(cid, 1, opts)) then
		return false
	end

	if(glyph and glyph.echo) then
		addEvent(function()
			if(isPlayer(cid) and HunterPets.petCid(cid)) then
				HunterPets.cast(cid, 1, {mult = glyph.echo.mult * opts.mult, leech = opts.leech})
			end
		end, 1500)
	end

	return true
end
