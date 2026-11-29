-- Shadow Sprint: the assassin runs for 8s: +30% movement speed (haste), +10% dodge and +5 fist skill (buff "Shadow Sprint").
-- Casting it again while it lasts renews the haste and the buff.
local config = {duration = 8000}

function onCastSpell(cid, var)
	-- the haste is replaced (not skipped) when the player already has one, so the spell always works
	doRemoveCondition(cid, CONDITION_HASTE)
	local haste = createConditionObject(CONDITION_HASTE)
	setConditionParam(haste, CONDITION_PARAM_TICKS, config.duration)
	setConditionFormula(haste, 0.3, -24, 0.3, -24)
	doAddCondition(cid, haste)

	Assassin.addBuff(cid, "shadow_sprint")
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return true
end
