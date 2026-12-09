-- Dragon Scales (needs a shield): for 10s +15% physical resistance and 20% of the damage you take from enemies is reflected as the element of the bond
-- (data/creaturescripts/scripts/dragonstats.lua).
-- fire: the reflection burns | ice: -15% damage from every element | poison: the reflection gives stacks of venom
-- death: you heal 10% of the damage you take (over 4s).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.spiked   = {reflect}    the reflected damage is `reflect`% (read by data/creaturescripts/scripts/dragonstats.lua)
--   glyph.enduring = {duration}   the scales last `duration` ms
local config = {duration = 10000, physical = 15, iceGuard = 15}

function onCastSpell(cid, var)
	if(not DragonKnight.hasShield(cid)) then
		return DragonKnight.cancel(cid, "You need a shield.")
	end

	DragonKnight.cast(cid, "dragon scales") -- skill tree (data/lib/403-dragonknight.lua)
	local bond = DragonKnight.bond(cid)
	local glyph = DragonKnight.glyph(cid, "dragon scales")
	local duration = DragonKnight.duration(cid, (glyph and glyph.enduring and glyph.enduring.duration) or config.duration) -- lengthen
	local guard = (glyph and glyph.scaleGuard) or 0 -- node: more physical resistance
	local params = {[CONDITION_PARAM_ABSORB_PHYSICAL] = config.physical + guard}
	if(bond == "ice") then
		params = Glyphs.absorbAll(config.iceGuard)
		params[CONDITION_PARAM_ABSORB_PHYSICAL] = config.physical + config.iceGuard + guard
	end

	Glyphs.statBuff(cid, {
		name = "Dragon Scales", duration = duration, subId = 9103, effect = DragonKnight.def(cid).big,
		description = "+" .. config.physical .. "% physical resistance and 20% of the damage you take is reflected as " .. bond .. ".",
		params = params
	})
	return true
end
