-- Keeps the Fervor, Style and Aspect buffs of the Paladin and the Royal Paladin in place once a second. See data/lib/384-paladin.lua.
function onThink(interval, lastExecution)
	for _, pid in ipairs(getPlayersOnline()) do
		if(isPaladin(pid)) then
			Paladin.refresh(pid)
		end
	end

	return true
end
