-- Arena de teste de vocações (doc/sistemas/71-arena-teste-vocacoes.md).
-- A conta 2/2 tem um personagem "<Vocação base> PVP" por vocação base: level 100, promovido, humano, skills de nível 100.
-- Os personagens têm `save = 0` no banco (o servidor só grava lastlogin/lastip, ver IOLoginData::savePlayer), então nada que
-- aconteça na sessão (XP, skills, itens, gold, storages) é guardado. O inventário NÃO fica no banco: o set e as poções são
-- entregues a cada login (data/creaturescripts/scripts/pvp_test.lua). Quem "morre" volta ao templo com vida e mana cheias.
-- Para mudar o set de uma vocação basta editar PvpTest.vocations abaixo (vale no próximo login, sem mexer no banco).

PvpTest = {
	storage = 52990, -- marcador gravado no banco (player_storage) em cada personagem da arena; 1 = personagem da arena
	groupId = 7, -- grupo "PvP Test" de groups.xml: não ganha experiência
	respawn = nil, -- {x =, y =, z =} para um respawn fixo; nil = templo da cidade do personagem
	potionCount = 100
}

-- peças de level ~40 (monstros de level 36 a 44, doc 57 a 59)
local heavy = {head = 2490, armor = 2503, legs = 2504, feet = 2645} -- dark helmet, dwarven armor, dwarven legs, steel boots
local caster = {head = 3972, armor = 2656, legs = 2504, feet = 2645} -- beholder helmet, blue robe, dwarven legs, steel boots

local CASTLE_SHIELD = 2535 -- defesa 28
local SPELLBOOK = 2175 -- defesa 14

-- pot: 7590 great mana, 8472 great spirit, 7591 great health (knights), 7588 strong health, 7618 health, 7620 mana
-- (as poções fortes só aceitam as vocações listadas em data/actions/scripts/liquids/potions.lua)
PvpTest.vocations = {
	[1] = {name = "Sorcerer", set = caster, right = 2187, left = SPELLBOOK, potion = 7590}, -- wand of inferno
	[2] = {name = "Druid", set = caster, right = 8912, left = SPELLBOOK, potion = 7590}, -- springsprout rod
	[3] = {name = "Paladin", set = heavy, right = 2407, left = CASTLE_SHIELD, ammo = {7365, 100}, extra = {{8857, 1}, {7365, 100}}, potion = 8472}, -- bright sword; na backpack: silkweaver bow + 100 onyx arrows (mais 100 no slot da flecha)
	[4] = {name = "Knight", set = heavy, right = 2451, left = CASTLE_SHIELD, potion = 7591}, -- djinn blade
	[9] = {name = "Cleric", set = caster, right = 8920, left = SPELLBOOK, potion = 7590}, -- wand of starstorm
	[11] = {name = "Necromancer", set = caster, right = 8922, left = SPELLBOOK, potion = 7590}, -- wand of voodoo
	[13] = {name = "Assassin", set = heavy, right = 7404, left = 7404, potion = 8472}, -- 2 assassin daggers (dual wield)
	[15] = {name = "Berserker", set = heavy, right = 7380, left = CASTLE_SHIELD, potion = 7591}, -- headchopper (2 mãos) + escudo
	[17] = {name = "Archer", set = heavy, right = 8857, ammo = {7365, 100}, extra = {{7365, 100}, {7838, 100}, {7839, 100}, {7840, 100}, {7850, 100}}, potion = 8472}, -- silkweaver bow + 200 onyx arrows + 100 de cada flecha elemental (flash, shiver, flaming, earth)
	[19] = {name = "Geomancer", set = heavy, right = 2445, left = CASTLE_SHIELD, ammo = {2156, 1}, potion = 7618}, -- crystal mace + red gem (slot da flecha)
	[21] = {name = "Blood Mage", set = caster, right = 8922, left = SPELLBOOK, potion = 7618}, -- wand of voodoo
	[23] = {name = "Dragon Knight", set = heavy, right = 2392, left = CASTLE_SHIELD, potion = 7588}, -- fire sword
	[25] = {name = "Hydromancer", set = caster, right = 2183, left = SPELLBOOK, potion = 7590}, -- hailstorm rod
	[27] = {name = "Monk", set = heavy, right = 10309, potion = 8472}, -- claw of the noxious spawn (fist), sem escudo
	[29] = {name = "Bard", set = caster, right = 2079, left = SPELLBOOK, potion = 7590}, -- horn
	[33] = {name = "Hunter", set = heavy, right = 8857, ammo = {7365, 100}, extra = {{7365, 100}}, potion = 8472}, -- silkweaver bow + 200 onyx arrows (pet: use Tame)
	[31] = {name = "Spiritblade", set = heavy, right = 2438, left = CASTLE_SHIELD, potion = 8472} -- epee
}

function PvpTest.isTester(cid)
	return isPlayer(cid) and getPlayerStorageValue(cid, PvpTest.storage) == 1
end

-- base vocation of the player (the promoted ids come from vocations.xml fromvoc)
function PvpTest.getDefinition(cid)
	local voc = getPlayerVocation(cid)
	if(PvpTest.vocations[voc]) then
		return PvpTest.vocations[voc]
	end

	local info = getVocationInfo(voc)
	return info and PvpTest.vocations[info.fromVocation]
end

-- área da arena: o personagem nasce (login e "morte") num tile livre sorteado dentro dela
PvpTest.arena = {from = {x = 423, y = 21, z = 7}, to = {x = 455, y = 33, z = 7}}

PvpTest.dying = {} -- [cid] = true enquanto o personagem derrotado espera o logout
PvpTest.startPositions = {} -- [cid] = posição sorteada no login, para onde o personagem volta ao "morrer"

function PvpTest.getRespawn(cid)
	local a = PvpTest.arena
	if(a) then
		for i = 1, 50 do
			local pos = {x = math.random(a.from.x, a.to.x), y = math.random(a.from.y, a.to.y), z = a.from.z}
			if(type(getTileInfo(pos)) == "table" and doTileQueryAdd(cid, pos, 0, false) == RETURNVALUE_NOERROR) then
				return pos
			end
		end
	end

	return PvpTest.respawn or getTownTemplePosition(getPlayerTown(cid))
end

local function put(cid, itemId, count, slot)
	if(not itemId) then
		return
	end

	local uid = doCreateItemEx(itemId, count or 1)
	if(uid) then
		doPlayerAddItemEx(cid, uid, false, slot)
	end
end

-- equips the set of the vocation and fills the backpack with the potions
function PvpTest.giveSet(cid)
	local def = PvpTest.getDefinition(cid)
	if(not def) then
		return false
	end

	local set = def.set
	put(cid, set.head, 1, CONST_SLOT_HEAD)
	put(cid, set.armor, 1, CONST_SLOT_ARMOR)
	put(cid, set.legs, 1, CONST_SLOT_LEGS)
	put(cid, set.feet, 1, CONST_SLOT_FEET)
	put(cid, def.right, 1, CONST_SLOT_RIGHT)
	put(cid, def.left, 1, CONST_SLOT_LEFT)
	if(def.ammo) then
		put(cid, def.ammo[1], def.ammo[2], CONST_SLOT_AMMO)
	end

	put(cid, 1988, 1, CONST_SLOT_BACKPACK)
	local backpack = getPlayerSlotItem(cid, CONST_SLOT_BACKPACK)
	if(backpack.uid > 0) then
		local count = PvpTest.potionCount
		while(count > 0) do
			local amount = math.min(count, 100) -- stack maximum
			doAddContainerItem(backpack.uid, def.potion, amount)
			count = count - amount
		end

		for _, extra in ipairs(def.extra or {}) do
			doAddContainerItem(backpack.uid, extra[1], extra[2])
		end
	end

	return true
end
