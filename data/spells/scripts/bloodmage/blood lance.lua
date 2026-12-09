-- Blood Lance (exori kor sang): lance of blood in a line of 5 sqm (power x 0.9 to 1.5) that goes through everybody. Targets that are bleeding take +15% damage.
-- Costs 7% of the max health (healthpercent in spells.xml). Direction spell: the line turns with where you look.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.long = true            the lance is 7 sqm long                                                       (reach)
--   glyph.siphon = {percent, targets}   you heal `percent`% of your max health for each enemy hit (up to `targets`)   (sustain)
local config = {damage = {0.9, 1.5}, bleedBonus = 0.15}

local hitsOfCast = {} -- caster -> list of the enemies hit, filled by the target callback during doCombat

local function build(area, diagonal)
	local combat = createCombatObject()
	setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_PHYSICALDAMAGE)
	setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_DRAWBLOOD)
	setCombatArea(combat, createCombatArea(area, diagonal))
	Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, function(cid, level, maglevel)
		local min, max = BloodMage.values(cid, config.damage[1], config.damage[2], nil, true) -- the glyph and the nodes are applied by SpellBalance (setCombatCallback)
		return -min, -max
	end)
	Glyphs.setCallback(combat, CALLBACK_PARAM_TARGETCREATURE, function(cid, target)
		if(hitsOfCast[cid] and Glyphs.isEnemy(cid, target)) then
			table.insert(hitsOfCast[cid], target)
		end

		return true
	end)
	return combat
end

local combat = build(AREA_BEAM5, AREADIAGONAL_BEAM5)
local combatLong = build(AREA_BEAM7, AREADIAGONAL_BEAM7)

function onCastSpell(cid, var)
	BloodMage.cast(cid, "blood lance") -- skill tree (data/lib/403-bloodmage.lua)
	local glyph = BloodMage.glyph(cid, "blood lance")
	hitsOfCast[cid] = {}
	local ret = doCombat(cid, (glyph and glyph.long) and combatLong or combat, var)
	local hits = hitsOfCast[cid]
	hitsOfCast[cid] = nil
	if(not ret) then
		return false
	end

	for _, target in ipairs(hits) do
		if(BloodMage.bleedStacks(target) > 0) then
			BloodMage.hit(cid, target, config.damage[1], config.damage[2], CONST_ME_NONE, config.bleedBonus)
		end
	end

	if(glyph and glyph.siphon and #hits > 0) then
		BloodMage.heal(cid, glyph.siphon.percent * math.min(#hits, glyph.siphon.targets))
	end

	BloodMage.strike(cid, "blood lance", hits)
	return true
end
