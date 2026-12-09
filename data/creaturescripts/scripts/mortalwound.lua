-- Mortal Wound (Berserker, data/lib/375-berserker.lua): while the creature is wounded it receives less healing.
-- The event only lets a script deny a change, not edit it, so the healing is denied and the reduced amount is given right away
-- (the change goes through this event again: `busy` lets it pass). Registered on the target by Berserker.wound.
local busy = false

function onStatsChange(cid, attacker, type, combat, value, origin)
	if(busy or type ~= STATSCHANGE_HEALTHGAIN or value <= 0) then
		return true
	end

	local percent = Berserker.woundPercent(cid)
	if(percent <= 0) then
		return true
	end

	local reduced = math.floor(value * (100 - percent) / 100)
	if(reduced > 0) then
		busy = true
		doCreatureAddHealth(cid, reduced)
		busy = false
	end

	doSendMagicEffect(getCreaturePosition(cid), CONST_ME_DRAWBLOOD)
	return false
end
