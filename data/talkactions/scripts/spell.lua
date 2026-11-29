-- !spell <name or words>: shows what a spell does and its basic info. Example: !spell hells core  or  !spell exevo gran mas flam
-- The info comes from data/spells/spells.xml (read once, kept in memory until /reload talkactions) and the description is the
-- comment at the top of the script of the spell (data/spells/scripts/...), when it has one.
-- Texts have no accents on purpose (encoding of the files).
local TAGS = {instant = true, rune = true, conjure = true}
local MAX_DESCRIPTION = 1400

local spells -- list of {name, words, attrs, vocations}, loaded on the first use

local function readFile(path)
	local file = io.open(path, "r")
	if(not file) then
		return nil
	end

	local content = file:read("*a")
	file:close()
	return content
end

local function loadSpells()
	spells = {}
	local content = readFile(getDataDir() .. "spells/spells.xml")
	if(not content) then
		return
	end

	content = content:gsub("<!%-%-.-%-%->", "")
	-- chunks: each one starts at an <instant, <rune or <conjure tag and goes until the next one
	local starts = {}
	for position, tag in content:gmatch("()<(%a+)[%s>]") do
		if(TAGS[tag]) then
			table.insert(starts, position)
		end
	end

	for i, from in ipairs(starts) do
		local chunk = content:sub(from, (starts[i + 1] or #content + 1) - 1)
		local header = chunk:match("^<%a+%s([^>]*)>") or ""
		local attrs = {}
		for key, value in header:gmatch('([%w_]+)%s*=%s*"([^"]*)"') do
			attrs[key:lower()] = value
		end

		if(attrs.name) then
			local vocations = {}
			for id in chunk:gmatch('<vocation%s+id="(%d+)"') do
				table.insert(vocations, tonumber(id))
			end

			table.insert(spells, {name = attrs.name, words = attrs.words or attrs.rune or "", attrs = attrs, vocations = vocations})
		end
	end
end

-- the spell the player asked for: exact name, exact words, then a name or words that contain the text (only when there is one)
local function findSpell(query)
	query = query:lower():gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	for _, spell in ipairs(spells) do
		if(spell.name:lower() == query or spell.words:lower() == query) then
			return spell
		end
	end

	local matches = {}
	for _, spell in ipairs(spells) do
		if(spell.name:lower():find(query, 1, true) or (spell.words ~= "" and spell.words:lower():find(query, 1, true))) then
			table.insert(matches, spell)
		end
	end

	if(#matches == 1) then
		return matches[1]
	end

	return nil, matches
end

-- the comment at the top of the script of the spell, as one text
local function getDescription(spell)
	local script = spell.attrs.value
	if(not script or script == "") then
		return nil
	end

	local content = readFile(getDataDir() .. "spells/scripts/" .. script)
	if(not content) then
		return nil
	end

	local lines = {}
	for line in (content .. "\n"):gmatch("(.-)\r?\n") do
		local comment = line:match("^%s*%-%-%s?(.*)$")
		if(not comment) then
			break
		end

		table.insert(lines, comment)
	end

	local text = table.concat(lines, "\n"):gsub("^%s+", ""):gsub("%s+$", "")
	-- scripts whose comment starts with the notes about the glyphs have no description of the spell itself
	if(text == "" or text:find("^Glyphs")) then
		return nil
	end

	if(#text > MAX_DESCRIPTION) then
		text = text:sub(1, MAX_DESCRIPTION) .. "..."
	end

	return text
end

local TEXTS = {
	usage = {
		en = "Usage: !spell <name or words>. Example: !spell hells core or !spell exevo gran mas flam",
		pt = "Uso: !spell <nome ou palavras>. Exemplo: !spell hells core ou !spell exevo gran mas flam"
	},
	notFound = {
		en = "Spell not found. Use the name or the words of the spell (see !spells).",
		pt = "Magia nao encontrada. Use o nome ou as palavras da magia (veja !spells)."
	},
	many = {
		en = "More than one spell matches. Be more specific: ",
		pt = "Mais de uma magia combina. Seja mais especifico: "
	},
	words = {en = "Words: ", pt = "Palavras: "},
	level = {en = "Level: ", pt = "Level: "},
	magic = {en = "Magic level: ", pt = "Magic level: "},
	mana = {en = "Mana: ", pt = "Mana: "},
	soul = {en = "Soul: ", pt = "Soul: "},
	cooldown = {en = "Cooldown: ", pt = "Cooldown: "},
	group = {en = "Group cooldown: ", pt = "Cooldown do grupo: "},
	premium = {en = "Premium: ", pt = "Premium: "},
	vocations = {en = "Vocations: ", pt = "Vocacoes: "},
	range = {en = "Range: ", pt = "Alcance: "},
	needTarget = {en = "Needs a target.", pt = "Precisa de um alvo."},
	needWeapon = {en = "Needs a weapon.", pt = "Precisa de uma arma."},
	yes = {en = "yes", pt = "sim"},
	no = {en = "no", pt = "nao"},
	all = {en = "all", pt = "todas"},
	glyphs = {en = "Glyphs:", pt = "Glifos:"},
	noDescription = {
		en = "(no description written for this spell)",
		pt = "(esta magia ainda nao tem descricao)"
	}
}

local function t(cid, key)
	return Language.text(cid, TEXTS[key])
end

local function seconds(value)
	local n = tonumber(value)
	if(not n) then
		return nil
	end

	return (n / 1000) .. "s"
end

local function vocationNames(ids)
	if(#ids == 0) then
		return nil
	end

	local names = {}
	for _, id in ipairs(ids) do
		local info = getVocationInfo(id)
		table.insert(names, info and info.name or tostring(id))
	end

	return table.concat(names, ", ")
end

function onSay(cid, words, param, channel)
	param = tostring(param or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if(param == "") then
		doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, t(cid, "usage"))
		return true
	end

	if(not spells) then
		loadSpells()
	end

	local spell, matches = findSpell(param)
	if(not spell) then
		if(matches and #matches > 1) then
			local names = {}
			for i = 1, math.min(#matches, 12) do
				table.insert(names, matches[i].name)
			end

			doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, t(cid, "many") .. table.concat(names, ", ") .. (#matches > 12 and "..." or ""))
		else
			doPlayerSendTextMessage(cid, MESSAGE_STATUS_CONSOLE_BLUE, t(cid, "notFound"))
		end

		return true
	end

	local a = spell.attrs
	local lines = {spell.name, ""}
	if(spell.words ~= "") then
		table.insert(lines, t(cid, "words") .. spell.words)
	end

	local level, mlevel = tonumber(a.lvl or a.level), tonumber(a.maglv or a.maglevel)
	if(level and level > 0) then
		table.insert(lines, t(cid, "level") .. level)
	end

	if(mlevel and mlevel > 0) then
		table.insert(lines, t(cid, "magic") .. mlevel)
	end

	local mana = tonumber(a.mana)
	local percent = tonumber(a.manapercent)
	if(percent and percent > 0) then
		table.insert(lines, t(cid, "mana") .. percent .. "%")
	elseif(mana) then
		table.insert(lines, t(cid, "mana") .. mana)
	end

	if(tonumber(a.soul) and tonumber(a.soul) > 0) then
		table.insert(lines, t(cid, "soul") .. a.soul)
	end

	if(seconds(a.cooldown) and tonumber(a.cooldown) > 0) then
		table.insert(lines, t(cid, "cooldown") .. seconds(a.cooldown))
	end

	if(seconds(a.groupcooldown) and tonumber(a.groupcooldown) > 0) then
		table.insert(lines, t(cid, "group") .. seconds(a.groupcooldown))
	end

	if(a.prem == "1") then
		table.insert(lines, t(cid, "premium") .. t(cid, "yes"))
	end

	if(tonumber(a.range) and tonumber(a.range) > 0) then
		table.insert(lines, t(cid, "range") .. a.range)
	end

	local vocations = vocationNames(spell.vocations)
	table.insert(lines, t(cid, "vocations") .. (vocations or t(cid, "all")))

	if(a.needtarget == "1") then
		table.insert(lines, t(cid, "needTarget"))
	end

	if(a.needweapon == "1") then
		table.insert(lines, t(cid, "needWeapon"))
	end

	table.insert(lines, "")
	table.insert(lines, getDescription(spell) or t(cid, "noDescription"))

	-- glyphs of the spell (data/lib/403-glyphs.lua), in the language of the player
	local glyphSpell = Glyphs and Glyphs.spell and Glyphs.spell(spell.name)
	if(glyphSpell) then
		table.insert(lines, "")
		table.insert(lines, t(cid, "glyphs"))
		for _, letter in ipairs({"A", "B"}) do
			local glyph = glyphSpell.glyphs[letter]
			if(glyph) then
				table.insert(lines, letter .. ") " .. glyph.name .. ": " .. Glyphs.description(cid, glyph))
			end
		end
	end

	doShowTextDialog(cid, 2175, table.concat(lines, "\n"))
	return true
end
