-- Dragon Form: needs a draconic bond and 100 fury. You turn into the dragon of the bond (outfit by condition) while the fury lasts (it drains 5 per second,
-- about 20s). Cast it again to turn back. In the form: +25% damage as the element, +60% resistance to it, stronger spells (+1 stack of every status),
-- heals over time +50%, the enemies next to you take elemental damage every second, and the exclusive spells Wing Gust and Draconic Cataclysm.
-- When it ends: 10s of exhaustion (-15% speed, no fury).
function onCastSpell(cid, var)
	if(DragonKnight.inForm(cid)) then
		DragonKnight.endForm(cid)
		return true
	end

	return DragonKnight.transform(cid)
end
