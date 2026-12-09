"""Converte monstros do Canary (Lua) para o XML deste servidor (data/monster/Canary/*.xml) e registra em monsters.xml.

Uso: python converter.py [--dry]      (--dry nao grava nada, so conta e valida)

Escolhe os monstros da tools/monster-import/analise.csv (rode analisar.py antes): nivel A (prontos) e nivel B (parciais) que
nao sejam de quests/raids/bosses. Nada que ja existe e alterado; monsters.xml ganha um bloco novo no fim e ganha backup.
Regras de conversao (ver README-conversor.md): experiencia/vida iguais, velocidade x2, ids de item pelo client id, loot por nome,
ataques/defesas/elementos/imunidades/vozes/summons/flags no dialeto do servidor; o que o servidor nao conhece e descartado.
"""
import glob, csv, os, re, sys, shutil
from xml.sax.saxutils import quoteattr

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
CANARY = "E:/Program Files/WoL Canary/WoL Server/data-otservbr-global/monster"
OUT_DIR = os.path.join(ROOT, "data/monster/Canary")
DRY = "--dry" in sys.argv

# ---------------------------------------------------------------- parser de tabelas Lua
class T:
    def __init__(self): self.list, self.map = [], {}
    def get(self, k, d=None): return self.map.get(k, d)

class LuaError(Exception): pass

def skip(s, i):
    while i < len(s):
        if s[i] in " \t\r\n": i += 1
        elif s.startswith("--[[", i):
            j = s.find("]]", i); i = len(s) if j < 0 else j + 2
        elif s.startswith("--", i):
            j = s.find("\n", i); i = len(s) if j < 0 else j
        else: break
    return i

def parse_value(s, i):
    i = skip(s, i)
    if i >= len(s): raise LuaError("fim inesperado")
    c = s[i]
    if c == "{": return parse_table(s, i)
    if c in "\"'":
        q, j, out = c, i + 1, []
        while j < len(s) and s[j] != q:
            if s[j] == "\\" and j + 1 < len(s):
                out.append({"n": "\n", "t": "\t"}.get(s[j + 1], s[j + 1])); j += 2
            else: out.append(s[j]); j += 1
        return "".join(out), j + 1
    m = re.compile(r'-?\s*\d+(\.\d+)?').match(s, i)
    if m and (c.isdigit() or c == "-"):
        j = m.end()
        rest = skip(s, j)
        if rest < len(s) and s[rest] in "+-*/(" : raise LuaError("expressao")
        return float(m.group(0).replace(" ", "")) if "." in m.group(0) else int(m.group(0).replace(" ", "")), j
    m = re.compile(r'[A-Za-z_][A-Za-z_0-9\.]*').match(s, i)
    if m:
        j = m.end(); w = m.group(0)
        k = skip(s, j)
        if k < len(s) and s[k] in "(+-*/": raise LuaError("expressao/chamada")
        return {"true": True, "false": False, "nil": None}.get(w, w), j
    raise LuaError("valor invalido: " + s[i:i + 30])

def parse_table(s, i):
    t = T(); i += 1
    while True:
        i = skip(s, i)
        if i >= len(s): raise LuaError("tabela aberta")
        if s[i] == "}": return t, i + 1
        if s[i] == ",": i += 1; continue
        m = re.compile(r'([A-Za-z_][A-Za-z_0-9]*)\s*=(?!=)').match(s, i)
        if m:
            v, i = parse_value(s, m.end()); t.map[m.group(1)] = v
        else:
            v, i = parse_value(s, i); t.list.append(v)

def parse_monster(text):
    out = {}
    for m in re.finditer(r'^monster\.([A-Za-z_]+)\s*=\s*', text, re.M):
        try:
            v, _ = parse_value(text, m.end()); out[m.group(1)] = v
        except LuaError:
            out.setdefault("_erros", []).append(m.group(1))
    return out

# ---------------------------------------------------------------- dados do servidor
sys.path.insert(0, os.path.join(ROOT, "tools/outfit-import"))
import xml.etree.ElementTree as ET
import gerar_itens_otb as g

def load_items():
    names = {}
    for el in ET.parse(os.path.join(ROOT, "data/items/items.xml")).getroot().findall("item"):
        n = (el.get("name") or "").lower()
        if not n: continue
        ids = [int(el.get("id"))] if "id" in el.attrib else range(int(el.get("fromid")), int(el.get("toid")) + 1)
        for i in ids:
            if not 20000 < i < 20100: names.setdefault(n, []).append(i)
    return names
ITEMS = load_items()
OTB = g.parse_items(open(os.path.join(ROOT, "data/items/items.otb"), "rb").read())
BY_CLIENT = {}
for _k, _f, sid, cid in OTB:
    if cid: BY_CLIENT.setdefault(cid, []).append(sid)

def item_by_canary_id(i):
    if i in BY_CLIENT and i <= 11703: return BY_CLIENT[i][0]
    if 10478 <= i <= 23725 and (i + 1226) in BY_CLIENT: return BY_CLIENT[i + 1226][0]
    return None

def item_by_name(n):
    ids = ITEMS.get(n.lower())
    if not ids: return None
    old = [i for i in ids if i <= 12620]
    return (old or ids)[0]

# monsterId (bestiario): mantem o id ja gravado no XML do Canary; monstros novos recebem o proximo livre (>= 781)
_BID = {}
_BID_USED = set()
for _f in glob.glob(os.path.join(ROOT, "data/monster/**/*.xml"), recursive=True):
    _m = re.search(r'<monster[^>]*monsterId="(\d+)"', open(_f, encoding="utf-8", errors="ignore").read(600))
    if _m:
        _BID_USED.add(int(_m.group(1)))
        _n = re.search(r'<monster[^>]*name="([^"]+)"', open(_f, encoding="utf-8", errors="ignore").read(600))
        if _n and "Canary" in _f: _BID[_n.group(1)] = int(_m.group(1))
def bestiary_id(name):
    if name not in _BID:
        n = max(_BID_USED | {780}) + 1
        _BID[name] = n; _BID_USED.add(n)
    return str(_BID[name])

SERVER_MONSTERS = {n.lower() for n in re.findall(r'<monster name="([^"]+)"', open(os.path.join(ROOT, "data/monster/monsters.xml"), encoding="utf-8", errors="ignore").read())}

# ---------------------------------------------------------------- tabelas de nomes
COMBAT = {"COMBAT_PHYSICALDAMAGE": "physical", "COMBAT_ENERGYDAMAGE": "energy", "COMBAT_EARTHDAMAGE": "earth", "COMBAT_FIREDAMAGE": "fire",
          "COMBAT_LIFEDRAIN": "lifedrain", "COMBAT_MANADRAIN": "manadrain", "COMBAT_DROWNDAMAGE": "drown", "COMBAT_ICEDAMAGE": "ice",
          "COMBAT_HOLYDAMAGE": "holy", "COMBAT_DEATHDAMAGE": "death", "COMBAT_HEALING": "healing", "COMBAT_UNDEFINEDDAMAGE": "undefined"}
CONDITION = {"CONDITION_POISON": "poisoncondition", "CONDITION_FIRE": "firecondition", "CONDITION_ENERGY": "energycondition",
             "CONDITION_DROWN": "drowncondition", "CONDITION_FREEZING": "freezecondition", "CONDITION_CURSED": "cursecondition",
             "CONDITION_DAZZLED": "dazzlecondition"}
MELEE_COND = {"CONDITION_POISON": "poison", "CONDITION_FIRE": "fire", "CONDITION_ENERGY": "energy", "CONDITION_DROWN": "drown",
              "CONDITION_FREEZING": "freeze", "CONDITION_CURSED": "curse", "CONDITION_DAZZLED": "dazzle"}
ELEMENT = {"COMBAT_PHYSICALDAMAGE": "physicalPercent", "COMBAT_ENERGYDAMAGE": "energyPercent", "COMBAT_EARTHDAMAGE": "earthPercent",
           "COMBAT_FIREDAMAGE": "firePercent", "COMBAT_LIFEDRAIN": "lifeDrainPercent", "COMBAT_MANADRAIN": "manaDrainPercent",
           "COMBAT_DROWNDAMAGE": "drownPercent", "COMBAT_ICEDAMAGE": "icePercent", "COMBAT_HOLYDAMAGE": "holyPercent",
           "COMBAT_DEATHDAMAGE": "deathPercent", "COMBAT_HEALING": "healingPercent"}
IMMUNITY = {"physical": "physical", "energy": "energy", "fire": "fire", "earth": "earth", "poison": "earth", "ice": "ice", "holy": "holy",
            "death": "death", "drown": "drown", "lifedrain": "lifedrain", "manadrain": "manadrain", "paralyze": "paralyze",
            "outfit": "outfit", "drunk": "drunk", "invisible": "invisible"}
MAGIC = {"DRAWBLOOD": "redspark", "LOSEENERGY": "bluebubble", "POFF": "poff", "BLOCKHIT": "yellowspark", "EXPLOSIONAREA": "explosionarea",
         "EXPLOSIONHIT": "explosion", "FIREAREA": "firearea", "YELLOW_RINGS": "yellowbubble", "GREEN_RINGS": "greenbubble",
         "HITAREA": "blackspark", "TELEPORT": "teleport", "ENERGYHIT": "energy", "MAGIC_BLUE": "blueshimmer", "MAGIC_RED": "redshimmer",
         "MAGIC_GREEN": "greenshimmer", "HITBYFIRE": "fire", "HITBYPOISON": "greenspark", "MORTAREA": "mortarea", "SOUND_GREEN": "greennote",
         "SOUND_RED": "rednote", "POISONAREA": "poison", "SOUND_YELLOW": "yellownote", "SOUND_PURPLE": "purplenote", "SOUND_BLUE": "bluenote",
         "SOUND_WHITE": "whitenote", "BUBBLES": "bubbles", "CRAPS": "dice", "GIFT_WRAPS": "giftwraps", "FIREWORK_YELLOW": "yellowfirework",
         "FIREWORK_RED": "redfirework", "FIREWORK_BLUE": "bluefirework", "STUN": "stun", "SLEEP": "sleep", "WATERCREATURE": "watercreature",
         "GROUNDSHAKER": "groundshaker", "HEARTS": "hearts", "FIREATTACK": "fireattack", "ENERGYAREA": "energyarea", "SMALLCLOUDS": "smallclouds",
         "HOLYDAMAGE": "holydamage", "BIGCLOUDS": "bigclouds", "ICEAREA": "icearea", "ICETORNADO": "icetornado", "ICEATTACK": "iceattack",
         "STONES": "stones", "SMALLPLANTS": "smallplants", "CARNIPHILA": "carniphila", "PURPLEENERGY": "purpleenergy",
         "YELLOWENERGY": "yellowenergy", "HOLYAREA": "holyarea", "BIGPLANTS": "bigplants", "CAKE": "cake", "GIANTICE": "giantice",
         "WATERSPLASH": "watersplash", "PLANTATTACK": "plantattack", "ASSASSIN": "assassin", "BLOODYSTEPS": "bloodysteps",
         "YALAHARIGHOST": "yalaharighost", "BATS": "bats", "SMOKE": "smoke", "INSECTS": "insects", "DRAGONHEAD": "dragonhead"}
SHOOT = {"SPEAR", "BOLT", "ARROW", "FIRE", "ENERGY", "POISONARROW", "BURSTARROW", "THROWINGSTAR", "THROWINGKNIFE", "SMALLSTONE", "DEATH",
         "LARGEROCK", "SNOWBALL", "POWERBOLT", "POISON", "INFERNALBOLT", "HUNTINGSPEAR", "ENCHANTEDSPEAR", "REDSTAR", "GREENSTAR", "ROYALSPEAR",
         "SNIPERARROW", "ONYXARROW", "PIERCINGBOLT", "WHIRLWINDSWORD", "WHIRLWINDAXE", "WHIRLWINDCLUB", "ETHEREALSPEAR", "ICE", "EARTH",
         "HOLY", "SUDDENDEATH", "FLASHARROW", "FLAMMINGARROW", "SHIVERARROW", "ENERGYBALL", "SMALLICE", "SMALLHOLY", "SMALLEARTH",
         "EARTHARROW", "EXPLOSION", "CAKE"}
RACES = {"blood", "venom", "undead", "fire", "energy"}

def area_effect(v):
    n = MAGIC.get(str(v).replace("CONST_ME_", ""))
    return n
def shoot_effect(v):
    n = str(v).replace("CONST_ANI_", "")
    return n.lower() if n in SHOOT else None

# ---------------------------------------------------------------- conversao
def b(v): return "1" if v else "0"
def i(v): return str(int(round(v)))
def attrs(d):
    return " ".join("%s=%s" % (k, quoteattr(str(v))) for k, v in d.items() if v is not None)

def spell_xml(t, tag, notes, defense=False):
    """uma entrada de attacks/defenses (T) -> xml, ou None"""
    name = t.get("name"); a = {}
    if name is None: return None
    if t.get("interval") is not None: a["interval"] = i(t.get("interval"))
    if t.get("chance") is not None: a["chance"] = i(min(100, max(0, t.get("chance"))))
    for src, dst in (("range", "range"), ("radius", "radius"), ("length", "length"), ("spread", "spread")):
        if t.get(src) is not None: a[dst] = i(t.get(src))
    if t.get("target") is not None: a["target"] = b(t.get("target"))
    mn, mx = t.get("minDamage"), t.get("maxDamage")
    if mn is not None: a["min"] = i(mn)
    if mx is not None: a["max"] = i(mx)
    inner = []
    eff = area_effect(t.get("effect")) if t.get("effect") else None
    shoot = shoot_effect(t.get("shootEffect")) if t.get("shootEffect") else None
    if shoot: inner.append('<attribute key="shootEffect" value="%s"/>' % shoot)
    if eff: inner.append('<attribute key="areaEffect" value="%s"/>' % eff)

    if name == "melee":
        a = {k: v for k, v in a.items() if k in ("interval", "chance", "min", "max")}
        c = t.get("condition")
        if isinstance(c, T) and c.get("type") in MELEE_COND:
            total = c.get("totalDamage") or c.get("damage") or 0
            if total:
                a[MELEE_COND[c.get("type")]] = i(max(1, abs(total) // 10))
                if c.get("interval"): a["tick"] = i(c.get("interval"))
        inner = []
        return "<%s name=\"melee\" %s/>" % (tag, attrs(a))
    if name == "combat":
        ctype = t.get("type")
        if ctype in COMBAT: a_name = COMBAT[ctype]
        else: notes.append("combat %s" % ctype); return None
        if a_name == "healing" and not defense: pass
    elif name == "condition":
        ctype = t.get("type")
        if ctype in CONDITION: a_name = CONDITION[ctype]
        else: notes.append("condition %s" % ctype); return None
    elif name in ("firefield", "poisonfield", "energyfield"): a_name = name
    elif name == "speed":
        a_name = "speed"
        sc = t.get("speedChange")
        if sc is None and isinstance(t.get("speed"), T): sc = t.get("speed").get("min")
        if sc is None: return None
        a = {k: v for k, v in a.items() if k not in ("min", "max")}
        a["speedchange"] = i(sc)
        a["duration"] = i(t.get("duration") or 10000)
    elif name == "invisible":
        a_name = "invisible"; a = {k: v for k, v in a.items() if k not in ("min", "max")}; a["duration"] = i(t.get("duration") or 10000)
    elif name == "drunk":
        a_name = "drunk"; a = {k: v for k, v in a.items() if k not in ("min", "max")}; a["duration"] = i(t.get("duration") or 10000)
    elif name == "outfit":
        a_name = "outfit"; a = {k: v for k, v in a.items() if k not in ("min", "max")}; a["duration"] = i(t.get("duration") or 10000)
        sub = None
        if t.get("monster") and str(t.get("monster")).lower() in SERVER_MONSTERS: sub = '<outfit monster=%s/>' % quoteattr(str(t.get("monster")))
        elif t.get("item"): sub = '<outfit item="%d"/>' % t.get("item")
        if not sub: notes.append("outfit"); return None
        inner.insert(0, sub)
    else:
        notes.append(name); return None
    if defense and a_name == "healing":
        a["self"] = "1"
    body = "".join("\n      " + x for x in inner)
    return "<%s name=\"%s\" %s%s" % (tag, a_name, attrs(a), (">" + body + "\n    </%s>" % tag) if inner else "/>")

def loot_xml(lst, ind, stats):
    out = []
    for e in lst:
        if not isinstance(e, T): continue
        sid = None
        if e.get("name"): sid = item_by_name(str(e.get("name")))
        elif e.get("id"): sid = item_by_canary_id(int(e.get("id")))
        stats["total"] += 1
        if not sid:
            stats["missing"].append(str(e.get("name") or e.get("id"))); continue
        stats["found"] += 1
        a = {"id": sid}
        if e.get("maxCount"): a["countmax"] = i(max(1, min(100, e.get("maxCount"))))
        a["chance"] = i(min(100000, max(1, e.get("chance") or 100000)))
        child = e.get("child")
        if isinstance(child, T) and child.list:
            inside = loot_xml(child.list, ind + "  ", stats)
            if inside:
                out.append("%s<item %s>\n%s  <inside>\n%s\n%s  </inside>\n%s</item>" % (ind, attrs(a), ind, inside, ind, ind))
                continue
        out.append("%s<item %s/>" % (ind, attrs(a)))
    return "\n".join(out)

def convert(text, name_override=None):
    m = parse_monster(text)
    if m.get("_erros"): return None, "nao entendi: " + ",".join(m["_erros"])
    name = re.search(r'createMonsterType\("([^"]+)"\)', text).group(1)
    notes, lootstats = [], {"total": 0, "found": 0, "missing": []}
    outfit = m.get("outfit")
    if not isinstance(outfit, T) or not outfit.get("lookType"): return None, "sem outfit"
    race = m.get("race", "blood")
    if race not in RACES: race = "blood"
    health = m.get("health", 100); maxh = m.get("maxHealth", health)
    corpse = m.get("corpse", 0)
    if corpse:
        corpse = item_by_canary_id(int(corpse))
        if not corpse: return None, "corpo sem equivalente"
    L = []
    L.append('<?xml version="1.0" encoding="UTF-8"?>')
    L.append("<monster %s>" % attrs({"monsterId": bestiary_id(name), "name": name, "nameDescription": m.get("description") or name.lower(), "race": race,
             "experience": i(m.get("experience", 0)), "speed": i((m.get("speed") or 100) * 2), "manacost": i(m.get("manaCost", 0))}))
    L.append('  <health now="%s" max="%s"/>' % (i(health), i(maxh)))
    look = {"type": i(outfit.get("lookType")), "head": i(outfit.get("lookHead") or 0), "body": i(outfit.get("lookBody") or 0),
            "legs": i(outfit.get("lookLegs") or 0), "feet": i(outfit.get("lookFeet") or 0)}
    if outfit.get("lookAddons"): look["addons"] = i(outfit.get("lookAddons"))
    look["corpse"] = str(corpse or 0)
    L.append("  <look %s/>" % attrs(look))
    ct = m.get("changeTarget")
    L.append('  <targetchange interval="%s" chance="%s"/>' % (i(ct.get("interval") if isinstance(ct, T) and ct.get("interval") else 4000), i(ct.get("chance") if isinstance(ct, T) and ct.get("chance") else 0)))
    L.append('  <strategy attack="100" defense="0"/>')
    fl = m.get("flags") if isinstance(m.get("flags"), T) else T()
    flags = []
    for src, dst, kind in (("summonable", "summonable", "b"), ("attackable", "attackable", "b"), ("hostile", "hostile", "b"),
                           ("illusionable", "illusionable", "b"), ("convinceable", "convinceable", "b"), ("pushable", "pushable", "b"),
                           ("canPushItems", "canpushitems", "b"), ("canPushCreatures", "canpushcreatures", "b"), ("targetDistance", "targetdistance", "i"),
                           ("staticAttackChance", "staticattack", "i"), ("runHealth", "runonhealth", "i"), ("healthHidden", "hidehealth", "b")):
        v = fl.get(src)
        if v is None: continue
        flags.append('    <flag %s="%s"/>' % (dst, b(v) if kind == "b" else i(v)))
    lt = m.get("light")
    if isinstance(lt, T) and lt.get("level"):
        flags.append('    <flag lightlevel="%s"/>' % i(lt.get("level"))); flags.append('    <flag lightcolor="%s"/>' % i(lt.get("color") or 0))
    L.append("  <flags>"); L += flags; L.append("  </flags>")
    # ataques
    atts = []
    A = m.get("attacks")
    if isinstance(A, T):
        for e in A.list:
            if isinstance(e, T):
                x = spell_xml(e, "attack", notes)
                if x: atts.append("    " + x)
    L.append("  <attacks>"); L += atts; L.append("  </attacks>")
    D = m.get("defenses") if isinstance(m.get("defenses"), T) else T()
    defs = []
    for e in D.list:
        if isinstance(e, T):
            x = spell_xml(e, "defense", notes, defense=True)
            if x: defs.append("    " + x)
    L.append('  <defenses armor="%s" defense="%s">' % (i(D.get("armor") or 0), i(D.get("defense") or 0))) if defs else L.append('  <defenses armor="%s" defense="%s"/>' % (i(D.get("armor") or 0), i(D.get("defense") or 0)))
    if defs: L += defs; L.append("  </defenses>")
    # elementos
    els = []
    E = m.get("elements")
    if isinstance(E, T):
        for e in E.list:
            if isinstance(e, T) and e.get("type") in ELEMENT and e.get("percent"):
                els.append('    <element %s="%s"/>' % (ELEMENT[e.get("type")], i(e.get("percent"))))
    if els: L.append("  <elements>"); L += els; L.append("  </elements>")
    # imunidades
    imm = []
    I = m.get("immunities")
    if isinstance(I, T):
        for e in I.list:
            if not isinstance(e, T): continue
            on = e.get("combat") if e.get("combat") is not None else e.get("condition")
            if on is True and e.get("type") in IMMUNITY: imm.append('    <immunity %s="1"/>' % IMMUNITY[e.get("type")])
    if imm: L.append("  <immunities>"); L += imm; L.append("  </immunities>")
    # vozes
    V = m.get("voices")
    if isinstance(V, T) and V.list:
        L.append('  <voices interval="%s" chance="%s">' % (i(V.get("interval") or 5000), i(V.get("chance") or 10)))
        for e in V.list:
            if isinstance(e, T) and e.get("text"):
                L.append("    <voice sentence=%s yell=\"%s\"/>" % (quoteattr(str(e.get("text"))), b(e.get("yell"))))
        L.append("  </voices>")
    # summons
    S = m.get("summon")
    if isinstance(S, T) and isinstance(S.get("summons"), T):
        ss = []
        for e in S.get("summons").list:
            if isinstance(e, T) and e.get("name") and (str(e.get("name")).lower() in SERVER_MONSTERS):
                ss.append('    <summon name=%s interval="%s" chance="%s" max="%s"/>' % (quoteattr(str(e.get("name"))), i(e.get("interval") or 2000), i(e.get("chance") or 10), i(e.get("count") or 1)))
            elif isinstance(e, T): notes.append("summon %s" % e.get("name"))
        if ss:
            L.append('  <summons maxSummons="%s">' % i(S.get("maxSummons") or len(ss))); L += ss; L.append("  </summons>")
    # loot
    Lt = m.get("loot")
    if isinstance(Lt, T) and Lt.list:
        body = loot_xml(Lt.list, "    ", lootstats)
        if body: L.append("  <loot>"); L.append(body); L.append("  </loot>")
    L.append("</monster>")
    return "\n".join(L) + "\n", dict(notes=notes, loot=lootstats)

# ---------------------------------------------------------------- execucao
def safe(n): return re.sub(r'[\\/:*?"<>|]', "", n)

rows = list(csv.DictReader(open(os.path.join(HERE, "analise.csv"), encoding="utf-8-sig"), delimiter=";"))
chosen = [r for r in rows if r["nivel"][0] == "A" or (r["nivel"][0] == "B" and r["cat"].split("/")[0] not in ("quests", "raids", "bosses"))]
print("selecionados:", len(chosen))
done, failed, report = [], [], []
for r in chosen:
    text = open(os.path.join(CANARY, r["file"]), encoding="utf-8", errors="ignore").read()
    try:
        xml, info = convert(text)
    except (TypeError, ValueError, AttributeError, KeyError) as ex:
        failed.append((r["name"], "erro de conversao: %s" % ex)); continue
    if xml is None:
        failed.append((r["name"], info)); continue
    try:
        ET.fromstring(xml.encode("utf-8"))
    except ET.ParseError as ex:
        failed.append((r["name"], "xml invalido: %s" % ex)); continue
    done.append((r["name"], xml, info))
    ls = info["loot"]
    report.append((r["name"], r["cat"], len(info["notes"]), ls["found"], ls["total"], ";".join(sorted(set(info["notes"])))[:80], ";".join(ls["missing"][:4])))

print("convertidos:", len(done), "| falharam:", len(failed))
for n, why in failed[:15]: print("   falhou:", n, "->", why)
if DRY:
    sys.exit(0)

os.makedirs(OUT_DIR, exist_ok=True)
for n, xml, info in done:
    open(os.path.join(OUT_DIR, safe(n) + ".xml"), "w", encoding="utf-8", newline="\n").write(xml)
mp = os.path.join(ROOT, "data/monster/monsters.xml")
if not os.path.exists(mp + ".bak_pre_canary"):
    shutil.copy(mp, mp + ".bak_pre_canary")
text = open(mp, encoding="utf-8", errors="ignore").read()
text = re.sub(r"\n\s*<!--Canary-->.*?</monsters>", "\n</monsters>", text, flags=re.S) if "<!--Canary-->" in text else text
cut = text.rindex("</monsters>")
block = "\n\t<!--Canary-->\n" + "".join('<monster name=%s file="Canary/%s.xml"/>\n' % (quoteattr(n), safe(n)) for n, _, _ in sorted(done))
open(mp, "w", encoding="utf-8", newline="").write(text[:cut] + block + text[cut:])
with open(os.path.join(HERE, "convertidos.csv"), "w", newline="", encoding="utf-8-sig") as f:
    w = csv.writer(f, delimiter=";"); w.writerow(["nome", "categoria", "descartes", "loot_ok", "loot_total", "descartado", "loot_faltando"]); w.writerows(report)
print("gravado em", OUT_DIR)
