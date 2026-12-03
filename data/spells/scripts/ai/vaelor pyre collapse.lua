-- Vaelor Pyre Collapse: the mechanic is defined in data/lib/412-dungeon-bosses.lua (library in data/lib/394-boss-spells.lua)
function onCastSpell(cid, var)
	return BossSpell.cast(cid, "Vaelor Pyre Collapse")
end
