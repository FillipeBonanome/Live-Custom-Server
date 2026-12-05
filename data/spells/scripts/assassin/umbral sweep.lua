-- Umbral Sweep: a burst of shadow all around you, same area as exori mas (death damage, power x 0.9 to 1.4).
-- Gives 1 Momentum.
local config = {damage = {0.9, 1.4}}

local combat = createCombatObject()
setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_DEATHDAMAGE)
setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_NONE)

-- same area as Groundshaker (exori mas): a circle of radius 3 around the caster
setCombatArea(combat, createCombatArea(AREA_CIRCLE3X3))

-- each combat registers its own copy of the callback (the server forgets a global function once it is registered)
Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, function(cid, level, maglevel)
	local min, max = Assassin.values(cid, config.damage[1], config.damage[2])
	return -min, -max
end)

function onCastSpell(cid, var)
	local result = doCombat(cid, combat, var)
	Assassin.fx("assassin_umbra", cid, {})
	Assassin.momentum(cid)
	return result
end
