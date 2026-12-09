-- !trees: the spells of the player's vocation that have a skill tree (data/lib/403-spelltree.lua), for the client list of cards.
-- Text: "Skill trees - <vocation> (<n>)", blank, one "T|name|level|learned|total|glyphLetter|glyphName|icon|spentPoints" line per spell
-- (level = level needed to use the tree, total = nodes that can be learned now, glyphLetter "-" when there is no glyph), then "Points: n".
function onSay(cid, words, param, channel)
	local lines, level = {}, getPlayerLevel(cid)
	for _, spell in ipairs(Glyphs.spellsOf(cid)) do
		local tree = SpellTree.tree(spell.key)
		if(tree) then
			local total = 0
			for _, node in ipairs(tree.nodes) do
				if(not node.pending) then
					total = total + 1
				end
			end

			local letter = Glyphs.chosenLetter(cid, spell)
			local glyph = letter and spell.glyphs[letter]
			table.insert(lines, table.concat({"T", spell.name, Glyphs.requiredLevel(spell), SpellTree.count(cid, spell.key), total,
				letter or "-", glyph and glyph.name or "-", tree.icon, SpellTree.spent(cid, spell.key)}, "|"))
		end
	end

	local text = "Skill trees - " .. getPlayerVocationName(cid) .. " (" .. #lines .. ")\n\n" .. table.concat(lines, "\n")
		.. "\n\nPoints: " .. Glyphs.freePoints(cid)
	doShowTextDialog(cid, 2175, text)
	return true
end
