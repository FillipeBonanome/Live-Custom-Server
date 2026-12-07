-- Pet: Heel: your pet stops attacking and stays by your side (its bite is off) until you tell it to attack again.
function onCastSpell(cid, var)
	return HunterPets.heel(cid) == true
end
