-- Terra Strike: uses the Strike engine (data/lib/403-strike.lua). The fields of the glyphs and of the spell tree nodes
-- (data/lib/403-strikes-trees.lua) are explained there.
local strike = Strike.new({
	key = "attack/terra strike", element = COMBAT_EARTHDAMAGE, effect = CONST_ME_CARNIPHILA, animation = CONST_ANI_EARTH,
	dotField = "poison", dotType = CONDITION_POISON, afflicted = CONDITION_POISON, resistEffect = CONST_ME_HITBYPOISON
})

function onCastSpell(cid, var)
	-- not "return strike.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = strike.cast(cid, var)
	return ret
end
