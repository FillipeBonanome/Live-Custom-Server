-- Rage of the Skies: uses the area engine (data/lib/403-wave.lua). Glyph A (rain of lightning), glyph B (buff) and the spell tree nodes
-- (data/lib/403-wave-trees.lua) are explained there. glyph.buff = {duration, critical, dodge, amp, haste, regen} after the blast the
-- caster gets the "Storm Rage" buff (!buffs); regen = {percent} also heals that % of the maximum health every second.
local BUFF_SUBID = 8801

local function giveBuff(cid, config)
	addCreatureBuff(cid, {
		name = "Storm Rage", category = "Storm Rage", duration = config.duration,
		description = "+" .. config.critical .. "% critical chance, +" .. config.dodge .. "% dodge, +" .. config.amp
			.. "% energy damage and a lot more speed." .. (config.regen and (" Recovers " .. config.regen.percent .. "% health per second.") or ""),
		onActivate = function(id)
			local condition = createConditionObject(CONDITION_ATTRIBUTES, config.duration, true, BUFF_SUBID)
			setConditionParam(condition, CONDITION_PARAM_CRITICALCHANCE, config.critical)
			setConditionParam(condition, CONDITION_PARAM_DODGE, config.dodge)
			setConditionParam(condition, CONDITION_PARAM_ELEMENTAL_AMP_ENERGY, config.amp)
			doAddCondition(id, condition)

			-- the speed bonus is a normal haste (a longer haste that is already running is not replaced by the engine)
			local haste = createConditionObject(CONDITION_HASTE)
			setConditionParam(haste, CONDITION_PARAM_TICKS, config.duration)
			setConditionFormula(haste, config.haste, -56, config.haste, -56)
			doAddCondition(id, haste)
			doSendMagicEffect(getCreaturePosition(id), CONST_ME_ENERGYAREA)

			if(config.regen) then
				Glyphs.regen(id, config.regen.percent, math.floor(config.duration / 1000), 1000)
			end
		end,
		onRemove = function(id)
			if(isCreature(id)) then
				doRemoveCondition(id, CONDITION_ATTRIBUTES, BUFF_SUBID)
			end
		end
	})
end

local spell = AreaSpell.new({
	key = "attack/rage of the skies", element = COMBAT_ENERGYDAMAGE, effect = CONST_ME_BIGCLOUDS,
	formula = {minl = 5, maxl = 5, minm = 5, maxm = 12},
	areas = {default = {AREA_CROSS6X6}},
	dotField = "dot", dotType = CONDITION_ENERGY, afflicted = CONDITION_ENERGY, buff = giveBuff
})

function onCastSpell(cid, var)
	-- not "return spell.cast(...)": a tail call hides this script from SpellBalance, which finds the spell by walking the stack
	local ret = spell.cast(cid, var)
	return ret
end
