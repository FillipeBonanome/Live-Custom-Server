-- Dragon Stance: you take the stance of the dragon. Only one stance at a time; casting another replaces it. See !buffs for what it does.
--   Tiger: +20% damage, your strikes push the enemy, the Combo lasts 3 s. Crane: -10% damage and 15% less damage from every element, the finishers give a shield.
--   Dragon: the finishers heal you, the Combo lasts 5 s.
function onCastSpell(cid, var)
	return Monk.setStance(cid, "dragon")
end
