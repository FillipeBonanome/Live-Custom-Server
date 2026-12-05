"""Level progression: hours to gain each level hunting the best safe hunt, and which hunts are too strong or too weak.

At a level L a hunt is 'safe' when L >= its recommended level. The best safe hunt (highest XP/h) sets the pace:
hours for level L -> L+1 = (exp(L+1) - exp(L)) / XP per hour. XP/h is computed on a grid of levels and interpolated.

  python hunt_progression.py                 -> console summary + progression.csv + hunt_roles.csv
  python hunt_progression.py --class Knight
"""
import argparse
import csv
import math
import time

import numpy as np

import huntlib as H
import huntmap as HM
import route as RT

GRID = [1, 3, 5, 8, 10, 13, 16, 20, 25, 30, 35, 40, 50, 60, 70, 80, 90, 100, 115, 130, 150, 170, 190, 210, 240, 270, 300, 340, 380, 420, 480, 560]


def exp_for_level(lv):
    lv -= 1
    return (50 * lv ** 3 - 150 * lv ** 2 + 400 * lv) / 3


def select_hunts(model, cfg, mons, built, routes, min_spawns=8):
    """hunts used by the analyses: with a route, enough spawns, no test area and not mostly bosses; each gets its recommended level"""
    out = []
    for h, rt in zip(built, routes):
        if not rt or h["spawns"] < min_spawns or "area de test" in h.get("place", "").lower():
            continue
        if sum(m["count"] for m in h["monsters"] if m["mon"]["boss"]) * 4 > h["spawns"]:
            continue
        base = RT.evaluate_route(model, cfg, "Knight", 100, rt, mons)
        if not base or base["xp_lap"] <= 0:
            continue
        out.append({"h": h, "rt": rt, "rec": base["hunt_level"]})
    return out


def load_hunts(min_spawns=8):
    model = H.load_model()
    cfg, stages, monsters, prices = H.build_data()
    spawns = H.read_spawns(cfg)
    hunts = HM.build_hunts(spawns, monsters, cfg, min_spawns=4)
    gmap = HM.load_map(cfg)
    keys = sorted(monsters)
    idx = {k: i for i, k in enumerate(keys)}
    mons = {i: monsters[k] for k, i in idx.items()}
    routes = RT.routes_for(hunts, gmap, idx)
    return model, cfg, mons, select_hunts(model, cfg, mons, hunts, routes, min_spawns)


def interp(levels, values, x):
    return float(np.interp(x, levels, values))


def xp_table(model, cfg, mons, hunts, classes):
    """xp/h of every hunt on GRID (geometric mean over `classes`)"""
    table = np.zeros((len(hunts), len(GRID)))
    for i, e in enumerate(hunts):
        for j, lvl in enumerate(GRID):
            vals = [max(RT.evaluate_route(model, cfg, c, lvl, e["rt"], mons)["xp_h"], 1.0) for c in classes]
            table[i, j] = math.exp(sum(math.log(v) for v in vals) / len(vals))
    return table


def progression(hunts, table, max_level=400):
    """best safe hunt per level -> (rows, best_xp, best_id, levels without a safe hunt)"""
    levels = np.array(GRID, dtype=float)
    rec = np.array([e["rec"] for e in hunts])
    logt = np.log(table)
    best_xp, best_id, no_hunt = {}, {}, set()
    for L in range(1, max_level + 1):
        ok = np.flatnonzero(rec <= L)
        if len(ok) == 0:
            ok = np.array([int(rec.argmin())])      # nothing safe yet: the easiest hunt
            no_hunt.add(L)
        lv, k = max((float(np.interp(L, levels, logt[k])), int(k)) for k in ok)
        best_xp[L], best_id[L] = math.exp(lv), k
    rows, cum = [], 0.0
    for L in range(1, max_level):
        hours = (exp_for_level(L + 1) - exp_for_level(L)) / best_xp[L]
        cum += hours
        h = hunts[best_id[L]]["h"]
        rows.append({"level": L, "xp_h": best_xp[L], "hours": hours, "cum_hours": cum, "hunt_id": h["id"], "hunt": h["name"],
                     "rec": round(hunts[best_id[L]]["rec"]), "no_safe_hunt": int(L in no_hunt)})
    return rows, best_xp, best_id, no_hunt


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--class", dest="vocation", default=None, help="one class; default = geometric mean of all")
    ap.add_argument("--max-level", type=int, default=400)
    args = ap.parse_args()
    t0 = time.time()
    model, cfg, mons, hunts = load_hunts()
    classes = [args.vocation] if args.vocation else list(model["classes"])
    print(f"{len(hunts)} hunts, {len(classes)} class(es), {len(GRID)} levels...", flush=True)
    table = xp_table(model, cfg, mons, hunts, classes)
    print(f"evaluated in {time.time() - t0:.0f}s", flush=True)
    levels = np.array(GRID, dtype=float)
    rec = np.array([e["rec"] for e in hunts])
    rows, best_xp, best_id, no_hunt = progression(hunts, table, args.max_level)
    with open("progression.csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)

    print("\nPROGRESSAO (melhor hunt segura, media das classes)" if len(classes) > 1 else f"\nPROGRESSAO ({classes[0]})")
    print(f"{'level':>5} {'xp/h':>13} {'h p/ level':>11} {'acumulado':>10}  melhor hunt (level rec.)")
    for L in (2, 5, 8, 10, 15, 20, 30, 40, 50, 60, 80, 100, 120, 150, 180, 200, 250, 300, 350, 399):
        r = rows[L - 1]
        flag = "  *sem hunt segura*" if r["no_safe_hunt"] else ""
        print(f"{L:>5} {r['xp_h']:>13,.0f} {r['hours']:>11.2f} {r['cum_hours']:>9.0f}h  {r['hunt'][:42]} ({r['rec']}){flag}")

    # smooth trend of hours per level to flag anomalies
    L_arr = np.array([r["level"] for r in rows if r["level"] >= 8])
    h_arr = np.array([r["hours"] for r in rows if r["level"] >= 8])
    b, a = np.polyfit(np.log10(L_arr), np.log10(h_arr), 1)
    print(f"\ntendência: horas por level crescem ~ level^{b:.2f}; hoje de 100 a 200: {rows[99]['hours']:.2f}h -> {rows[199]['hours']:.2f}h por level")
    anomalies = []
    for r in rows:
        if r["level"] < 8:
            continue
        ratio = r["hours"] / 10 ** (a + b * math.log10(r["level"]))
        r["trend_ratio"] = ratio
    spikes = [r for r in rows if r["level"] >= 8 and r["trend_ratio"] > 1.6]
    dips = [r for r in rows if r["level"] >= 8 and r["trend_ratio"] < 0.55]
    def ranges(lst):
        out, start, prev = [], None, None
        for r in lst:
            if start is None:
                start = prev = r["level"]
            elif r["level"] <= prev + 2:
                prev = r["level"]
            else:
                out.append((start, prev)); start = prev = r["level"]
        if start is not None:
            out.append((start, prev))
        return out
    print("faixas LENTAS (horas por level > 1,6x a tendência):", ranges(spikes))
    print("faixas RAPIDAS (< 0,55x a tendência):", ranges(dips))
    print("levels sem hunt segura:", ranges([{"level": L} for L in sorted(no_hunt)]) if no_hunt else "nenhum")
    # best-hunt changes
    prev, stretch = None, []
    for r in rows:
        if r["hunt_id"] != prev:
            stretch.append([r["level"], r["level"], r["hunt_id"], r["hunt"]]); prev = r["hunt_id"]
        else:
            stretch[-1][1] = r["level"]
    print("\nhunts que são a melhor em alguma faixa de level (faixa maior que 5 levels):")
    for s0, s1, hid, name in stretch:
        if s1 - s0 >= 5:
            print(f"  levels {s0:>3}-{s1:<3}  #{hid} {name[:60]}")

    # roles of every hunt: relative to the best at the same level
    role_rows = []
    for i, e in enumerate(hunts):
        lo = max(1, math.ceil(e["rec"]))
        span = [L for L in range(lo, min(args.max_level, int(lo * 2) + 5) + 1)]
        if not span:
            continue
        ratios = [interp(levels, np.log(table[i]), L) for L in span]
        rr = [math.exp(v - math.log(best_xp[L])) for v, L in zip(ratios, span)]
        role_rows.append({"id": e["h"]["id"], "name": e["h"]["name"], "rec": round(e["rec"]), "best_at_levels": sum(1 for L in range(1, args.max_level) if best_id[L] == i),
                          "ratio_at_rec": rr[0], "ratio_max": max(rr), "ratio_mean": sum(rr) / len(rr), "spawns": e["h"]["spawns"], "tp": 1 if e["h"]["entrances"] else 0})
    with open("hunt_roles.csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.DictWriter(f, fieldnames=list(role_rows[0]))
        w.writeheader()
        w.writerows(role_rows)
    dom = sorted(role_rows, key=lambda r: -r["best_at_levels"])[:12]
    dead = sorted([r for r in role_rows if r["ratio_max"] < 0.45], key=lambda r: r["ratio_max"])
    print(f"\nhunts dominantes (melhor hunt em mais levels):")
    for r in dom:
        if r["best_at_levels"]:
            print(f"  #{r['id']:>3} lvl {r['rec']:>3}: melhor em {r['best_at_levels']:>3} levels  {r['name'][:55]}")
    print(f"\n{len(dead)} hunts NUNCA passam de 45% da melhor hunt do mesmo level (nas faixas em que estão disponíveis). As mais fracas:")
    for r in dead[:15]:
        print(f"  #{r['id']:>3} lvl {r['rec']:>3}  max {r['ratio_max']*100:>3.0f}% da melhor  {r['name'][:55]}")
    print(f"\ntempo total: {time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
