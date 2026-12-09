"""Compara os monstros do Canary (Lua) com os do servidor e diz quais podem ser convertidos. So le, nao altera nada."""
import os, re, sys, csv, collections, struct
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "outfit-import"))
from importar_outfits import read_dat
import xml.etree.ElementTree as ET

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
CANARY = "E:/Program Files/WoL Canary/WoL Server/data-otservbr-global/monster"
DAT = "E:/rme-build/client860/Tibia.dat"

# --- itens do servidor: nome -> server id, e client id -> server id
def load_items():
    names = {}
    tree = ET.parse(os.path.join(ROOT, "data/items/items.xml"))
    for el in tree.getroot().findall("item"):
        n = (el.get("name") or "").lower()
        if not n: continue
        if "id" in el.attrib: ids = [int(el.get("id"))]
        else: ids = range(int(el.get("fromid")), int(el.get("toid")) + 1)
        for i in ids:
            if 20000 < i < 20100: continue
            names.setdefault(n, []).append(i)
    return names
sys.path.insert(0, os.path.join(ROOT, "tools/outfit-import"))
import gerar_itens_otb as g
otb = g.parse_items(open(os.path.join(ROOT, "data/items/items.otb"), "rb").read())
by_client = {}
for kind, flags, sid, cid in otb:
    if cid: by_client.setdefault(cid, []).append(sid)
ITEMS = load_items()
OFFSET = 1226   # 10.98 id -> client id novo, para ids >= 10478
def canary_item(i):
    """id de item do Canary (= client id do Tibia) -> server id daqui, ou None"""
    if i in by_client and i <= 11703: return by_client[i][0]
    if 10478 <= i <= 23725 and (i + OFFSET) in by_client: return by_client[i + OFFSET][0]
    return None

# --- outfits que existem de verdade no dat
d, sig, c, k = read_dat(DAT, False)
def outfit_ok(look):
    if not (1 <= look <= len(k[1])): return False
    return any(s for s in k[1][look - 1]["groups"][0][1]["sprites"])

# --- monstros do servidor
xml = open(os.path.join(ROOT, "data/monster/monsters.xml"), encoding="utf-8", errors="ignore").read()
SERVER = {n.lower() for n in re.findall(r'<monster name="([^"]+)"', xml)}

def block(t, key):
    m = re.search(r'monster\.' + key + r'\s*=\s*\{', t)
    if not m: return ""
    i, depth = m.end(), 1
    while i < len(t) and depth:
        depth += (t[i] == "{") - (t[i] == "}"); i += 1
    return t[m.end():i - 1]

ATT_OK = {"melee", "combat", "condition", "speed", "outfit", "invisible", "drunk", "effect", "strength", "firefield", "poisonfield", "energyfield", "healing"}
rows = []
for rootdir, dirs, files in os.walk(CANARY):
    rel = os.path.relpath(rootdir, CANARY).split(os.sep)
    if rel[0] == "WOL": continue
    for f in files:
        if not f.endswith(".lua"): continue
        t = open(os.path.join(rootdir, f), encoding="utf-8", errors="ignore").read()
        m = re.search(r'createMonsterType\("([^"]+)"\)', t)
        if not m or m.group(1).lower() in SERVER: continue
        name = m.group(1)
        look = re.search(r'lookType\s*=\s*(\d+)', t); lookex = re.search(r'lookTypeEx\s*=\s*(\d+)', t)
        corpse = re.search(r'monster\.corpse\s*=\s*(\d+)', t)
        loot = block(t, "loot")
        entries = re.findall(r'\{\s*(name|id)\s*=\s*("[^"]+"|\d+)', loot)
        total = len(entries); found = 0; missing = []
        for kind, v in entries:
            if kind == "name":
                if v.strip('"').lower() in ITEMS: found += 1
                else: missing.append(v.strip('"'))
            else:
                if canary_item(int(v)): found += 1
                else: missing.append("id " + v)
        att = block(t, "attacks") + block(t, "defenses")
        att_names = set(re.findall(r'name\s*=\s*"([^"]+)"', att))
        bad_att = sorted(a for a in att_names if a not in ATT_OK)
        events = re.search(r'monster\.events\s*=\s*\{([^}]*)\}', t)
        summons = "monster.summon" in t
        cat = rel[0] + ("/" + rel[1] if rel[0] == "quests" and len(rel) > 1 else "")
        look_v = int(look.group(1)) if look else None
        corpse_v = int(corpse.group(1)) if corpse else None
        rows.append(dict(name=name, cat=cat, file=os.path.relpath(os.path.join(rootdir, f), CANARY), look=look_v, lookex=int(lookex.group(1)) if lookex else None,
            outfit_ok=bool(look_v and outfit_ok(look_v)), corpse=corpse_v, corpse_ok=(corpse_v == 0 or bool(corpse_v and canary_item(corpse_v))),
            loot_total=total, loot_found=found, loot_missing=";".join(missing[:6]), bad_att=";".join(bad_att), events=bool(events and events.group(1).strip()),
            summons=summons, exp=re.search(r'monster\.experience\s*=\s*(\d+)', t).group(1) if re.search(r'monster\.experience\s*=\s*(\d+)', t) else ""))

def level(r):
    if not r["outfit_ok"]: return "D sem outfit no client"
    if not r["corpse_ok"]: return "C corpo inexistente"
    if r["events"] or r["bad_att"]: return "B parcial (script/magia)"
    return "A pronto"
for r in rows: r["nivel"] = level(r)
out = os.path.join(ROOT, "tools/monster-import/analise.csv")
with open(out, "w", newline="", encoding="utf-8-sig") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0].keys()), delimiter=";"); w.writeheader(); w.writerows(rows)
print("nao estao no servidor:", len(rows))
print(collections.Counter(r["nivel"] for r in rows))
print("\nno nivel A, por categoria:", collections.Counter(r["cat"].split("/")[0] for r in rows if r["nivel"].startswith("A")).most_common(30))
a = [r for r in rows if r["nivel"].startswith("A")]
print("A com loot 100%:", sum(1 for r in a if r["loot_found"] == r["loot_total"]), "| loot >=80%:", sum(1 for r in a if r["loot_total"] and r["loot_found"] / r["loot_total"] >= .8))
print("itens de loot mais faltando:", collections.Counter(x for r in rows for x in r["loot_missing"].split(";") if x).most_common(12))
print("magias fora da lista:", collections.Counter(x for r in rows for x in r["bad_att"].split(";") if x).most_common(12))
print("\nexemplos A:", [r["name"] for r in a[:25]])
