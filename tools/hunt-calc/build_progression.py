"""Builds progressao.html: curve of hours per level and cumulative hours (best safe hunt at each level), per class,
and the hunts that are too strong or too weak for the content around them.

  python build_progression.py
"""
import datetime
import json
import math
from pathlib import Path

import numpy as np

import hunt_progression as P


def band_summary(hunts, table):
    levels = np.array(P.GRID, dtype=float)
    out = []
    for lo, hi in ((0, 50), (50, 100), (100, 150), (150, 200), (200, 250), (250, 300), (300, 350), (350, 500)):
        vals = []
        for i, e in enumerate(hunts):
            if lo <= e["rec"] < hi:
                L = max(1, math.ceil(e["rec"]))
                vals.append((math.exp(float(np.interp(L, levels, np.log(table[i])))), e))
        if vals:
            xs = sorted(v for v, _ in vals)
            best = max(vals, key=lambda t: t[0])
            out.append({"lo": lo, "hi": hi, "n": len(vals), "min": xs[0], "med": xs[len(xs) // 2], "max": xs[-1],
                        "best": f"#{best[1]['h']['id']} {best[1]['h']['name'][:40]} (lvl {best[1]['rec']:.0f})"})
    return out


def roles(hunts, table, best_xp, best_id, max_level=400):
    levels = np.array(P.GRID, dtype=float)
    out = []
    for i, e in enumerate(hunts):
        lo = max(1, math.ceil(e["rec"]))
        span = list(range(lo, min(max_level, int(lo * 2) + 5) + 1))
        if not span:
            continue
        rr = [math.exp(float(np.interp(L, levels, np.log(table[i]))) - math.log(best_xp[L])) for L in span]
        out.append({"id": e["h"]["id"], "name": e["h"]["name"], "rec": round(e["rec"]), "best_levels": sum(1 for L in range(1, max_level) if best_id[L] == i),
                    "max": max(rr), "at_rec": rr[0], "spawns": e["h"]["spawns"]})
    return out


def main():
    model, cfg, mons, hunts = P.load_hunts()
    names = {}
    series = {}
    all_classes = list(model["classes"])
    for label, cls in [("Média das classes", all_classes)] + [(c, [c]) for c in all_classes]:
        table = P.xp_table(model, cfg, mons, hunts, cls)
        rows, best_xp, best_id, no_hunt = P.progression(hunts, table, 400)
        for r in rows:
            names.setdefault(r["hunt_id"], r["hunt"])
        series[label] = {"xp": [round(r["xp_h"]) for r in rows], "h": [round(r["hours"], 4) for r in rows], "c": [round(r["cum_hours"], 2) for r in rows],
                         "id": [r["hunt_id"] for r in rows], "rec": [r["rec"] for r in rows], "nosafe": sorted(no_hunt)}
        if label == "Média das classes":
            bands = band_summary(hunts, table)
            rl = roles(hunts, table, best_xp, best_id)
    dominant = sorted([r for r in rl if r["best_levels"]], key=lambda r: -r["best_levels"])[:10]
    dead = sorted([r for r in rl if r["max"] < 0.45], key=lambda r: r["max"])[:20]
    payload = {"series": series, "names": names, "bands": bands, "dominant": dominant, "dead": dead, "n_dead": sum(1 for r in rl if r["max"] < 0.45),
               "n": len(rl), "built": datetime.datetime.now().strftime("%d/%m/%Y %H:%M"), "rate": cfg["rateExperience"]}
    tpl = Path(__file__).with_name("progression_template.html").read_text(encoding="utf-8")
    out = Path(__file__).with_name("progressao.html")
    out.write_text(tpl.replace("/*DATA*/null", json.dumps(payload, ensure_ascii=False, separators=(",", ":"))), encoding="utf-8")
    print(f"{out} ({out.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
