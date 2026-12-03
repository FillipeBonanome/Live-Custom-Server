-- Owner of the dungeons (see the header of data/lib/410-dungeons.lua): instances, monsters, requirements, boss, rewards, cleanup.
math.randomseed(os.time())

function onThink(interval, lastExecution)
	if(Dungeons.isEnabled()) then
		Dungeons.tick()
	end

	return true
end
