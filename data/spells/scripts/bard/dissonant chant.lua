-- Dissonant Chant: a song. Casting it starts the song, casting it again stops it. The enemies within 5 sqm are slower and take 10% more damage, and get a pulse of death damage every 2 seconds.
-- It costs mana every second, gives 1 point of Tempo per second and only one song plays at a time (the Maestro keeps two). See !buffs.
function onCastSpell(cid, var)
	Bard.toggle(cid, "chant")
	return true
end
