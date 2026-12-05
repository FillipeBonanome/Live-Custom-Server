"""Which hunts are strong and which are weak for the level they ask.

Every hunt is evaluated at its own recommended level (the level at which it becomes 'safe'), as the geometric mean of the
16 classes, so the result does not depend on one class. XP/h and gold/h are then compared with the trend of all hunts
(log-log fit against the recommended level): index 1.0 = normal for that level, 2.0 = twice as rewarding, 0.5 = half.

  python hunt_balance.py                 -> console tables + hunt_balance.csv
  python hunt_balance.py --min-spawns 12 --top 20
"""
import argparse
import csv
import math

import numpy as np

import huntlib as H
import huntmap as HM
import route as RT


def gmean(values):
    return math.exp(sum(math.log(max(v, 1e-9)) for v in values) / len(values))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--min-spawns", type=int, default=8)
    ap.add_argument("--top", type=int, default=15)
    args = ap.parse_args()

    model = H.load_model()
    cfg, stages, monsters, prices = H.build_data()
    spawns = H.read_spawns(cfg)
    hunts = HM.build_hunts(spawns, monsters, cfg, min_spawns=4)
    gmap = HM.load_map(cfg)
    keys = sorted(monsters)
    idx = {k: i for i, k in enumerate(keys)}
    mons = {i: monsters[k] for k, i in idx.items()}
    routes = RT.routes_for(hunts, gmap, idx)

    rows = []
    for h, rt in zip(hunts, routes):
        if not rt or h["spawns"] < args.min_spawns:
            continue
        boss = sum(m["count"] for m in h["monsters"] if m["mon"]["boss"])
        if boss * 4 > h["spawns"]:
            continue
        base = RT.evaluate_route(model, cfg, "Knight", 100, rt, mons)
        if not base or base["xp_lap"] <= 0:
            continue
        level = max(1, math.ceil(base["hunt_level"]))
        per = [RT.evaluate_route(model, cfg, c, level, rt, mons) for c in model["classes"]]
        rows.append({
            "id": h["id"], "name": h["name"], "tp": 1 if h["entrances"] else 0, "z": h["z"], "x": h["center"][0], "y": h["center"][1],
            "spawns": h["spawns"], "stops": len(rt["stops"]), "level": level,
            "xp_h": gmean([e["xp_h"] for e in per]), "gold_h": gmean([max(e["gold_h"], 1) for e in per]),
            "net_h": gmean([max(e["net_h"], 1) for e in per]), "kills_h": gmean([e["kills_h"] for e in per]),
            "lap": gmean([e["period"] for e in per]), "limit": base["limit"], "top": h["top"],
        })
    x = np.log10([r["level"] for r in rows])
    out = {}
    for key in ("xp_h", "gold_h"):
        y = np.log10([max(r[key], 1) for r in rows])
        b, a = np.polyfit(x, y, 1)
        pred = a + b * x
        r2 = 1 - ((y - pred) ** 2).sum() / ((y - y.mean()) ** 2).sum()
        out[key] = (a, b, r2)
        for r, p in zip(rows, pred):
            r["idx_" + key[:-2]] = 10 ** (math.log10(max(r[key], 1)) - p)
    for r in rows:
        r["index"] = math.sqrt(r["idx_xp"] * r["idx_gold"])
    print(f"{len(rows)} hunts (>= {args.min_spawns} spawns, without boss hunts)")
    for key, (a, b, r2) in out.items():
        print(f"trend {key}: x{10 ** b:.2f} for every x10 of recommended level, R2 = {r2:.2f}")
    rows.sort(key=lambda r: -r["index"])
    with open("hunt_balance.csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)

    def show(title, lst):
        print(f"\n{title}\n{'#':>5} {'lvl':>4} {'xp/h':>11} {'gold/h':>10} {'idxXP':>6} {'idxG':>6} {'idx':>5} {'sp':>4} {'lap':>5} limit      name")
        for r in lst:
            print(f"{r['id']:>5} {r['level']:>4} {r['xp_h']:>11,.0f} {r['gold_h']:>10,.0f} {r['idx_xp']:>6.2f} {r['idx_gold']:>6.2f} {r['index']:>5.2f} {r['spawns']:>4} {r['lap']:>4.0f}s {r['limit']:<10} {r['name'][:60]}")
    show("MAIS FORTES (recompensa acima do esperado para o level)", rows[:args.top])
    show("MAIS FRACAS", rows[::-1][:args.top])


if __name__ == "__main__":
    main()
