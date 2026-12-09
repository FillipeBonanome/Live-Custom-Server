-- Dragon Hide: for 8s 35% of all the damage you take is stored (data/creaturescripts/scripts/dragonstats.lua); when it ends the stored damage comes back
-- to you as a heal over time (8 ticks of 1s). Not instant: the damage still hurts first.
-- fire: 30% of the stored damage explodes around you at the end | ice: +10% resistance to every element while it lasts (buff "Dragon Hide", subId 9105)
-- poison: the heal cleans the harmful conditions | death: the heal is 20% bigger.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.thick = {stored}   stores `stored`% of the damage taken
--   glyph.quick = {ticks}    the stored damage comes back in `ticks` ticks of 1s
local config = {duration = 8000, stored = 35, ticks = 8, interval = 1000, explosion = 0.3, iceGuard = 10, deathBonus = 1.2}

function onCastSpell(cid, var)
	local data = DragonKnight.data[cid]
	if(not data) then
		DragonKnight.think(cid)
		data = DragonKnight.data[cid]
	end

	DragonKnight.cast(cid, "dragon hide") -- skill tree (data/lib/403-dragonknight.lua)
	local bond = DragonKnight.bond(cid)
	local glyph = DragonKnight.glyph(cid, "dragon hide")
	local duration = DragonKnight.duration(cid, config.duration) -- lengthen
	local healing = DragonKnight.healing(cid) -- the heal runs in an addEvent, so the multiplier of the nodes is taken now
	local ticks = (glyph and glyph.quick and glyph.quick.ticks) or config.ticks
	data.hide = {stored = 0, ends = os.mtime() / 1000 + duration / 1000, percent = (glyph and glyph.thick and glyph.thick.stored) or config.stored}
	local token = data.hide
	doSendMagicEffect(getCreaturePosition(cid), DragonKnight.def(cid).big)

	if(bond == "ice") then
		Glyphs.statBuff(cid, {
			name = "Dragon Hide", duration = duration, subId = 9105, effect = CONST_ME_ICEAREA,
			description = config.iceGuard .. "% less damage from every element; 35% of the damage you take comes back as a heal.",
			params = Glyphs.absorbAll(config.iceGuard)
		})
	end

	addEvent(function(id)
		if(not isCreature(id) or getCreatureHealth(id) <= 0) then
			return
		end

		local d = DragonKnight.data[id]
		if(not d or d.hide ~= token) then
			return
		end

		d.hide = nil
		local stored = token.stored * healing
		if(stored <= 0) then
			return
		end

		if(bond == "death") then
			stored = stored * config.deathBonus
		end

		local onTick
		if(bond == "poison") then
			onTick = function(pid) Glyphs.cleanse(pid) end
		elseif(bond == "fire") then
			local pos = getCreaturePosition(id)
			doSendMagicEffect(pos, CONST_ME_FIREATTACK)
			local damage = math.max(1, math.floor(stored * config.explosion))
			for _, tid in ipairs(DragonKnight.enemies(id, pos, 1)) do
				doTargetCombatHealth(id, tid, COMBAT_FIREDAMAGE, -damage, -damage, CONST_ME_HITBYFIRE)
			end
		end

		DragonKnight.heal(id, "Dragon Hide", stored, ticks, config.interval, onTick)
	end, duration, cid)

	return true
end
