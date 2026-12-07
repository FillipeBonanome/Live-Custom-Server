-- Pet: Attack: your pet attacks the marked prey, or your target (or the nearest enemy), and stops heeling.
function onCastSpell(cid, var)
	return HunterPets.attack(cid) == true
end
