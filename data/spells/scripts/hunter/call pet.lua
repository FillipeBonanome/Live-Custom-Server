-- Call Pet: summons your active pet next to you; if it is far from you it comes to your side; if it is next to you it is sent away (and saved).
function onCastSpell(cid, var)
	return HunterPets.call(cid) == true
end
