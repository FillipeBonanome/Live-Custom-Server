-- Wild Growth: a barrier of rush wood (item 1499, decays after 45 seconds).
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.thorns  = {ticks, interval}   the wild growth hurts the creatures around it (3x3) with earth damage: `ticks` pulses, one
--                                       every `interval` ms, while the item is there
--   glyph.lasting = true                the wild growth is renewed once before it decays, so it lasts about twice as long
local KEY = "support/wild growth rune"
local FIELD = 1499
local RENEW_AFTER = 40000 -- ms; the item decays at 45000

-- the damage of a pulse (the rune has no damage of its own): level / 5 + magic * 1 to level / 5 + magic * 2
local function values(cid)
	local level, magic = getPlayerLevel(cid), getPlayerMagLevel(cid)
	return level / 5 + magic * 1, level / 5 + magic * 2
end

local around = createCombatArea(AREA_SQUARE1X1)

local function thorn(cid, pos, left, interval)
	if(left <= 0 or not isCreature(cid) or getCreatureHealth(cid) <= 0 or getTileItemById(pos, FIELD).uid <= 0) then
		return
	end

	local min, max = values(cid)
	local glyph = Glyphs.get(cid, KEY)
	local enemies = (glyph and (glyph.thornSlow or glyph.thornHeal)) and Druid.enemiesAround(cid, pos, 1) or {}
	doAreaCombatHealth(cid, COMBAT_EARTHDAMAGE, pos, around, SpellBalance.scale(cid, KEY, -min), SpellBalance.scale(cid, KEY, -max),
		CONST_ME_SMALLPLANTS)

	-- tree: thornSlow = {percent, duration} slows the creatures it hurts; thornHeal = % of your health back per pulse that hurt somebody
	for _, tid in ipairs(enemies) do
		if(glyph.thornSlow) then
			Glyphs.paralyze(cid, tid, glyph.thornSlow.percent, glyph.thornSlow.duration)
		end
	end

	if(glyph and glyph.thornHeal and #enemies > 0) then
		doCreatureAddHealth(cid, math.max(1, math.floor(getCreatureMaxHealth(cid) * glyph.thornHeal / 100)))
		doSendMagicEffect(getCreaturePosition(cid), CONST_ME_MAGIC_GREEN)
	end

	addEvent(thorn, interval, cid, pos, left - 1, interval)
end

-- puts a new wild growth where the old one still is, which starts its decay again
local function renew(pos, left)
	local field = getTileItemById(pos, FIELD)
	if(field.uid > 0) then
		doRemoveItem(field.uid)
		doCreateItem(FIELD, 1, pos)
		doSendMagicEffect(pos, CONST_ME_SMALLPLANTS)
		if(left and left > 1) then -- tree: glyph.renews = more renewals
			addEvent(renew, RENEW_AFTER, pos, left - 1)
		end
	end
end

local combat = createCombatObject()
setCombatParam(combat, COMBAT_PARAM_DISTANCEEFFECT, CONST_ANI_EARTH)
setCombatParam(combat, COMBAT_PARAM_CREATEITEM, FIELD)

function onCastSpell(cid, var)
	local ret = doCombat(cid, combat, var)
	local glyph = Glyphs.get(cid, KEY)
	if(not ret or not glyph) then
		return ret
	end

	local target = Glyphs.aimed(var)
	local pos = target > 0 and getCreaturePosition(target) or variantToPosition(var)
	if(not pos or not pos.x or pos.x == 0) then
		return ret
	end

	pos = {x = pos.x, y = pos.y, z = pos.z}
	Druid.cast(cid, KEY) -- tree
	if(glyph.thorns) then
		addEvent(thorn, glyph.thorns.interval, cid, pos, glyph.thorns.ticks, glyph.thorns.interval)
	end

	if(glyph.lasting or glyph.renews) then
		addEvent(renew, RENEW_AFTER, pos, (glyph.lasting and 1 or 0) + (glyph.renews or 0))
	end

	return ret
end
