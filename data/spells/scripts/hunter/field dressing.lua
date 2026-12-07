-- Field Dressing: a quick bandage for yourself. Heals level/5 + power x 0.9 to 1.3 (power = distance skill + attack of the weapon; the Hunter heals less than the
-- Archer on purpose). Cooldown of 1 s. Ids 406 (this one) and 407 (Healing Salve, the stronger one).
local config = {heal = {0.9, 1.3}}

function onCastSpell(cid, var)
	local min, max = Hunter.values(cid, config.heal[1], config.heal[2], true)
	doCreatureAddHealth(cid, math.max(1, math.random(math.min(min, max), math.max(min, max))))
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	return true
end
