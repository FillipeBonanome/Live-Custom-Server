-- Roar: provokes every monster in 5x5 around you (they turn on you) and each one gives you fury (+3). Doesn't hurt anyone.
-- fire: they take 15% more damage for 5s | ice: they are slowed by 30% for 4s | poison: they take 15% more damage for 5s
-- death: decay on all and they take 10% more damage for 5s.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.tyrant = {radius}              the roar reaches `radius` sqm around you
--   glyph.cry    = {percent, duration}   you deal `percent`% more damage for `duration` ms (buff "Battle Cry", subId 9110)
local config = {radius = 2, fury = 3, weaken = {fire = 15, poison = 15, death = 10}, weakenTime = 5000, slow = 0.3, slowTime = 4000}

function onCastSpell(cid, var)
	local from = getCreaturePosition(cid)
	local bond = DragonKnight.bond(cid)
	local def = DragonKnight.def(cid)
	DragonKnight.select(cid, "roar") -- skill tree (data/lib/403-dragonknight.lua)
	local glyph = DragonKnight.glyph(cid, "roar")
	local radius = (glyph and glyph.tyrant and glyph.tyrant.radius) or config.radius
	local count = 0
	local affected = {}
	for _, tid in ipairs(DragonKnight.enemies(cid, from, radius)) do
		if(isMonster(tid)) then
			count = count + 1
			table.insert(affected, tid)
			doChallengeCreature(cid, tid)
			doSendMagicEffect(getCreaturePosition(tid), def.effect)
			if(bond == "ice") then
				Glyphs.paralyze(cid, tid, config.slow, DragonKnight.duration(cid, config.slowTime))
			elseif(config.weaken[bond]) then
				DragonKnight.weaken(tid, config.weaken[bond], DragonKnight.duration(cid, config.weakenTime))
			end

			if(bond == "death") then
				DragonKnight.decay(cid, tid)
			end
		end
	end

	if(count == 0) then
		return DragonKnight.cancel(cid, "There is no monster around you.")
	end

	DragonKnight.cast(cid, "roar")
	doSendMagicEffect(from, def.big)
	if(glyph and glyph.cry) then
		local amp = glyph.cry.percent
		Glyphs.statBuff(cid, {
			name = "Battle Cry", duration = DragonKnight.duration(cid, glyph.cry.duration), subId = 9110, effect = CONST_ME_MAGIC_RED,
			description = "+" .. amp .. "% damage.",
			params = {
				[CONDITION_PARAM_ELEMENTAL_AMP_PHYSICAL] = amp, [CONDITION_PARAM_ELEMENTAL_AMP_FIRE] = amp, [CONDITION_PARAM_ELEMENTAL_AMP_EARTH] = amp,
				[CONDITION_PARAM_ELEMENTAL_AMP_ICE] = amp, [CONDITION_PARAM_ELEMENTAL_AMP_ENERGY] = amp, [CONDITION_PARAM_ELEMENTAL_AMP_DEATH] = amp,
				[CONDITION_PARAM_ELEMENTAL_AMP_HOLY] = amp
			}
		})
	end

	DragonKnight.addFury(cid, config.fury * count)
	DragonKnight.strike(cid, "roar", affected)
	return true
end
