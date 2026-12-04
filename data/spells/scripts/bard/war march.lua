-- War March: a song. Casting it starts the song, casting it again stops it. Allies within 5 sqm get +10% damage and +5% critical chance, and the enemies get a pulse of physical damage every 2 seconds.
-- It costs mana every second, gives 1 point of Tempo per second and only one song plays at a time (the Maestro keeps two). See !buffs.
function onCastSpell(cid, var)
	Bard.toggle(cid, "war_march")
	return true
end
