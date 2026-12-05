-- Divine Healing: heals the Paladin. The power comes from the weapon (skill + attack), +10% per Fervor stack spent, +15% in the Guardian stance.
-- With the Aspect of Mercy the party members within 3 sqm are healed for 40% of the value (a light group heal: the Cleric is the healer).
local combat = createCombatObject()
setCombatParam(combat, COMBAT_PARAM_TYPE, COMBAT_HEALING)
setCombatParam(combat, COMBAT_PARAM_EFFECT, CONST_ME_MAGIC_BLUE)
setCombatParam(combat, COMBAT_PARAM_AGGRESSIVE, false)
setCombatParam(combat, COMBAT_PARAM_DISPEL, CONDITION_PARALYZE)

local KEY = "healing/divine healing"
local boost = {}

Glyphs.setCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, function(cid, level, magic)
	local power, mult = Paladin.power(cid), (boost[cid] or 1) * Paladin.healMultiplier(cid)
	return (level / 5 + power * 3.0) * mult, (level / 5 + power * 4.2) * mult
end)

function onCastSpell(cid, var)
	boost[cid] = Paladin.fervorMultiplier(Paladin.consume(cid), 0.1)
	local ret = doCombat(cid, combat, var)
	if(ret and Paladin.aspect(cid) == "mercy") then
		local others = {}
		for _, tid in ipairs(Paladin.allies(cid, getCreaturePosition(cid), 3)) do
			if(tid ~= cid) then
				table.insert(others, tid)
			end
		end

		if(#others > 0) then
			local level, power, mult = getPlayerLevel(cid), Paladin.power(cid), boost[cid] * Paladin.healMultiplier(cid) * 0.4
			local min = SpellBalance.scale(cid, KEY, (level / 5 + power * 3.0) * mult, "healing")
			local max = SpellBalance.scale(cid, KEY, (level / 5 + power * 4.2) * mult, "healing")
			Paladin.heal(cid, others, min, max)
		end
	end

	boost[cid] = nil
	return ret
end
