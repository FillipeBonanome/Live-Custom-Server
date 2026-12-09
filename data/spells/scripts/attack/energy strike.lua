-- Energy Strike: uses the Strike engine (data/lib/403-strike.lua). The fields of the glyphs and of the spell tree nodes
-- (data/lib/403-strikes-trees.lua) are explained there.
local strike = Strike.new({
	key = "attack/energy strike", element = COMBAT_ENERGYDAMAGE, effect = CONST_ME_ENERGYAREA, animation = CONST_ANI_ENERGY,
	dotField = "dot", dotType = CONDITION_ENERGY, afflicted = CONDITION_ENERGY
})

function onCastSpell(cid, var)
	-- not "return strike.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = strike.cast(cid, var)
	return ret
end
