-- Wyrmfang Finisher: spends 50 fury for a crushing blow on an adjacent target, power x 3.0 to 4.2 (x1.5 if the target has 3 or more statuses).
-- fire: explosion 3x3 (60% on the others) | ice: freezes 2s | poison: 5 stacks of venom | death: heals 25% of the damage.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.heart    = {damage}   `damage` times the damage
--   glyph.soulfang = {cost}     the fury cost is `cost`
local config = {cost = 50, damage = {3.0, 4.2}, statusBonus = 1.5, statusNeeded = 3, explosion = {1.8, 2.5}, freeze = 2000, stacks = 5, leech = 25}

function onCastSpell(cid, var)
	local target = DragonKnight.target(cid, 1)
	if(not target) then
		return false
	end

	local glyph = DragonKnight.glyph(cid, "wyrmfang finisher")
	local cost = (glyph and glyph.soulfang and glyph.soulfang.cost) or config.cost
	if(DragonKnight.fury(cid) < cost) then
		return DragonKnight.cancel(cid, "You need " .. cost .. " fury.")
	end

	DragonKnight.select(cid, "wyrmfang finisher") -- skill tree: the nodes of damage count in the blow (the effects of the cast come after it)
	local bond = DragonKnight.bond(cid)
	local multiplier = (DragonKnight.statusCount(target) >= config.statusNeeded and config.statusBonus or 1) * ((glyph and glyph.heart and glyph.heart.damage) or 1)
	local pos = getCreaturePosition(target)
	if(not DragonKnight.hit(cid, target, config.damage[1], config.damage[2], {mult = multiplier, noFury = true, leech = bond == "death" and config.leech or nil})) then
		return false
	end

	DragonKnight.spendFury(cid, cost)
	DragonKnight.cast(cid, "wyrmfang finisher")
	doSendMagicEffect(pos, DragonKnight.def(cid).big)
	if(isCreature(target) and getCreatureHealth(target) > 0) then
		if(bond == "ice") then
			Archer.freeze(target, config.freeze)
		elseif(bond == "poison") then
			DragonKnight.poison(cid, target, config.stacks)
		end
	end

	if(bond == "fire") then
		for _, tid in ipairs(DragonKnight.enemies(cid, pos, 1)) do
			if(tid ~= target) then
				DragonKnight.hit(cid, tid, config.explosion[1], config.explosion[2], {plain = true, noFury = true})
			end
		end
	end

	DragonKnight.strike(cid, "wyrmfang finisher", {target})
	return true
end
