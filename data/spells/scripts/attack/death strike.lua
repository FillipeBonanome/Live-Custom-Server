-- Death Strike: uses the Strike engine (data/lib/403-strike.lua). The fields of the glyphs and of the spell tree nodes
-- (data/lib/403-strikes-trees.lua) are explained there.
local strike = Strike.new({
	key = "attack/death strike", element = COMBAT_DEATHDAMAGE, effect = CONST_ME_MORTAREA, animation = CONST_ANI_SUDDENDEATH,
	dotField = "curse", dotType = CONDITION_CURSED, afflicted = CONDITION_CURSED, resistEffect = CONST_ME_SMALLCLOUDS
})

function onCastSpell(cid, var)
	-- not "return strike.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = strike.cast(cid, var)
	return ret
end
