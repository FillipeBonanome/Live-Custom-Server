-- Basic attack of a Hunter pet (monster script of every "<Name> Pet" in data/monster/Hunter Pets/): the damage comes from the owner (HunterPets.bite in
-- data/lib/389-hunter-pets.lua): his level, his distance power and the level of the pet. A pet that was told to heel does not bite.
local combat = createCombatObject() -- monster scripts need a combat object

function onCastSpell(cid, var)
	local owner = getCreatureMaster(cid)
	local target = getCreatureTarget(cid)
	if(not owner or owner == cid or not isPlayer(owner) or target == 0 or not isCreature(target)) then
		return false
	end

	return HunterPets.bite(owner, cid, target)
end
