-- Opens the Global channel (id 10, data/XML/channels.xml) for the player at login. Only level 10+ can speak in it (level="10" of the channel).
-- Needs the Lua function doPlayerOpenChannel (src/luascript.cpp); without it (old executable) nothing happens.
GLOBAL_CHANNEL_ID = 10

local function openGlobalChannel(cid)
	if(isPlayer(cid)) then
		doPlayerOpenChannel(cid, GLOBAL_CHANNEL_ID)
	end
end

function onLogin(cid)
	if(doPlayerOpenChannel) then
		-- a little later: the client is still loading at the moment of the login
		addEvent(openGlobalChannel, 1000, cid)
	end

	return true
end
