local firstItems = {}
firstItems[0] =
{
2173,
2511,
3965,
2124,
2460,
2478,
2643
}
firstItems[1] =
{
2173,
2511,
2190,
2124,
2460,
2478,
2643
}
firstItems[2] =
{
2173,
2511,
2182,
2124,
2460,
2478,
2643
}
-- Paladin: sword and brass shield (fights with any weapon; the sword + shield start in the Guardian stance, see doc/sistemas/56-paladin.md)
firstItems[3] =
{
2173,
2511,
2376,
2124,
2460,
2478,
2643
}
firstItems[4] =
{
2173,
2511,
2428,
2124,
2460,
2478,
2643,
2394,
}

-- Cleric: wand of vortex
firstItems[9] =
{
2173,
2511,
2190,
2124,
2460,
2478,
2643
}
-- Necromancer: wand of vortex
firstItems[11] =
{
2173,
2511,
2190,
2124,
2460,
2478,
2643
}
-- Assassin: two poison daggers (dual wield)
firstItems[13] =
{
2173,
2511,
2411,
2411,
2124,
2460,
2478,
2643
}
-- Berserker: orcish axe
firstItems[15] =
{
2173,
2511,
2428,
2124,
2460,
2478,
2643,
2394
}
-- Archer: bow + arrows
firstItems[17] =
{
2173,
2511,
2456,
2124,
2460,
2478,
2643
}
-- Geomancer: morning star (clubs only)
firstItems[19] =
{
2173,
2511,
2394,
2124,
2460,
2478,
2643
}

-- Dragon Knight: sword and shield
firstItems[23] =
{
2173,
2511,
2376,
2124,
2460,
2478,
2643
}

-- Hydromancer: wand of vortex
firstItems[25] =
{
2173,
2511,
2190,
2124,
2460,
2478,
2643
}

-- Monk: bare hands (fists only, no weapon, no shield)
firstItems[27] =
{
2173,
2124,
2460,
2478,
2643
}

-- Bard: lyre (an instrument is a wand for him)
firstItems[29] =
{
2173,
2511,
2071,
2124,
2460,
2478,
2643
}

-- Spiritblade: sword and shield
firstItems[31] =
{
2173,
2511,
2376,
2124,
2460,
2478,
2643
}

-- Hunter: the same as the archer (bow and arrows)
firstItems[33] = firstItems[17]

-- promoted vocations use the list of their base vocation (and unknown ones fall back to none)
local function getFirstItems(cid)
local voc = getPlayerVocation(cid)
if firstItems[voc] then
return firstItems[voc]
end
local info = getVocationInfo(voc)
local base = info and info.fromVocation
return firstItems[base or 0] or firstItems[0]
end

function onLogin(cid)
if getPlayerStorageValue(cid, 30001) == -1 then
local items = getFirstItems(cid)
for i = 1, table.maxn(items) do
doPlayerAddItem(cid, items[i], 1)
end
if items == firstItems[17] then
for _ = 1, 3 do -- 300 arrows (stack max is 100)
doPlayerAddItem(cid, 2544, 100)
end
end
if getPlayerSex(cid) == 0 then
doPlayerAddItem(cid, 2465, 1)
else
doPlayerAddItem(cid, 2465, 1)
end
local bag = doPlayerAddItem(cid, 11235, 1)
doAddContainerItem(bag, 2152, 2) -- 200gp
doAddContainerItem(bag, 2554, 1)
doAddContainerItem(bag, 2120, 1)
doAddContainerItem(bag, 7618, 1)
doAddContainerItem(bag, 2383, 1)
doAddContainerItem(bag, 2789, 20) -- 20 brown mushrooms (food)
setPlayerStorageValue(cid, 30001, 1)
end
return TRUE
end