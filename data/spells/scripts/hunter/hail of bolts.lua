-- Hail of Bolts: bolts fall on the target and the 2 sqm around it (range 6), power x 1.2 to 1.8 each. Spends all your Focus: +10% damage per point.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide    = {radius}        the area has `radius` sqm
--   glyph.barrage = {hits, mult}    `hits` waves (0.4 s apart), each one `mult` of the damage
local config = {range = 6, radius = 2, damage = {1.2, 1.8}}

function onCastSpell(cid, var)
	local target = Hunter.target(cid, config.range)
	if(not target) then
		return false
	end

	local glyph = Hunter.glyph(cid, "hail of bolts")
	local pos = getCreaturePosition(target)
	local radius = glyph and glyph.wide and glyph.wide.radius or config.radius
	local mult = Hunter.focusMult(Hunter.spendFocus(cid))
	local hits = glyph and glyph.barrage and glyph.barrage.hits or 1
	local wave = glyph and glyph.barrage and glyph.barrage.mult or 1
	for i = 1, hits do
		local function strike()
			if(not isPlayer(cid)) then
				return
			end

			for _, tid in ipairs(Archer.enemies(cid, pos, radius)) do
				Hunter.hit(cid, tid, config.damage[1], config.damage[2], {ani = CONST_ANI_BOLT, mult = mult * wave, effect = CONST_ME_HITAREA})
			end

			doSendMagicEffect(pos, CONST_ME_EXPLOSIONAREA)
		end

		if(i == 1) then
			strike()
		else
			addEvent(strike, (i - 1) * 400)
		end
	end

	return true
end
