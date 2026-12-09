-- Dragon Knight: reacts to the damage he takes (statschange, registered on every player at login).
--  * fury: +1 for every hit taken;
--  * Dragon Scales: reflects 20% of the damage of an enemy as the element of the bond (fire burns, poison gives venom, death heals you 10% over 4s);
--  * Dragon Hide: stores 35% of the damage taken (the spell gives it back as a heal over time).
-- Never changes the damage itself (always returns true).
local busy = false

function onStatsChange(cid, attacker, type, combat, value, origin)
	if(busy or type ~= STATSCHANGE_HEALTHLOSS or value <= 0 or not isPlayer(cid) or not isDragonKnight(cid)) then
		return true
	end

	local data = DragonKnight.data[cid]
	if(not data) then
		return true
	end

	DragonKnight.addFury(cid, 1)

	if(data.hide and data.hide.ends > os.mtime() / 1000) then
		data.hide.stored = data.hide.stored + math.floor(value * data.hide.percent / 100)
	end

	if(attacker and attacker ~= 0 and attacker ~= cid and isCreature(attacker) and hasCreatureBuff(cid, "Dragon Scales")) then
		local bond = DragonKnight.bond(cid)
		local def = DragonKnight.bonds[bond]
		local glyph = DragonKnight.glyph(cid, "dragon scales")
		local reflected = math.max(1, math.floor(value * ((glyph and glyph.spiked and glyph.spiked.reflect) or 20) / 100))
		busy = true
		if(isMonster(attacker) and Archer.valid(cid, attacker)) then
			doTargetCombatHealth(cid, attacker, def.combat, -reflected, -reflected, def.effect)
			if(isCreature(attacker) and getCreatureHealth(attacker) > 0) then
				if(bond == "fire") then
					DragonKnight.burn(cid, attacker)
				elseif(bond == "poison") then
					DragonKnight.poison(cid, attacker, 1)
				end
			end
		end

		busy = false
		if(glyph and glyph.reflectHeal and isMonster(attacker)) then -- skill tree: you heal part of the reflected damage
			doCreatureAddHealth(cid, math.max(1, math.floor(reflected * glyph.reflectHeal / 100)))
		end

		if(bond == "death") then
			DragonKnight.heal(cid, "Dragon Scales", math.max(4, math.floor(value * 0.1)), 4, 1000)
		end
	end

	return true
end
