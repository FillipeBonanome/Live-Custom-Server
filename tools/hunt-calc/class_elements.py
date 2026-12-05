"""Damage of each class by element, estimated from the spells and libs of the server (and compared with the mix of model.json).

For every damage spell (data/spells/spells.xml + its script) the element is read from the COMBAT_*DAMAGE types used by the script,
and the spell is given to the vocations that can cast it. The custom classes define part of their elements in data/lib/37x-38x.lua,
so the references found there count too. This counts spells that deal each element (a proxy of the design of the class); it does not
weigh them by how much damage each one does.

  python class_elements.py     -> class_elements.json
"""
import json
import re
import xml.etree.ElementTree as ET
from collections import defaultdict

import huntlib as H

ELEMENTS = ("physical", "fire", "energy", "earth", "ice", "death", "holy", "drown")
BASE = {1: "Sorcerer", 5: "Sorcerer", 2: "Druid", 6: "Druid", 3: "Paladin", 7: "Paladin", 4: "Knight", 8: "Knight", 9: "Cleric", 10: "Cleric",
        11: "Necromancer", 12: "Necromancer", 13: "Assassin", 14: "Assassin", 15: "Berserker", 16: "Berserker", 17: "Archer", 18: "Archer",
        19: "Geomancer", 20: "Geomancer", 21: "Blood Mage", 22: "Blood Mage", 23: "Dragon Knight", 24: "Dragon Knight", 25: "Hydromancer",
        26: "Hydromancer", 27: "Monk", 28: "Monk", 29: "Bard", 30: "Bard", 31: "Spiritblade", 32: "Spiritblade"}
LIB = {"372": "Cleric", "373": "Necromancer", "374": "Assassin", "375": "Berserker", "376": "Archer", "378": "Geomancer", "379": "Blood Mage",
       "382": "Dragon Knight", "383": "Hydromancer", "384": "Paladin", "385": "Monk", "386": "Bard", "387": "Spiritblade"}
TOKEN = re.compile(r"COMBAT_(PHYSICAL|FIRE|ENERGY|EARTH|ICE|DEATH|HOLY|DROWN)DAMAGE")
STRING = re.compile(r"[\"'](physical|fire|energy|earth|ice|death|holy|drown)[\"']", re.I)


def census():
    base = H.ROOT / "data" / "spells"
    root = ET.parse(base / "spells.xml").getroot()
    spells = defaultdict(lambda: defaultdict(float))      # class -> element -> count
    n_spells = defaultdict(int)
    for sp in root:
        if sp.tag not in ("instant", "rune"):
            continue
        f = sp.get("value") or sp.get("script")
        if not f or sp.get("group") in ("healing", "support"):
            continue
        p = base / "scripts" / f
        if not p.exists():
            continue
        elems = {e.lower() for e in TOKEN.findall(p.read_text(encoding="utf-8", errors="replace"))}
        if not elems:
            continue
        classes = {BASE[int(v.get("id"))] for v in sp.findall("vocation") if v.get("id") and int(v.get("id")) in BASE}
        for c in classes:
            n_spells[c] += 1
            for e in elems:
                spells[c][e] += 1.0 / len(elems)
    libs = defaultdict(lambda: defaultdict(float))
    for f in (H.ROOT / "data" / "lib").glob("*.lua"):
        cls = LIB.get(f.name[:3])
        if not cls:
            continue
        t = f.read_text(encoding="utf-8", errors="replace")
        for e in TOKEN.findall(t):
            libs[cls][e.lower()] += 1
        for e in STRING.findall(t):
            libs[cls][e.lower()] += 1
    return spells, n_spells, libs


def main():
    model = H.load_model()
    spells, n_spells, libs = census()
    out = {}
    for c in model["classes"]:
        tot = {e: spells[c].get(e, 0.0) + libs[c].get(e, 0.0) for e in ELEMENTS}
        s = sum(tot.values()) or 1.0
        mix = model["classes"][c]["elements"]
        ms = sum(mix.values()) or 1.0
        out[c] = {"census": {e: round(tot[e] / s, 4) for e in ELEMENTS}, "model": {e: round(mix.get(e, 0) / ms, 4) for e in ELEMENTS},
                  "spells": n_spells.get(c, 0), "refs": round(s, 1)}
    (H.HERE / "class_elements.json").write_text(json.dumps(out, indent=1), encoding="utf-8")
    print(f"{'classe':14}{'spells':>7}{'refs':>6}   census (físico fogo energia terra gelo morte sagrado afog)   |  modelo")
    for c, v in out.items():
        print(f"{c:14}{v['spells']:>7}{v['refs']:>6}   " + " ".join(f"{v['census'][e]*100:4.0f}" for e in ELEMENTS) + "   |  " + " ".join(f"{v['model'][e]*100:4.0f}" for e in ELEMENTS))


if __name__ == "__main__":
    main()
