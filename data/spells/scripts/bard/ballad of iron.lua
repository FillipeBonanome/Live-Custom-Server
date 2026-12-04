-- Ballad of Iron: a song. Casting it starts the song, casting it again stops it. You and the allies within 5 sqm take 10% less damage from every element, and the enemies get a weak pulse of physical damage every 2 seconds.
-- It costs mana every second, gives 1 point of Tempo per second and only one song plays at a time (the Maestro keeps two). See !buffs.
function onCastSpell(cid, var)
	Bard.toggle(cid, "ballad")
	return true
end
