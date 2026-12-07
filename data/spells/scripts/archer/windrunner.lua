-- Windrunner: like Strong Haste (utani gran hur) for 20s, plus +10 fist skill (attack speed) through the "Windrunner" buff.
-- Casting it again while it lasts renews the haste and the buff.
function onCastSpell(cid, var)
	local duration = Archer.buffs.windrunner.duration
	-- the haste is replaced (not skipped) when the player already has one, so the spell always works
	doRemoveCondition(cid, CONDITION_HASTE)
	local haste = createConditionObject(CONDITION_HASTE)
	setConditionParam(haste, CONDITION_PARAM_TICKS, duration)
	setConditionFormula(haste, 0.7, -56, 0.7, -56)
	doAddCondition(cid, haste)

	Archer.addBuff(cid, "windrunner")
	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_POFF)
	return true
end
