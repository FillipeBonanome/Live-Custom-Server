"""How much DPS each class needs (or could lose) to reach the average XP/h and gold/h of all classes.

For each class the best 5 safe hunts at levels 50, 100, 150, 200 and 300 are compared with the geometric mean of all classes
(fixed at today's values); the DPS of the class (dps1 and dps5 of model.json) is scaled until the geometric mean of the 5 levels is 1.00.

  python class_balance.py            -> console table + class_balance.csv
"""
import copy
import csv
import math

import huntlib as H
import route as RT
import hunt_progression as P

LEVELS = (50, 100, 150, 200, 300)


def gm(v):
    return math.exp(sum(math.log(max(x, 1e-9)) for x in v) / len(v))


def top5(model, cfg, mons, hunts, cls, level, key, pool=None):
    safe = pool if pool is not None else [e for e in hunts if e["rec"] <= level]
    vals = sorted(((RT.evaluate_route(model, cfg, cls, level, e["rt"], mons)[key], i) for i, e in enumerate(safe)), reverse=True)
    return sum(v for v, _ in vals[:5]) / 5


def main():
    model, cfg, mons, hunts = P.load_hunts()
    classes = list(model["classes"])
    base = {(c, L, k): top5(model, cfg, mons, hunts, c, L, k) for c in classes for L in LEVELS for k in ("xp_h", "gold_h")}
    ref = {(L, k): gm([base[(c, L, k)] for c in classes]) for L in LEVELS for k in ("xp_h", "gold_h")}

    def index(c, k, f):
        m = copy.deepcopy(model)
        m["classes"][c]["dps1"] *= f
        m["classes"][c]["dps5"] *= f
        return gm([top5(m, cfg, mons, hunts, c, L, k) / ref[(L, k)] for L in LEVELS])

    rows = []
    for c in classes:
        out = {"class": c}
        for k, tag in (("xp_h", "xp"), ("gold_h", "gold")):
            out["idx_" + tag] = index(c, k, 1.0)
            lo, hi = 0.3, 4.0
            for _ in range(14):
                mid = (lo * hi) ** 0.5
                if index(c, k, mid) < 1.0:
                    lo = mid
                else:
                    hi = mid
            out["f_" + tag] = (lo * hi) ** 0.5
        rows.append(out)
        print(f"{c:14} xp {out['idx_xp']:.2f} -> x{out['f_xp']:.2f} | gold {out['idx_gold']:.2f} -> x{out['f_gold']:.2f}", flush=True)
    with open("class_balance.csv", "w", newline="", encoding="utf-8-sig") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)


if __name__ == "__main__":
    main()
