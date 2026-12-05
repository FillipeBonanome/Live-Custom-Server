"""Strong / weak analysis of the hunts reached from ONE teleport room (default: the room at 494, 374, 10).

Every hunt is evaluated at its own recommended level (geometric mean of the 16 classes). Two comparisons:
- index vs the trend of ALL hunts of the map (1.0 = normal for that level, 2.0 = double),
- ratio vs the best hunt of the same room at the same level, and the progression using only this room.

  python hunt_room.py                     (room at 494, 374, 10)
  python hunt_room.py --at 434 309 10     (another room)
"""
import argparse
import csv
import math

import numpy as np

import huntlib as H
import huntmap as HM
import route as RT
import hunt_progression as P


def gm(values):
    return math.exp(sum(math.log(max(v, 1.0)) for v in values) / len(values))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--at", nargs=3, type=int, default=[494, 374, 10])
    args = ap.parse_args()
    model = H.load_model()
    cfg, stages, monsters, prices = H.build_data()
    spawns = H.read_spawns(cfg)
    gmap = HM.load_map(cfg)
    keys = sorted(monsters)
    idx = {k: i for i, k in enumerate(keys)}
    mons = {i: monsters[k] for k, i in idx.items()}
    classes = list(model["classes"])
    x0, y0, z0 = args.at
    hub = next((hb for hb in HM.find_hubs(gmap) if hb[0] == z0 and hb[1] <= x0 <= hb[3] and hb[2] <= y0 <= hb[4]), None)
    if not hub:
        raise SystemExit("no teleport room at that position")
    # the hub box may join two rooms (they are 30 tiles apart): keep teleports within 45 tiles of the given point
    def in_room(tp):
        return tp[2] == z0 and abs(tp[0] - x0) <= 45 and abs(tp[1] - y0) <= 45

    hunts = HM.build_hunts(spawns, monsters, cfg, min_spawns=1)
    routes = RT.routes_for(hunts, gmap, idx)

    def evaluate(h, rt):
        base = RT.evaluate_route(model, cfg, "Knight", 100, rt, mons)
        if not base or base["xp_lap"] <= 0:
            return None
        level = max(1, math.ceil(base["hunt_level"]))
        per = [RT.evaluate_route(model, cfg, c, level, rt, mons) for c in classes]
        return {"level": level, "xp_h": gm([e["xp_h"] for e in per]), "gold_h": gm([e["gold_h"] for e in per]), "net_h": gm([e["net_h"] for e in per]),
                "kills_h": gm([e["kills_h"] for e in per]), "lap": gm([e["period"] for e in per]), "limit": base["limit"]}

    # trend of the whole map (hunts with 8+ spawns, no boss hunts, no test area)
    pts = []
    room = []
    for h, rt in zip(hunts, routes):
        if not rt:
            continue
        tps = [t for t in h["entrances"] if in_room(t)]
        if tps:
            e = evaluate(h, rt)
            if e:
                room.append((h, rt, e, tps))
        if h["spawns"] < 8 or "area de test" in h.get("place", "").lower() or sum(m["count"] for m in h["monsters"] if m["mon"]["boss"]) * 4 > h["spawns"]:
            continue
        e = evaluate(h, rt)
        if e:
            pts.append(e)
    X = np.log10([p["level"] for p in pts])
    fit = {}
    for key in ("xp_h", "gold_h"):
        b, a = np.polyfit(X, np.log10([max(p[key], 1) for p in pts]), 1)
        fit[key] = (a, b)

    def trend(key, level):
        a, b = fit[key]
        return 10 ** (a + b * math.log10(level))

    rows = []
    for h, rt, e, tps in room:
        ix, ig = e["xp_h"] / trend("xp_h", e["level"]), e["gold_h"] / trend("gold_h", e["level"])
        rows.append({"id": h["id"], "name": h["name"], "level": e["level"], "spawns": h["spawns"], "stops": len(rt["stops"]), "xp_h": e["xp_h"], "gold_h": e["gold_h"],
                     "net_h": e["net_h"], "idx_xp": ix, "idx_gold": ig, "index": math.sqrt(ix * ig), "lap": e["lap"], "limit": e["limit"], "tp": f"{tps[0][0]},{tps[0][1]}",
                     "top": h["top"], "few": int(h["spawns"] < 8), "h": h, "rt": rt})
    rows.sort(key=lambda r: -r["index"])
    print(f"Sala em {x0},{y0},{z0}: {len(rows)} hunts alcançadas pelos teleports (tendência do mapa: {len(pts)} hunts)\n")
    print(f"{'#':>5} {'lvl':>4} {'xp/h':>11} {'gold/h':>10} {'idxXP':>6} {'idxG':>6} {'idx':>5} {'sp':>4} {'volta':>6} limite     hunt")
    for r in rows:
        flag = "  (poucos spawns)" if r["few"] else ""
        print(f"{r['id']:>5} {r['level']:>4} {r['xp_h']:>11,.0f} {r['gold_h']:>10,.0f} {r['idx_xp']:>6.2f} {r['idx_gold']:>6.2f} {r['index']:>5.2f} {r['spawns']:>4} {r['lap']:>5.0f}s {r['limit']:<10} {r['name'][:30]} - {r['top'][:38]}{flag}")

    # progression using only this room
    sub = [{"h": r["h"], "rt": r["rt"], "rec": float(r["level"])} for r in rows if not r["few"]]
    table = P.xp_table(model, cfg, mons, sub, classes)
    prog, best_xp, best_id, no_hunt = P.progression(sub, table, 400)
    print("\nPROGRESSÃO usando só esta sala (melhor hunt da sala disponível em cada level)")
    print(f"{'level':>5} {'xp/h':>12} {'h p/ level':>11} {'acum.':>7}  hunt")
    for L in (10, 15, 20, 30, 40, 50, 60, 80, 100, 120, 150, 180, 200, 250, 300, 350, 399):
        r = prog[L - 1]
        print(f"{L:>5} {r['xp_h']:>12,.0f} {r['hours']:>11.2f} {r['cum_hours']:>6.0f}h  {r['hunt'][:40]}{'  *sem hunt segura*' if r['no_safe_hunt'] else ''}")
    stretch, prev = [], None
    for r in prog:
        if r["hunt_id"] != prev:
            stretch.append([r["level"], r["level"], r["hunt_id"], r["hunt"]]); prev = r["hunt_id"]
        else:
            stretch[-1][1] = r["level"]
    print("\nmelhor hunt da sala por faixa de level:")
    for a_, b_, hid, name in stretch:
        if b_ - a_ >= 3 and a_ >= 8:
            print(f"  levels {a_:>3}-{b_:<3} #{hid} {name[:50]}")
    # ratio vs best in room
    levels = np.array(P.GRID, dtype=float)
    print("\nrazão vs a melhor hunt DA SALA no mesmo level (no level recomendado e no máximo ao longo da faixa):")
    out = []
    for i, r in enumerate(x for x in rows if not x["few"]):
        lo = max(1, r["level"])
        span = list(range(lo, min(400, lo * 2 + 5) + 1))
        rr = [math.exp(float(np.interp(L, levels, np.log(table[i]))) - math.log(best_xp[L])) for L in span]
        r["ratio_at_rec"], r["ratio_max"] = rr[0], max(rr)
    for r in sorted((x for x in rows if not x["few"]), key=lambda x: -x["ratio_max"]):
        print(f"  #{r['id']:>3} lvl {r['level']:>3}  no rec. {r['ratio_at_rec']*100:>4.0f}%  máx {r['ratio_max']*100:>4.0f}%  {r['name'][:30]}")
    with open("room_balance.csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.DictWriter(f, fieldnames=[k for k in rows[0] if k not in ("h", "rt")])
        w.writeheader()
        for r in rows:
            w.writerow({k: v for k, v in r.items() if k not in ("h", "rt")})


if __name__ == "__main__":
    main()
