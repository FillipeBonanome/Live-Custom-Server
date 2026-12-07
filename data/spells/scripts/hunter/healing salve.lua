-- Healing Salve: a herbal salve for yourself. Heals level/5 + power x 1.6 to 2.2 (power = distance skill + attack of the weapon). Costs more mana than Field
-- Dressing; cooldown of 1 s.
local config = {heal = {1.6, 2.2}}

function onCastSpell(cid, var)
	local min, max = Hunter.values(cid, config.heal[1], config.heal[2], true)
	doCreatureAddHealth(cid, math.max(1, math.random(math.min(min, max), math.max(min, max))))
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_HEARTS)
	return true
end
