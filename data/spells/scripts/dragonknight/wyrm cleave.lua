-- Wyrm Cleave: a sweeping blow on the 3 tiles in front of you, power x 0.8 to 1.2 on every enemy.
-- fire: burns all | ice: frost on all | poison: venom on all and one more stack on your target | death: decay on all.
-- Glyphs (data/lib/403-glyphs.lua):
--   glyph.wide = {radius}    the arc reaches `radius` sqm in front of you
--   glyph.rend = {stacks}    your target gets `stacks` extra stacks of the status of the bond
local config = {damage = {0.8, 1.2}}

function onCastSpell(cid, var)
	DragonKnight.cast(cid, "wyrm cleave") -- skill tree (data/lib/403-dragonknight.lua)
	local from = getCreaturePosition(cid)
	local glyph = DragonKnight.glyph(cid, "wyrm cleave")
	local radius = (glyph and glyph.wide and glyph.wide.radius) or 1
	local tiles = DragonKnight.arc(cid, radius)
	local bond = DragonKnight.bond(cid)
	DragonKnight.effectOn(tiles, DragonKnight.def(cid).area)

	local main = getCreatureTarget(cid)
	local enemies = DragonKnight.enemiesOn(cid, tiles, from, radius + 1)
	for _, tid in ipairs(enemies) do
		DragonKnight.hit(cid, tid, config.damage[1], config.damage[2])
		if(tid == main and isCreature(tid) and getCreatureHealth(tid) > 0) then
			if(bond == "poison") then
				DragonKnight.poison(cid, tid, 1)
			end

			if(glyph and glyph.rend and bond ~= "physical") then
				DragonKnight.applyStatus(cid, tid, bond, glyph.rend.stacks)
			end
		end
	end

	DragonKnight.strike(cid, "wyrm cleave", enemies)
	return true
end
