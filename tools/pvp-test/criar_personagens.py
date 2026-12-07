"""Cria (ou recria) a conta 2/2 e os personagens "<Vocação base> PVP" da arena de teste de vocações.

Uso (na raiz do servidor, com o servidor fechado ou aberto; o banco é lido no login):
    python tools/pvp-test/criar_personagens.py            # cria/recria e faz backup do banco
    python tools/pvp-test/criar_personagens.py --dry-run  # só mostra o que faria

Cada personagem: level 100, promovido (promotion = 1), humano, skills de level 100, `save = 0` (o servidor nunca grava nada
dele), storages que pulam o tutorial e marcam o personagem da arena. O inventário não vai para o banco: o set e as poções
são entregues a cada login por data/creaturescripts/scripts/pvp_test.lua (set em data/lib/414-pvp-test.lua).
Rodar de novo apaga e recria só os personagens "* PVP" da conta 2 (nenhum outro personagem é tocado).
"""
import re
import shutil
import sqlite3
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DB = ROOT / "theforgottenserver.s3db"
ACCOUNT, PASSWORD = "2", "2"
LEVEL = 100
PROMOTION_LEVEL = 20  # nível da promoção (NPCs de promoção: level = 20)
GROUP_ID = 7  # "PvP Test" em data/XML/groups.xml
PVP_STORAGE = 52990  # PvpTest.storage em data/lib/414-pvp-test.lua
RACE_STORAGE, HUMAN_INDEX = 52200, 1  # data/lib/200-races.lua (Human é a primeira raça)
TOWN = 1
POS = (163, 50, 7)  # o login script leva ao templo de qualquer jeito

# skills por vocação base: ml, fist, club, sword, axe, distance, shielding (nível 100)
SKILLS = {
    1: dict(ml=95, fist=25, shield=35),                    # Sorcerer
    2: dict(ml=95, fist=25, shield=35),                    # Druid
    3: dict(ml=30, fist=60, sword=85, shield=70),          # Paladin (qualquer arma; espada)
    4: dict(ml=15, fist=60, sword=95, shield=85),          # Knight
    9: dict(ml=90, fist=25, shield=40),                    # Cleric
    11: dict(ml=95, fist=25, shield=35),                   # Necromancer
    13: dict(ml=20, fist=75, sword=90, shield=40),         # Assassin (a fist acelera o ataque)
    15: dict(ml=10, fist=60, axe=95, shield=80),           # Berserker
    17: dict(ml=20, fist=55, distance=95, shield=40),      # Archer
    19: dict(ml=25, fist=40, club=85, shield=80),          # Geomancer
    21: dict(ml=85, fist=30, shield=55),                   # Blood Mage
    23: dict(ml=25, fist=60, sword=90, shield=80),         # Dragon Knight
    25: dict(ml=95, fist=25, shield=35),                   # Hydromancer
    27: dict(ml=30, fist=95, shield=50),                   # Monk
    29: dict(ml=90, fist=25, shield=35),                   # Bard
    31: dict(ml=30, fist=60, sword=85, shield=70),         # Spiritblade
    33: dict(ml=20, fist=55, distance=95, shield=40),      # Hunter (como o Archer)
}
# raça (índice em RACES de data/lib/200-races.lua), looktype (precisa estar nos outfits da raça) e cores (head, body, legs, feet)
# Human=1 Orc=2 Dwarf=3 Undead=4 Elf=5 Minotaur=6 Goblin=7 Lizard=8 Djinn=9 Quara=10 Elemental=11 Ape=12
LOOKS = {
    1: (9, 51, (94, 77, 87, 94)),        # Sorcerer: Djinn
    2: (5, 62, (78, 79, 85, 114)),       # Druid: Elf
    3: (1, 129, (95, 79, 114, 76)),      # Paladin: Human
    4: (6, 23, (79, 114, 94, 97)),       # Knight: Minotaur
    9: (3, 66, (0, 19, 85, 76)),         # Cleric: Dwarf
    11: (4, 9, (0, 38, 0, 77)),          # Necromancer: Undead
    13: (7, 61, (114, 0, 95, 0)),        # Assassin: Goblin
    15: (2, 5, (94, 94, 79, 76)),        # Berserker: Orc
    17: (5, 63, (78, 38, 79, 114)),      # Archer: Elf
    19: (8, 113, (78, 114, 76, 79)),     # Geomancer: Lizard
    21: (4, 68, (94, 94, 0, 94)),        # Blood Mage: Undead
    23: (8, 334, (94, 76, 114, 79)),     # Dragon Knight: Lizard
    25: (10, 20, (86, 87, 85, 86)),      # Hydromancer: Quara
    27: (12, 116, (115, 114, 76, 79)),   # Monk: Ape
    29: (1, 130, (79, 94, 19, 114)),     # Bard: Human
    31: (11, 11, (86, 9, 86, 9)),        # Spiritblade: Elemental
    33: (7, 296, (78, 79, 78, 114)),     # Hunter: Goblin
}
SKILL_ORDER = ["fist", "club", "sword", "axe", "distance", "shield", "fishing"]


def vocations():
    tree = ET.parse(ROOT / "data" / "XML" / "vocations.xml")
    out = {}
    for v in tree.getroot().iter("vocation"):
        out[int(v.get("id"))] = v
    return out


def experience(level):
    lv = level - 1
    return int((50 * lv ** 3 - 150 * lv ** 2 + 400 * lv) / 3)


def stats(voc_xml, base_id):
    base = voc_xml[base_id]
    promoted = next(v for i, v in voc_xml.items() if i != base_id and int(v.get("fromvoc")) == base_id)  # 1->5, 2->6, 3->7, 4->8, 9->10...
    hp, mana, cap = 185, 35, 435
    for lvl in range(9, LEVEL + 1):
        v = base if lvl <= PROMOTION_LEVEL else promoted
        hp += int(v.get("gainhp"))
        mana += int(v.get("gainmana"))
        cap += int(v.get("gaincap"))
    return hp, mana, cap, int(promoted.get("soulmax", "100"))


def main(dry):
    voc_xml = vocations()
    # as vocações base jogáveis = as chaves de SKILLS; confere com o set da lib Lua
    lib = (ROOT / "data" / "lib" / "414-pvp-test.lua").read_text(encoding="utf-8")
    races = (ROOT / "data" / "lib" / "200-races.lua").read_text(encoding="utf-8")
    for base_id, (race_index, looktype, _) in LOOKS.items():
        names = re.findall(r"^\t\{name = \"(\w+)\"", races, re.M)
        block = re.search(r"\{name = \"%s\".*?outfits = \{([^}]*)\}" % names[race_index - 1], races, re.S).group(1)
        assert looktype in [int(x) for x in block.split(",")], "outfit %d não é da raça %s" % (looktype, names[race_index - 1])
    assert set(LOOKS) == set(SKILLS)
    lib_ids ={int(x) for x in re.findall(r"^\t\[(\d+)\] = \{name", lib, re.M)}
    assert lib_ids == set(SKILLS), "vocações diferentes entre o script e data/lib/414-pvp-test.lua: %s" % (lib_ids ^ set(SKILLS))

    rows = []
    for index, base_id in enumerate(sorted(SKILLS)):
        name = voc_xml[base_id].get("name") + " PVP"
        hp, mana, cap, soul = stats(voc_xml, base_id)
        rows.append((base_id, name, hp, mana, cap, soul, index))
        print("%-18s level %d  vida %5d  mana %5d  cap %5d  skills %s" % (name, LEVEL, hp, mana, cap, SKILLS[base_id]))
    if dry:
        return

    backup = DB.with_name("backup_pre_pvptest_" + time.strftime("%Y%m%d_%H%M%S") + ".s3db")
    shutil.copy2(DB, backup)
    print("backup do banco:", backup.name)

    con = sqlite3.connect(DB)
    cur = con.cursor()
    row = cur.execute("SELECT id FROM accounts WHERE name = ?", (ACCOUNT,)).fetchone()
    if row:
        account_id = row[0]
        cur.execute("UPDATE accounts SET password = ?, premdays = 65535, group_id = 7 WHERE id = ?", (PASSWORD, account_id))
    else:
        # group_id 7 = "PvP Test": multi-login liberado (customFlags de groups.xml) e sem criação de char no account manager
        cur.execute("INSERT INTO accounts (name, password, premdays, lastday, email, `key`, blocked, warnings, group_id) "
                    "VALUES (?, ?, 65535, 0, '', '0', 0, 0, 7)", (ACCOUNT, PASSWORD))
        account_id = cur.lastrowid
    print("conta %s (id %d)" % (ACCOUNT, account_id))

    old = [r[0] for r in cur.execute("SELECT id FROM players WHERE account_id = ? AND name LIKE '% PVP'", (account_id,))]
    for pid in old:
        for table in ("player_skills", "player_storage", "player_items", "player_depotitems", "player_spells"):
            cur.execute("DELETE FROM %s WHERE player_id = ?" % table, (pid,))
        cur.execute("DELETE FROM players WHERE id = ?", (pid,))
    if old:
        print("recriando %d personagens antigos" % len(old))

    for base_id, name, hp, mana, cap, soul, index in rows:
        s = SKILLS[base_id]
        race_index, looktype, colors = LOOKS[base_id]
        cur.execute(
            "INSERT INTO players (name, world_id, group_id, account_id, level, vocation, health, healthmax, experience, "
            "lookbody, lookfeet, lookhead, looklegs, looktype, lookaddons, maglevel, mana, manamax, manaspent, soul, town_id, "
            "posx, posy, posz, conditions, cap, sex, lastlogin, lastip, save, skull, skulltime, rank_id, guildnick, lastlogout, "
            "blessings, balance, stamina, direction, promotion, deleted, description) "
            "VALUES (?, 0, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 0, ?, ?, ?, 0, ?, ?, ?, ?, ?, x'', ?, 1, 0, 0, 0, 0, 0, 0, '', 0, "
            "0, 0, 151200000, 2, 1, 0, 'Test character: nothing is saved.')",
            (name, GROUP_ID, account_id, LEVEL, base_id, hp, hp, experience(LEVEL),
             colors[1], colors[3], colors[0], colors[2], looktype,
             s["ml"], mana, mana, soul, TOWN, POS[0], POS[1], POS[2], cap))
        pid = cur.lastrowid
        values = [s.get(k, 10) for k in SKILL_ORDER]
        for skill_id, value in enumerate(values):
            cur.execute("INSERT OR REPLACE INTO player_skills (player_id, skillid, value, count) VALUES (?, ?, ?, 0)", (pid, skill_id, value))
        for key, value in ((PVP_STORAGE, 1), (RACE_STORAGE, race_index), (30001, 1), (52210, 2), (52211, 12)):
            cur.execute("INSERT INTO player_storage (player_id, `key`, value) VALUES (?, ?, ?)", (pid, key, str(value)))
        print("criado %s (id %d)" % (name, pid))
    con.commit()
    con.close()


if __name__ == "__main__":
    main("--dry-run" in sys.argv)
