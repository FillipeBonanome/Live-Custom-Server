-- Dragonrage: for 12s +20% damage of every element, +15 fist skill (attack speed), +15% of the bond as extra damage on basic attacks
-- and +50% fury gained.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.furious = {amplify}   the bonus damage is `amplify`%
--   glyph.burning = {fury}      the fury gained is multiplied by `fury` while it lasts (read by DragonKnight.addFury)
local config = {duration = 12000, amplify = 20, fist = 15, extra = 15}

function onCastSpell(cid, var)
	local def = DragonKnight.def(cid)
	local glyph = DragonKnight.glyph(cid, "dragonrage")
	local amplify = (glyph and glyph.furious and glyph.furious.amplify) or config.amplify
	local params = {
		[CONDITION_PARAM_ELEMENTAL_AMP_PHYSICAL] = amplify, [CONDITION_PARAM_ELEMENTAL_AMP_FIRE] = amplify,
		[CONDITION_PARAM_ELEMENTAL_AMP_EARTH] = amplify, [CONDITION_PARAM_ELEMENTAL_AMP_ICE] = amplify,
		[CONDITION_PARAM_ELEMENTAL_AMP_ENERGY] = amplify, [CONDITION_PARAM_ELEMENTAL_AMP_DEATH] = amplify,
		[CONDITION_PARAM_ELEMENTAL_AMP_HOLY] = amplify, [CONDITION_PARAM_SKILL_FIST] = config.fist
	}
	if(def.onhit) then
		params[def.onhit] = config.extra
	end

	Glyphs.statBuff(cid, {
		name = "Dragonrage", duration = config.duration, subId = 9104, effect = def.big,
		description = "+" .. amplify .. "% damage, faster attacks and +50% fury gained.",
		params = params
	})
	return true
end
