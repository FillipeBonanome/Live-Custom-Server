-- Plays the songs of the Bard and the Maestro once a second: mana cost, Tempo, buffs for the party and pulses of damage on the enemies.
-- See data/lib/386-bard.lua.
function onThink(interval, lastExecution)
	local list = {}
	for cid in pairs(Bard.state) do
		table.insert(list, cid)
	end

	for _, cid in ipairs(list) do
		Bard.tick(cid)
	end

	return true
end
