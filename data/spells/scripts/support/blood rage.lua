-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.melee = 150                          the melee bonus of the rage (135 = +35%, the normal one)
--   glyph.regen = {percent, ticks, interval}   the caster recovers `percent`% of its maximum health every `interval` ms
--   glyph.leech = 5                            life leech (% of the damage dealt that comes back as health) while the rage lasts
local KEY = "support/blood rage"

local function build(melee, leech)
	local combat = createCombatObject()
	setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_MAGIC_BLUE)
	setCombatParam(combat, COMBAT_PARAM_AGGRESSIVE, false)

	local condition = createConditionObject(CONDITION_ATTRIBUTES)
	setConditionParam(condition, CONDITION_PARAM_TICKS, 10000)
	setConditionParam(condition, CONDITION_PARAM_SKILL_MELEEPERCENT, melee)
	setConditionParam(condition, CONDITION_PARAM_SKILL_SHIELDPERCENT, -100)
	if(leech) then
		setConditionParam(condition, CONDITION_PARAM_LIFELEECH, leech)
	end

	setConditionParam(condition, CONDITION_PARAM_BUFF, true)
	setCombatCondition(combat, condition)
	return combat
end

local combat = build(135)
-- the melee bonus (glyph A) and the leech (glyph B) are changed by the nodes of the tree: one combat for each value
local combats = {}
local function combatFor(melee, leech)
	local id = melee .. "/" .. (leech or 0)
	if(not combats[id]) then
		combats[id] = build(melee, leech)
	end

	return combats[id]
end

function onCastSpell(cid, var)
	local glyph = Glyphs.get(cid, KEY)
	if(not glyph) then
		return doCombat(cid, combat, var)
	end

	local used = combat
	if(glyph.melee) then
		used = combatFor(glyph.melee)
	elseif(glyph.leech) then
		used = combatFor(135, glyph.leech)
	end

	local ret = doCombat(cid, used, var)
	if(ret) then
		Knight.cast(cid, KEY)
	end

	if(ret and glyph.regen) then
		Glyphs.regen(cid, glyph.regen.percent, glyph.regen.ticks, glyph.regen.interval)
	end

	return ret
end
