-- SpellBalance: multiplicadores de dano/cura das magias (data/spells/scripts), num lugar so.
--
-- COMO FUNCIONA
--   Todo script de magia em data/spells/scripts passa por aqui automaticamente, sem editar o script:
--     * setCombatCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE / CALLBACK_PARAM_SKILLVALUE, "funcao") ganha um
--       "wrapper" que multiplica o min/max devolvido pela funcao da magia;
--     * setCombatFormula / setAttackFormula / setHealingFormula com COMBAT_FORMULA_LEVELMAGIC viram um callback
--       equivalente (mesma conta do servidor: (level / minl + maglevel * minm) * mina + minb, com piso), tambem
--       multiplicado.
--     * as mesmas funcoes com COMBAT_FORMULA_SKILL / VALUE (dano de arma) ficam como estao.
--   O multiplicador final e a multiplicacao de:
--     global * (damage ou healing) * group[pasta] * vocation[voc] * spells[chave] * spellVocation[chave][voc]
--   Cura = resultado positivo, dano = resultado negativo.
--
-- A "chave" de uma magia e o caminho do script sem a extensao, a partir de data/spells/scripts, ex.:
--   "attack/death strike", "healing/light healing", "berserker/cleave". A "pasta" e a primeira parte ("attack").
--   Vocacoes promovidas usam o valor da vocacao base quando nao tem valor proprio (ex.: 8 usa o de 4).
--
-- MAGIAS QUE CAUSAM DANO DIRETO PELA LUA (doTargetCombatHealth, doAreaCombatHealth...) nao passam por callback:
--   use  SpellBalance.scale(cid, "berserker/rampage", valor [, "damage" | "healing"])  no script para aplicar.
--
-- Depois de mudar este arquivo: /reload spells (ou reinicie o servidor).

SpellBalance = {
	enabled = true,

	global = 1.0,
	damage = 1.0,
	-- dano das magias dos JOGADORES (nao muda o dano dos monstros, que tambem passam por aqui): +30% em 2026-11-30, ver doc/sistemas/53-balanceamento.md
	playerDamage = 1.3,
	healing = 1.0,

	-- por pasta de data/spells/scripts ("attack", "healing", "support", "berserker", "assassin", ...)
	group = {
		-- attack = 1.0,
	},

	-- por vocacao (id de data/XML/vocations.xml). Quem nao esta aqui usa a vocacao base, e se tambem nao tiver, 1.0
	-- Os ajustes das vocacoes novas (15, 17, 19, 21, 23) valem para o DANO das magias delas: as libs (Berserker.values, Archer.values,
	-- Geomancer.values, BloodMage.values, DragonKnight.values) chamam SpellBalance.classDamage. As curas dessas vocacoes nao sao afetadas.
	-- Historico e motivo de cada valor: doc/sistemas/53-balanceamento.md
	vocation = {
		-- [1] = 1.0,  -- Sorcerer
		-- [2] = 1.0,  -- Druid
		[3] = 1.1,    -- Paladin (rework Cruzado, 2026-12-04): poder pela arma + Fervor. Rodada 4: 0,85 -> 1,1 (25 pontos de vida+mana por nivel, mais que o Knight e perto do Archer): 276 / 569 DPS (1 / 5 alvos, nivel 100, com ataque basico). doc/sistemas/53-balanceamento.md
		-- [4] = 1.0,  -- Knight
		[15] = 0.65,  -- Berserker: -35%. Paga so com vida (sem mana), e deve ficar abaixo de Archer e Assassin, uns 30% acima do Dragon Knight (rodada 2)
		[17] = 0.55,  -- Archer (2026-12-06: 0,68 -> 0,55 porque o ataque dos arcos subiu, doc 73): -32% (rodada 1: 0,8; rodada 2: 0,68 para o burst ficar abaixo do Assassin). O cooldown de grupo e 1,5s em spells.xml
		[19] = 0.58,  -- Geomancer (rodada 5, 2026-12-05: 0,5 -> 0,58, +16%; a calculadora de hunts o mostrava 16% abaixo da media em XP/h): mage tank. Rodada 3: 0,65 -> 0,5 para o dano em alvo unico ficar entre o Druid e o Cleric
		[21] = 1.4,   -- Blood Mage (rodada 5, 2026-12-05: 1,2 -> 1,4, +17%; estava 24% abaixo da media em XP/h); antes +20%. Nao gasta mana e tem sustain alta (leech), por isso o buff e menor que o das outras classes que estavam abaixo
		[23] = 1.3,   -- Dragon Knight: +30%
		[25] = 1.5,   -- Hydromancer (rodada 5, 2026-12-05: 1,3 -> 1,5, +15%; estava 25% abaixo da media em XP/h; o Tidecaller 26 usa a base); antes +30%. Suporte de controle, o dano continua baixo
		[27] = 0.7,    -- Monk (2026-12-04): estimativa inicial. Poder = fist skill + 30 (maos); paga mana, sem leech. Ainda nao simulado (ver doc/sistemas/61-monk.md)
		[29] = 1.15,   -- Bard (2026-12-04): simulado no artifact "Dano das Classes" (nivel 100: 158 DPS em 1 alvo e 594 em 5; o Cleric faz 141 e 691). Com 1,0 ficava abaixo do Cleric. Suporte que causa dano fisico, holy e death; o dano solo vem dos pulsos das cancoes (doc/sistemas/63-bard.md)
		[31] = 0.7,    -- Spiritblade (2026-12-04): simulado no artifact "Dano das Classes" (nivel 100: 235 DPS em 1 alvo e 552 em 5; o Monk faz 207 e 580). As laminas dao dano passivo igual em qualquer numero de alvos, por isso o multiplicador e baixo.
		[33] = 0.42,   -- Hunter (2026-12-06): simulado no artifact "Dano das Classes" (nivel 100: 295 DPS em 1 alvo e 764 em 5; o Archer faz 283 e 734). O dano vem de tres fontes (tiros, armadilhas e o pet), por isso o multiplicador e baixo; as armadilhas valem x0,7 (Hunter.trapDamage) e as Pet Skills x0,75 (HunterPets.abilityScale). doc/sistemas/72-hunter.md
	},

	-- por magia, SO no dano (a cura da mesma magia nao muda). Ex.: damageSpells["attack/holy ray"] = 0.5
	damageSpells = {
		-- Cleric: e um suporte, o dano dele fica na metade (as curas ficam como estao)
		["attack/holy ray"] = 0.5,
		["attack/divine lance"] = 0.5,
		["attack/holy nova"] = 0.5,
		["attack/rain of light"] = 0.5,
		["attack/celestial hammer"] = 0.5,
		["attack/pillar of light"] = 0.5,
		["attack/judgment"] = 0.5,
		["attack/sacred wave"] = 0.5,
		["attack/divine tempest"] = 0.5,
	},

	-- por magia
	spells = {
		-- ["attack/death strike"] = 0.9,
		["berserker/cleave"] = 1.0
	},

	-- por magia e vocacao: spellVocation["attack/death strike"] = {[1] = 0.8, [2] = 1.1}
	spellVocation = {
	}
}

-- ---------------------------------------------------------------------------------------------------------------
-- implementacao

local SB = SpellBalance
local counter = 0

local function normalize(path)
	path = tostring(path or ""):gsub("\\", "/"):lower()
	local pos = path:find("spells/scripts/", 1, true)
	if(not pos) then
		return nil
	end

	return (path:sub(pos + #"spells/scripts/"):gsub("%.lua$", ""))
end

-- chave da magia que esta sendo carregada: sobe a pilha ate achar o script em data/spells/scripts que chamou
-- (setAttackFormula / setHealingFormula passam por setCombatFormula, entao o script pode estar uns niveis acima)
local function callerKey()
	if(not debug or not debug.getinfo) then
		return nil
	end

	for level = 3, 8 do
		local info = debug.getinfo(level, "S")
		if(not info) then
			return nil
		end

		local key = normalize(info.source)
		if(key) then
			return key
		end
	end

	return nil
end

function SpellBalance.groupOf(key)
	return key and key:match("^([^/]+)/") or ""
end

local function baseVocation(voc)
	local info = getVocationInfo(voc)
	if(info and info.fromVocation and info.fromVocation ~= voc) then
		return info.fromVocation
	end

	return voc
end

local function vocValue(map, voc)
	if(not map) then
		return nil
	end

	return map[voc] or map[baseVocation(voc)]
end

-- multiplicador de uma magia para um jogador. kind = "damage" | "healing"
function SpellBalance.multiplier(cid, key, kind)
	if(not SB.enabled) then
		return 1
	end

	local mult = (SB.global or 1) * ((kind == "healing" and SB.healing or SB.damage) or 1)
	if(key) then
		mult = mult * ((SB.group[SB.groupOf(key)]) or 1) * (SB.spells[key] or 1)
		if(kind == "damage") then
			mult = mult * (SB.damageSpells[key] or 1)
		end
	end

	if(cid and isPlayer(cid)) then
		local voc = getPlayerVocation(cid)
		mult = mult * (vocValue(SB.vocation, voc) or 1)
		if(kind == "damage") then
			mult = mult * (SB.playerDamage or 1)
		end
		if(key) then
			mult = mult * (vocValue(SB.spellVocation[key], voc) or 1)
			-- glifo escolhido pelo jogador (data/lib/403-glyphs.lua)
			if(Glyphs) then
				mult = mult * Glyphs.multiplier(cid, key, kind)
			end
		end
	end

	return mult
end

-- multiplicador de dano da vocacao do jogador (sem magia). As libs das vocacoes novas (Archer, Geomancer, Blood Mage, Dragon Knight)
-- chamam isto nas funcoes que calculam o dano, porque os hits delas nao passam pelos callbacks acima.
function SpellBalance.classDamage(cid)
	return SpellBalance.multiplier(cid, nil, "damage")
end

-- aplica o multiplicador a um valor (positivo = cura, negativo = dano; kind e opcional)
function SpellBalance.scale(cid, key, value, kind)
	kind = kind or (value > 0 and "healing" or "damage")
	return math.floor(value * SpellBalance.multiplier(cid, key, kind))
end

local function scaled(cid, key, min, max)
	min, max = tonumber(min) or 0, tonumber(max) or 0
	local kind = ((min + max) > 0) and "healing" or "damage"
	local mult = SpellBalance.multiplier(cid, key, kind)
	return math.floor(min * mult), math.floor(max * mult)
end

-- --- wrap de setCombatCallback ---------------------------------------------------------------------------------

local originalSetCombatCallback = setCombatCallback
function setCombatCallback(combat, key, functionName)
	local scriptKey = callerKey()
	if(scriptKey and (key == CALLBACK_PARAM_LEVELMAGICVALUE or key == CALLBACK_PARAM_SKILLVALUE)) then
		local original = _G[functionName]
		if(type(original) == "function") then
			counter = counter + 1
			local wrapperName = "__spellBalance" .. counter
			_G[wrapperName] = function(...)
				local min, max = original(...)
				return scaled(select(1, ...), scriptKey, min, max)
			end

			return originalSetCombatCallback(combat, key, wrapperName)
		end
	end

	return originalSetCombatCallback(combat, key, functionName)
end

-- --- wrap de setCombatFormula (usado direto pelos scripts e por setAttackFormula / setHealingFormula) -----------

-- Combat::getMinMaxValues (FORMULA_LEVELMAGIC):
--   min = (level / minl + maglevel * minm) * mina + minb   (idem max); minc/maxc = piso (vale quando o valor e menor)
-- vira um callback equivalente, com o multiplicador. COMBAT_FORMULA_SKILL / VALUE ficam como estao.
local originalSetCombatFormula = setCombatFormula

function setCombatFormula(...)
	local combat, formulaType, mina, minb, maxa, maxb, minl, maxl, minm, maxm, minc, maxc = ...
	local scriptKey = callerKey()
	if(not scriptKey or formulaType ~= COMBAT_FORMULA_LEVELMAGIC) then
		-- repassa os argumentos exatamente como vieram (o servidor usa a quantidade deles)
		return originalSetCombatFormula(...)
	end

	local defaultLevel = tonumber(getConfigValue("formulaLevel")) or 5
	local defaultMagic = tonumber(getConfigValue("formulaMagic")) or 1
	mina, minb, maxa, maxb = tonumber(mina) or 0, tonumber(minb) or 0, tonumber(maxa) or 0, tonumber(maxb) or 0
	minl, maxl = tonumber(minl) or defaultLevel, tonumber(maxl) or tonumber(minl) or defaultLevel
	minm, maxm = tonumber(minm) or defaultMagic, tonumber(maxm) or tonumber(minm) or defaultMagic
	minc, maxc = tonumber(minc) or 0, tonumber(maxc) or 0

	counter = counter + 1
	local name = "__spellBalance" .. counter
	_G[name] = function(cid, level, maglevel)
		local min = (level / minl + maglevel * minm) * mina + minb
		local max = (level / maxl + maglevel * maxm) * maxa + maxb
		if(minc ~= 0 and math.abs(min) < math.abs(minc)) then
			min = minc
		end

		if(maxc ~= 0 and math.abs(max) < math.abs(maxc)) then
			max = maxc
		end

		return scaled(cid, scriptKey, min, max)
	end

	return originalSetCombatCallback(combat, CALLBACK_PARAM_LEVELMAGICVALUE, name)
end
