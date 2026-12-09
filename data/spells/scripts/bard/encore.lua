-- Encore: you repeat your last single-target verse (Discordant Note, Radiant Hymn, Dirge or Soothing Verse, up to 20 seconds ago) at 60% of the effect, with no cost in Combo or Tempo.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.strong = {mult}            the repeat has `mult` of the effect (instead of 60%)
--   glyph.double = {mult, delay}     the verse is repeated twice, the second `delay` ms later, each with `mult` of the effect
local config = {mult = 0.6}

local function again(cid, mult)
	if(isCreature(cid)) then
		Bard.replay(cid, mult)
	end
end

function onCastSpell(cid, var)
	if(not Bard.hasReplay(cid)) then
		return Bard.cancel(cid, "You have no verse to repeat.")
	end

	Bard.cast(cid, "encore") -- skill tree (data/lib/403-bard.lua)
	local glyph = Bard.glyph(cid, "encore")
	local mult = config.mult
	if(glyph and glyph.strong) then
		mult = glyph.strong.mult
	elseif(glyph and glyph.double) then
		mult = glyph.double.mult
	end

	mult = mult * (1 + ((glyph and glyph.replayPlus) or 0) / 100) -- node: a stronger repeat
	Bard.replay(cid, mult)

	if(glyph and glyph.double) then
		addEvent(again, glyph.double.delay, cid, mult)
	end

	return true
end
