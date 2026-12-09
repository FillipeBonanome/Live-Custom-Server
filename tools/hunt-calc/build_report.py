"""Builds hunt_calc.html: one self-contained page (data embedded) with the monster table (A) and the hunt analyser (B).
Class, level and pull are changed live in the page; the maths is a JS port of huntlib.py (checked by test_port.py).

  python build_report.py            -> tools/hunt-calc/hunt_calc.html
"""
import json
import sys
from pathlib import Path

import huntlib as H
import huntmap as HM
import route as RT
import maprender as MR
import page_extras as PE
import monster_levels as ML

TEMPLATE = Path(__file__).with_name("report_template.html")


def flat_loot(items, rate, names, parent=1.0, out=None):
    """full loot of a monster: [[item name, drop chance in % (with the loot rate), biggest stack]], most likely first"""
    if out is None:
        out = {}
    for it in items:
        p = parent * H.drop_probability(it["chance"], rate)
        nm = names.get(it["id"], "#" + str(it["id"]))
        old = out.get(nm)
        out[nm] = [nm, round(min(100.0, (old[1] if old else 0) + p * 100), 3), max(it["count"], old[2] if old else 1)]
        if it.get("inside"):
            flat_loot(it["inside"], rate, names, p, out)
    return out


def build_payload():
    model = H.load_model()
    cfg, stages, monsters, prices = H.build_data()
    levels = ML.compute_all()           # same formula as the server: used for monsters that are not in the hardcoded table yet
    item_names = H.read_item_names()
    for k, m in monsters.items():
        c = levels.get(k)
        if c:
            m["burst"], m["max_hit"] = c["burst"], c["max_hit"]
            if not m["has_level"]:
                m["level"], m["dps"] = c["level"], c["dps"]
    spawns = H.read_spawns(cfg)
    spawn_count = {}
    for s in spawns:
        spawn_count[s["name"].lower()] = spawn_count.get(s["name"].lower(), 0) + 1
    keys = sorted(monsters)
    index = {k: i for i, k in enumerate(keys)}
    icons, images = {}, [None] * 0
    try:
        icons = MR.monster_icons({k: monsters[k]["look"] for k in keys})
    except FileNotFoundError as e:
        print("no client files: pages without monster sprites and map images (" + str(e) + ")")
    mons = []
    for k in keys:
        m = monsters[k]
        mons.append({"n": m["name"], "lv": m["level"], "hp": m["hp"], "exp": m["exp"], "xp": round(m["xp_kill"], 4),
                     "g": round(m["gold_kill"], 4), "gc": round(m["coins_kill"], 4), "dps": m["dps"], "el": m["elements"], "kf": round(H.time_factor(model, m), 7), "hl": round(m["heal"], 6),
                     "ad": {e: round(v, 2) for e, v in m["attack_dps"].items()}, "ic": icons.get(k, ""), "b": int(m["boss"]), "sp": spawn_count.get(k, 0), "np": len(m["unpriced"]),
                     "loot": m["top_loot"][:4], "unp": [u[0] for u in m["unpriced"][:6]],
                     "bu": round(m.get("burst", 0)), "mh": round(m.get("max_hit", 0)), "nl": int(not m["has_level"]), "cn": int(m["file"].startswith("Canary/")),
                     "lt": sorted(flat_loot(m["loot"], cfg["rateLoot"], item_names).values(), key=lambda x: -x[1])})
    hunts = []
    built = HM.build_hunts(spawns, monsters, cfg, min_spawns=4)
    routes = RT.routes_for(built, HM.load_map(cfg), index)
    try:
        images = MR.render_hunts(routes, cfg)
    except FileNotFoundError:
        images = [None] * len(routes)
    for h, rt, im in zip(built, routes, images):
        if rt is not None:
            rt["img"] = im
        hunts.append({"rt": rt, "top": h["top"], "id": h["id"], "nm": h["custom"] or h.get("place", ""), "named": 1 if h["custom"] else 0, "zr": list(h["zrange"]), "en": [list(e[:3]) for e in h.get("entrances", [])][:3], "z": h["z"], "c": h["center"][:2], "bb": h["bbox"], "sp": h["spawns"],
                      "m": [[index[m["mon"]["name"].lower()], m["count"], round(m["spawntime"])] for m in h["monsters"]]})
    extras = PE.compute(model, cfg, monsters, spawns, built, routes, index)
    return {"extras": extras, "model": model, "cfg": {"rateExperience": cfg["rateExperience"], "rateLoot": cfg["rateLoot"],
                                    "rateMonsterHealth": cfg["rateMonsterHealth"]},
            "monsters": mons, "hunts": hunts, "built": __import__("datetime").datetime.now().strftime("%d/%m/%Y %H:%M")}


def main():
    payload = build_payload()
    html = TEMPLATE.read_text(encoding="utf-8").replace("/*DATA*/null", json.dumps(payload, separators=(",", ":"), ensure_ascii=False))
    out = Path(__file__).with_name("hunt_calc.html")
    out.write_text(html, encoding="utf-8")
    print(f"{out}  ({out.stat().st_size // 1024} KB, {len(payload['monsters'])} monsters, {len(payload['hunts'])} hunts)")


if __name__ == "__main__":
    main()
