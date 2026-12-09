-- SpellInfo: plain language information about a spell for the "!spell <name>" window (data/talkactions/scripts/spell.lua):
--   * SpellInfo.description(text, name)   a short description taken from the comment at the top of the script of the spell, without the
--                                         technical parts (formulas, code names, glyph notes)
--   * SpellInfo.values(cid, key, text)    what the spell deals or heals for THE PLAYER ({kind = "damage"|"heal"|"heal over time", min, max, element})
--                                         or nil when the spell has no direct damage or heal that can be computed safely
-- Both read the script of the spell (data/spells/scripts/<key>.lua), so a new spell is covered without registering anything.
SpellInfo = {}

-- spells whose damage is not written in the text of the script (the engines of data/lib/403-strike.lua and 403-wave.lua, Flame Strike):
-- SpellInfo.register(key, combatType, function(cid) return min, max end) gives the formula (positive, before SpellBalance)
SpellInfo.custom = {}
local ELEMENT_OF = {[COMBAT_PHYSICALDAMAGE] = "physical", [COMBAT_ENERGYDAMAGE] = "energy", [COMBAT_EARTHDAMAGE] = "earth",
	[COMBAT_FIREDAMAGE] = "fire", [COMBAT_ICEDAMAGE] = "ice", [COMBAT_HOLYDAMAGE] = "holy", [COMBAT_DEATHDAMAGE] = "death"}

function SpellInfo.register(key, combatType, formula)
	SpellInfo.custom[key] = function(cid)
		local min, max = formula(cid)
		return min, max, ELEMENT_OF[combatType]
	end
end

-- description ----------------------------------------------------------------------------------------------------------------------

local TECHNICAL_WORDS = {"config", "storage", "subid", "sub id", "glyph%.", "Lib%.", "%f[%w]cid%f[%W]", "function", "callback", "%f[%w]nil%f[%W]",
	"data/", "%.lua", "addEvent", "_", "`", "%(%)", "%f[%w]ML%f[%W]", "healthpercent", "spells%.xml", "!buffs", "!glyphs", "items? %d%d",
	"%f[%w]Necro%.", "%f[%w]xml%f[%W]", "%f[%w]buff \"", "%f[%w]SubId", "%f[%w][Pp]ower [x×]", "%f[%w]P [x×]", "%f[%w]P [%+%-]", "%f[%w]skill %+ ",
	"%f[%w]plain%f[%W]", "%f[%w]tick%f[%W]", "%f[%w]stacks? of the", "%f[%w]moveInterval", "%f[%w]isBoss", "%f[%w]do[A-Z]%w+", "%f[%w]VFX", "%f[%w]Attacks%.", "level/", "magic level%s*[x×]"}

local function isTechnical(sentence)
	local lower = sentence:lower()
	for _, word in ipairs(TECHNICAL_WORDS) do
		if(sentence:find(word) or lower:find(word)) then
			return true
		end
	end

	return false
end

-- a formula at the end of a clause ("..., power x 0.8 to 1.2 each") is cut out; a formula in the middle of the sentence drops the sentence
local function withoutFormulas(sentence)
	local text = sentence
	-- formulas written with the level and the magic level, and technical notes inside parentheses
	text = text:gsub("%s*=?%s*level/%d+%s*%+%s*magic level%s*[x×]%s*[%d%.]+%s*to%s*[%d%.]+", "")
	text = text:gsub("%s*=?%s*level/%d+%s*%+%s*magic level%s*[x×]%s*[%d%.]+", "")
	text = text:gsub("%s*%b()", function(group)
		if(isTechnical(group) or group:find("level/") or group:find("magic level%s*[x×]")) then
			return ""
		end
	end)
	text = text:gsub("%s*,?%s*[Pp]ower [x×]%s*[%d%.]+%s*to%s*[%d%.]+%s*each([%.%),;])", "%1")
	text = text:gsub("%s*,?%s*[Pp]ower [x×]%s*[%d%.]+%s*to%s*[%d%.]+([%.%),;])", "%1")
	text = text:gsub("%s*,?%s*[Pp]ower [x×]%s*[%d%.]+%s*each([%.%),;])", "%1")
	text = text:gsub("%s*,?%s*[Pp]ower [x×]%s*[%d%.]+([%.%),;])", "%1")
	text = text:gsub("%s*%([,%s]*%)", "")
	return text
end

-- the lines of the comment at the top of the script
local function headerComment(text)
	local lines = {}
	for line in (text .. "\n"):gmatch("(.-)\r?\n") do
		local comment = line:match("^%s*%-%-%s?(.*)$")
		if(not comment) then
			break
		end

		-- the glyph notes and the formulas that follow are not for the player
		if(comment:find("^Glyphs?%f[%W]") or comment:find("^%s+glyph%.") or comment:find("^%s*%-%-")) then
			break
		end

		table.insert(lines, comment)
	end

	return lines
end

function SpellInfo.description(text, name)
	local paragraphs = {}
	for _, raw in ipairs(headerComment(text)) do
		local line = raw:gsub("^%s+", ""):gsub("%s+$", "")
		if(line ~= "") then
			table.insert(paragraphs, line)
		end
	end

	local joined = table.concat(paragraphs, " ")
	-- "Spell Name: ..." at the start
	local prefix = joined:match("^([^:%.]+):%s")
	if(prefix and #prefix <= 40 and (name and prefix:lower() == tostring(name):lower() or not prefix:find("%s%s"))) then
		joined = joined:sub(#prefix + 3)
	end

	joined = joined:gsub("[Ss][Qq][Mm]", "tiles"):gsub("%.(%u)", ". %1"):gsub("%s+", " ")

	-- keep the sentences that read as plain language
	local kept = {}
	for raw in (joined .. " "):gmatch("(.-[%.!?])%s") do
		local sentence = withoutFormulas(raw:gsub("^%s+", ""))
		if(#sentence > 3 and not isTechnical(sentence) and not sentence:find("%(%s*,") and not sentence:find("%s%s")) then
			table.insert(kept, sentence)
		end

		if(#kept >= 3) then
			break
		end
	end

	local result = table.concat(kept, " ")
	if(#result > 380) then
		result = result:sub(1, 377):gsub("%s+%S*$", "") .. "..."
	end

	if(#result < 12) then
		return nil
	end

	return result:sub(1, 1):upper() .. result:sub(2)
end

-- damage and heal of the player --------------------------------------------------------------------------------------------------------

local ELEMENTS = {
	COMBAT_PHYSICALDAMAGE = "physical", COMBAT_ENERGYDAMAGE = "energy", COMBAT_EARTHDAMAGE = "earth", COMBAT_FIREDAMAGE = "fire",
	COMBAT_ICEDAMAGE = "ice", COMBAT_HOLYDAMAGE = "holy", COMBAT_DEATHDAMAGE = "death", COMBAT_DROWNDAMAGE = "drown",
	COMBAT_LIFEDRAIN = "life drain", COMBAT_MANADRAIN = "mana drain"
}

local function tableOf(name)
	local value = rawget(_G, name)
	return type(value) == "table" and value or nil
end

-- per folder of data/spells/scripts: how to turn the factors of the spell (damage = {a, b} / heal = {a, b}) into the numbers of the player.
-- They are the same functions the spells call when they hit, so the numbers match the real hit.
local CLASSES = {
	archer = {lib = "Archer", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end,
		heal = function(lib, cid, key, a, b) return lib.values(cid, a, b, true) end},
	assassin = {lib = "Assassin", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end},
	berserker = {lib = "Berserker", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end},
	bloodmage = {lib = "BloodMage", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end},
	dragonknight = {lib = "DragonKnight", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end,
		healOverTime = function(lib, cid, key, a, b)
			local power, base = lib.power(cid), getPlayerLevel(cid) / 3
			return math.floor(base + power * a), math.floor(base + power * b)
		end},
	geomancer = {lib = "Geomancer", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end,
		heal = function(lib, cid, key, a, b) return lib.values(cid, a, b, true) end},
	hydromancer = {lib = "Hydromancer", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end,
		heal = function(lib, cid, key, a, b) return lib.values(cid, a, b, true) end},
	hunter = {lib = "Hunter", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end,
		heal = function(lib, cid, key, a, b) return lib.values(cid, a, b, true) end},
	spiritblade = {lib = "Spiritblade", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end},
	bard = {lib = "Bard", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end,
		heal = function(lib, cid, key, a, b) return lib.values(cid, a, b, true) end},
	monk = {lib = "Monk", damage = function(lib, cid, key, a, b) return lib.values(cid, a, b) end,
		healOverTime = function(lib, cid, key, a, b)
			local power, base = lib.power(cid), getPlayerLevel(cid) / 3
			return math.floor(base + power * a), math.floor(base + power * b)
		end},
	necromancer = {lib = "Necro", damage = function(lib, cid, key, a, b) return lib.damageValues(cid, key, a, b) end}
}

local function element(text)
	local best, position
	for token, name in pairs(ELEMENTS) do
		local from = text:find(token, 1, true)
		if(from and (not position or from < position)) then
			best, position = name, from
		end
	end

	return best
end

-- numbers written in the script: "-1 * scale" is read with scale = 1 (the first, plain version of the combat)
local function evaluate(expression)
	local chunk = loadstring("return " .. expression)
	if(not chunk) then
		return nil
	end

	setfenv(chunk, {scale = 1, distance = true, math = math})
	local ok, value = pcall(chunk)
	return ok and type(value) == "number" and value or nil
end

local function splitArguments(arguments)
	local list, depth, current = {}, 0, ""
	for character in arguments:gmatch(".") do
		if(character == "(") then
			depth = depth + 1
		elseif(character == ")") then
			depth = depth - 1
		end

		if(character == "," and depth == 0) then
			table.insert(list, current)
			current = ""
		else
			current = current .. character
		end
	end

	table.insert(list, current)
	return list
end

-- classic spells: setCombatFormula(combat, COMBAT_FORMULA_LEVELMAGIC, mina, minb, maxa, maxb[, minl, maxl[, minm, maxm[, minc, maxc]]]) and its two
-- shortcuts setAttackFormula / setHealingFormula(combat, COMBAT_FORMULA_LEVELMAGIC, minl, maxl, minm, maxm[, minc, maxc]) (data/lib/050-function.lua)
local function legacyFormula(text)
	local name, arguments = text:match("(set[%a]*Formula)%(%s*[%w_]+%s*,%s*COMBAT_FORMULA_LEVELMAGIC%s*,([^\n]-)%)%s*\n")
	if(not arguments) then
		return nil
	end

	local values = {}
	for _, expression in ipairs(splitArguments(arguments)) do
		local value = evaluate(expression)
		if(value == nil) then
			return nil
		end

		values[#values + 1] = value
	end

	local formula = {minl = 5, maxl = 5, minm = 1, maxm = 1, minc = 0, maxc = 0} -- formulaLevel and formulaMagic of config.lua
	if(name == "setCombatFormula" and #values >= 4) then
		formula.mina, formula.minb, formula.maxa, formula.maxb = values[1], values[2], values[3], values[4]
		if(#values >= 6) then formula.minl, formula.maxl = values[5], values[6] end
		if(#values >= 8) then formula.minm, formula.maxm = values[7], values[8] end
		if(#values >= 10) then formula.minc, formula.maxc = values[9], values[10] end
	elseif((name == "setAttackFormula" or name == "setHealingFormula") and #values >= 4) then
		local sign = name == "setAttackFormula" and -1 or 1
		formula.mina, formula.minb, formula.maxa, formula.maxb = sign, 0, sign, 0
		formula.minl, formula.maxl, formula.minm, formula.maxm = values[1], values[2], values[3], values[4]
		if(#values >= 6) then formula.minc, formula.maxc = sign * values[5], sign * values[6] end
	else
		return nil
	end

	return formula
end

-- key = "attack/energy strike" (the script without extension). Returns {kind, min, max, element} or nil.
function SpellInfo.values(cid, key, text)
	local custom = SpellInfo.custom[key]
	if(custom) then
		local ok, min, max, name = pcall(custom, cid)
		if(not ok or not min or not max) then
			return nil
		end

		local multiplier = SpellBalance and SpellBalance.multiplier and SpellBalance.multiplier(cid, key, "damage") or 1
		min, max = math.floor(math.abs(min) * multiplier), math.floor(math.abs(max) * multiplier)
		return {kind = "damage", min = math.min(min, max), max = math.max(min, max), element = name}
	end

	local folder = key:match("^([^/]+)/")
	local found = element(text)

	-- 1. spells of the classes with their own libs: local config = {damage = {a, b}} or {heal = {a, b}}
	local class = folder and CLASSES[folder]
	local lib = class and tableOf(class.lib)
	if(lib) then
		local damageAt, damageA, damageB = text:find("%f[%w]damage%s*=%s*{%s*([%d%.]+)%s*,%s*([%d%.]+)%s*}")
		if(damageAt) then
			damageA, damageB = text:match("%f[%w]damage%s*=%s*{%s*([%d%.]+)%s*,%s*([%d%.]+)%s*}")
		end

		local healAt, healA, healB = text:find("%f[%w]heal%s*=%s*{%s*([%d%.]+)%s*,%s*([%d%.]+)%s*}")
		if(healAt) then
			healA, healB = text:match("%f[%w]heal%s*=%s*{%s*([%d%.]+)%s*,%s*([%d%.]+)%s*}")
		end

		if(damageAt and (not healAt or damageAt < healAt) and class.damage) then
			local ok, min, max = pcall(class.damage, lib, cid, key, tonumber(damageA), tonumber(damageB))
			if(ok and min and max) then
				return {kind = "damage", min = min, max = max, element = found ~= "COMBAT_HEALING" and found or nil}
			end
		elseif(healAt) then
			if(class.heal) then
				local ok, min, max = pcall(class.heal, lib, cid, key, tonumber(healA), tonumber(healB))
				if(ok and min and max) then
					return {kind = "heal", min = math.max(1, min), max = math.max(1, max)}
				end
			elseif(class.healOverTime) then
				local ok, min, max = pcall(class.healOverTime, lib, cid, key, tonumber(healA), tonumber(healB))
				if(ok and min and max) then
					return {kind = "heal over time", min = math.max(1, min), max = math.max(1, max)}
				end
			end
		end

		return nil
	end

	-- 2. classic spells: the formula of the level and the magic level
	local formula = legacyFormula(text)
	if(formula) then
		local level, magic = getPlayerLevel(cid), getPlayerMagLevel(cid)
		local min = (level / formula.minl + magic * formula.minm) * formula.mina + formula.minb
		local max = (level / formula.maxl + magic * formula.maxm) * formula.maxa + formula.maxb
		if(formula.minc ~= 0 and math.abs(min) < math.abs(formula.minc)) then min = formula.minc end
		if(formula.maxc ~= 0 and math.abs(max) < math.abs(formula.maxc)) then max = formula.maxc end
		local kind = (min + max) > 0 and "heal" or "damage"
		-- a damage element in the script (and no healing) means damage, even when the formula was written with the opposite sign
		if(found and not text:find("COMBAT_HEALING", 1, true)) then
			kind = "damage"
		end
		local multiplier = SpellBalance and SpellBalance.multiplier and SpellBalance.multiplier(cid, key, kind == "heal" and "healing" or "damage") or 1
		min, max = math.floor(math.abs(min) * multiplier), math.floor(math.abs(max) * multiplier)
		if(min > max) then
			min, max = max, min
		end

		return {kind = kind, min = min, max = max, element = kind == "damage" and found or nil}
	end

	return nil
end
