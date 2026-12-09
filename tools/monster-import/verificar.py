"""Confere os XML de data/monster/Canary contra o que o servidor aceita. So le."""
import os, re, sys, collections
import xml.etree.ElementTree as ET
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools/outfit-import"))
import gerar_itens_otb as g
from importar_outfits import read_dat

tools = open(os.path.join(ROOT, "src/tools.cpp"), encoding="utf-8", errors="ignore").read()
def names(tbl):
    m = re.search(tbl + r"\[\]\s*=\s*\{(.*?)\n\};", tools, re.S)
    return {a.lower() for a in re.findall(r'\{\s*"([^"]+)"', m.group(1))}
MAGIC, SHOOT = names("magicEffectNames"), names("shootTypeNames")
SERVER_IDS = {sid for _, _, sid, _ in g.parse_items(open(os.path.join(ROOT, "data/items/items.otb"), "rb").read())}
d, sig, c, k = read_dat("E:/rme-build/client860/Tibia.dat", False)
def outfit_ok(n): return 1 <= n <= len(k[1]) and any(k[1][n - 1]["groups"][0][1]["sprites"])
mon = open(os.path.join(ROOT, "data/monster/monsters.xml"), encoding="utf-8", errors="ignore").read()
registered = {n: f for n, f in re.findall(r'<monster name="([^"]+)" file="([^"]+)"', mon)}
known = {n.lower() for n in registered}
ATT = {"melee", "physical", "fire", "energy", "earth", "ice", "holy", "death", "drown", "lifedrain", "manadrain", "healing", "undefined", "speed",
       "outfit", "invisible", "drunk", "firefield", "poisonfield", "energyfield", "firecondition", "energycondition", "drowncondition",
       "poisoncondition", "earthcondition", "freezecondition", "cursecondition", "dazzlecondition"}
errs = collections.defaultdict(list); n = 0
D = os.path.join(ROOT, "data/monster/Canary")
for f in sorted(os.listdir(D)):
    n += 1
    try: root = ET.parse(os.path.join(D, f)).getroot()
    except ET.ParseError as e: errs[f].append("xml invalido: %s" % e); continue
    name = root.get("name")
    if name not in registered or registered[name] != "Canary/" + f[:-4] + ".xml": errs[f].append("nao registrado em monsters.xml")
    look = root.find("look")
    if look is None or not outfit_ok(int(look.get("type"))): errs[f].append("outfit %s inexistente" % (look.get("type") if look is not None else "?"))
    corpse = int(look.get("corpse")) if look is not None else 0
    if corpse and corpse not in SERVER_IDS: errs[f].append("corpo %d nao existe" % corpse)
    for el in list(root.iter("attack")) + list(root.iter("defense")):
        if el.get("name") not in ATT: errs[f].append("magia desconhecida %s" % el.get("name"))
        for a in el.findall("attribute"):
            v = a.get("value").lower()
            if a.get("key") == "shootEffect" and v not in SHOOT: errs[f].append("shootEffect %s" % v)
            if a.get("key") == "areaEffect" and v not in MAGIC: errs[f].append("areaEffect %s" % v)
    for it in root.iter("item"):
        if it.get("id") and int(it.get("id")) not in SERVER_IDS: errs[f].append("item %s nao existe" % it.get("id"))
    for s in root.iter("summon"):
        if s.get("name").lower() not in known: errs[f].append("summon %s nao existe" % s.get("name"))
    h = root.find("health")
    if h is None or int(h.get("now")) <= 0: errs[f].append("sem vida")
print("arquivos:", n, "| com problema:", len(errs))
for f, e in list(errs.items())[:20]: print("  ", f, "->", "; ".join(sorted(set(e))[:4]))
print("registrados no bloco Canary:", len(re.findall(r'file="Canary/', mon)))
