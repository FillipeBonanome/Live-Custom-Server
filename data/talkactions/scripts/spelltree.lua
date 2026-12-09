-- Staff test of the spell trees (pilot: Flame Strike). Affects only the player who says it.
-- /tree                          help
-- /tree check                    (staff) validates every tree again: structure, slots, apply functions, fields
-- /tree list <spell>             nodes of the tree: rank, cost, requirement and whether it can be bought now
-- /tree buy <spell> <node id>    buys a node with the free bestiary points (use /glyph points <n> to get some)
-- /tree reset <spell>            removes the nodes of the tree and gives the points back (free for staff)
function onSay(cid, words, param, channel)
	param = param:lower():gsub("^%s+", ""):gsub("%s+$", "")
	local command, rest = param:match("^(%S+)%s*(.-)$")
	local function say(text)
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, text)
	end

	if(command == "check") then
		-- staff: runs the validation of data/lib/403-spelltree.lua over every tree again (structure, slots, apply functions, fields)
		if(getPlayerAccess(cid) < 4) then
			say("Only staff can run /tree check.")
			return true
		end

		local errors, warnings = SpellTree.checkAll()
		local count = 0
		for _ in pairs(SpellTree.trees) do
			count = count + 1
		end

		say("Spell trees: " .. count .. " valid, " .. #errors .. " error(s), " .. #warnings .. " warning(s).")
		for index, text in ipairs(errors) do
			if(index > 12) then
				say("... and " .. (#errors - 12) .. " more error(s) (see the console).")
				break
			end

			say("ERROR " .. text)
		end

		for index, text in ipairs(warnings) do
			if(index > 8) then
				say("... and " .. (#warnings - 8) .. " more warning(s).")
				break
			end

			say("warning " .. text)
		end
	elseif(command == "list" or command == "buy" or command == "reset") then
		local name, id = rest, nil
		if(command == "buy") then
			name, id = rest:match("^(.-)%s+(%S+)$")
		end

		local spell = Glyphs.spell(name or "")
		local tree = spell and SpellTree.tree(spell.key)
		if(not tree) then
			say("This spell has no tree yet (pilot: Flame Strike).")
			return true
		end

		if(command == "list") then
			local ranks = SpellTree.owned(cid, spell.key)
			for _, node in ipairs(tree.nodes) do
				local ok, reason = SpellTree.canBuy(cid, spell.key, node.id)
				say(string.format("[%s] %s%s - tier %d%s, %d pts, rank %d/%d - %s", node.id, node.name, node.pending and " (pending)" or "",
					node.tier, node.glyph and (", glyph " .. node.glyph) or "", node.cost, ranks[node.id] or 0, node.max,
					ok and "can buy" or reason))
			end
		elseif(command == "buy") then
			local ok, text = SpellTree.buy(cid, spell.key, id or "")
			say(text)
		else
			local ok, text = SpellTree.respec(cid, spell.key, words == "/tree")
			say(text)
		end
	else
		say("Tree: /tree list <spell> | buy <spell> <node id> | reset <spell> | check (staff). Free points: " .. Glyphs.freePoints(cid)
			.. ". Example: /tree list flame strike")
	end

	return true
end
