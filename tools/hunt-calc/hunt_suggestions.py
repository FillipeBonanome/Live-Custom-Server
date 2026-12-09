"""Where the map lacks hunts by level, and suggestions of new hunts (monsters that are not bosses) to fill the gaps.

Coverage: hunts per band of recommended level and, for each level, how many safe hunts pay at least 70% of the best one.
Suggestions: for a target hunt level T the monsters whose level is about T / (pull factor), taken from the registry of monsters
(preferably the ones with no spawn on the map or few), with XP and gold per kill in line with the trend of the map, not too
resistant to the classes, without much fleeing / invisibility, never bosses.

  python hunt_suggestions.py          -> console summary
"""
import math

import numpy as np

import huntlib as H
import route as RT

BANDS = [(1, 10), (10, 20), (20, 30), (30, 40), (40, 50), (50, 60), (60, 70), (70, 80), (80, 90), (90, 100), (100, 120), (120, 140), (140, 160),
         (160, 180), (180, 200), (200, 225), (225, 250), (250, 300), (300, 350), (350, 400), (400, 500)]
# fallback targets (hunt levels) when the caller gives none; page_extras derives them from the gaps of the current map (targets_from_gaps)
TARGETS = [8, 12, 17, 22, 27, 188, 198, 210, 220, 262, 285, 310, 332, 365, 385, 410]
MAX_PER_BAND = 4
PULL_N = lambda t: 2.5 if t < 60 else 3 if t < 250 else 4 if t < 350 else 5      # monsters fighting together, as in doc 32
PULL_FACTOR = lambda t: PULL_N(t) ** 0.655
NOT_HUNT = ("trainer", "dummy", "training", "test", "magebomb", "target", "the ", "statue", "tile", "wall", "mad ", "hero ")


PATH_NOT_HUNT = ("boss", "arena", "trap", "rift", "dungeon", "summon", "ruthless", "quest creatures", "raid", "event")
KNOWN_BOSSES = {"demodras", "fire overlord", "deathbringer", "alezzo", "goshnar", "unbound defiler", "ferumbras", "orshabaal", "morgaroth", "ghazbaran", "zulazza",
                "the old widow", "massacre", "dracola", "apocalypse", "infernatil", "hellgorak", "gaz'haragoth", "lord of the elements", "annihilon", "plagirath", "ashmunrah", "mahrdis", "dipthrah", "omruc", "rahemos", "thalas", "vashresamun", "morguthis", "sir valorcrest", "the evil eye", "lethal lissy", "brutus bloodbeard"}


def boss_names():
    """monsters that are bosses of the server (MonsterAI.register) plus a few known ones; the monsters of boss/arena/quest folders are checked by path"""
    import re
    names = set(KNOWN_BOSSES)
    for f in (H.ROOT / "data" / "lib").glob("39*.lua"):
        names.update(n.lower() for n in re.findall(r'MonsterAI\.register\(\s*"([^"]+)"', f.read_text(encoding="utf-8", errors="replace")))
    return names


def gm(values):
    return math.exp(sum(math.log(max(v, 1.0)) for v in values) / len(values))


def coverage(model, cfg, mons, hunts, table, levels):
    """table: xp/h of every hunt on the grid levels (geometric mean of the classes)"""
    rec = np.array([e["rec"] for e in hunts])
    logt = np.log(table)
    grid = np.array(levels, dtype=float)
    per_band = [{"lo": lo, "hi": hi, "n": int(((rec >= lo) & (rec < hi)).sum())} for lo, hi in BANDS]
    opts = []
    for L in range(5, 401, 5):
        ok = np.flatnonzero(rec <= L)
        if not len(ok):
            opts.append({"level": L, "n": 0, "best": 0})
            continue
        vals = np.array([math.exp(float(np.interp(L, grid, logt[k]))) for k in ok])
        opts.append({"level": L, "n": int((vals >= 0.7 * vals.max()).sum()), "best": float(vals.max())})
    return per_band, opts


def gaps(per_band):
    """bands with clearly fewer hunts than their neighbours (less than 60% of the median density per 10 levels in 30-180)"""
    dens = [b["n"] / max(1, b["hi"] - b["lo"]) * 10 for b in per_band if 30 <= b["lo"] < 180]
    ref = float(np.median(dens))
    out = []
    for b in per_band:
        if b["lo"] >= 400:
            continue
        d = b["n"] / max(1, b["hi"] - b["lo"]) * 10
        if d < 0.6 * ref:
            out.append({"lo": b["lo"], "hi": b["hi"], "n": b["n"], "density": round(d, 1), "expected": round(ref * (b["hi"] - b["lo"]) / 10),
                        "ratio": round(d / ref, 2)})
    return out, ref


def targets_from_gaps(gap_list):
    """hunt levels to fill: for every band with too few hunts, as many evenly spread targets as hunts it lacks (at most MAX_PER_BAND, at least 1)"""
    out = []
    for g in gap_list:
        k = max(1, min(MAX_PER_BAND, g["expected"] - g["n"], (g["hi"] - g["lo"]) // 5))
        out += [int(round(g["lo"] + (i + 0.5) * (g["hi"] - g["lo"]) / k)) for i in range(k)]
    return sorted(set(out))


def fit(xs, ys):
    b, a = np.polyfit(np.log10(xs), np.log10(ys), 1)
    return lambda x: 10 ** (a + b * math.log10(max(x, 1)))


def suggest(model, cfg, monsters, spawn_count, hunts, routes, mons_idx, targets=None):
    """returns a list of suggested hunts. `mons_idx`: monster index -> monster dict (the same ones as the page)"""
    classes = list(model["classes"])
    # trend of the monsters of the map
    pool = [m for m in monsters.values() if not m["boss"] and m["exp"] > 0 and m["xp_kill"] > 0 and spawn_count.get(m["name"].lower(), 0) > 0 and m["has_level"]]
    xp_trend = fit([m["level"] for m in pool], [m["xp_kill"] for m in pool])
    gold_trend = fit([m["level"] for m in pool if m["gold_kill"] > 0], [m["gold_kill"] for m in pool if m["gold_kill"] > 0])
    # calibration of the route-free estimate against the route estimate, and trend of the hunts
    cal_pts, trend_pts = [], []
    for e, rt in zip(hunts, routes):
        h = e["h"]
        base = RT.evaluate_route(model, cfg, "Knight", 100, rt, mons_idx)
        if not base or base["xp_lap"] <= 0:
            continue
        L = max(1, math.ceil(base["hunt_level"]))
        rx = gm([RT.evaluate_route(model, cfg, c, L, rt, mons_idx)["xp_h"] for c in classes])
        rg = gm([RT.evaluate_route(model, cfg, c, L, rt, mons_idx)["gold_h"] for c in classes])
        sx = gm([max(H.evaluate_hunt(model, cfg, c, L, 3, h["monsters"])["xp_h"], 1) for c in classes])
        cal_pts.append(rx / sx)
        trend_pts.append((L, rx, rg))
    cal = float(np.median(cal_pts))
    hunt_xp = fit([p[0] for p in trend_pts], [p[1] for p in trend_pts])
    hunt_gold = fit([p[0] for p in trend_pts], [max(p[2], 1) for p in trend_pts])

    def mult(m):
        return min(H.resist_multiplier(model, c, m["elements"]) for c in classes)

    bosses = boss_names()

    def usable(m):
        n = m["name"].lower()
        path = m["file"].lower()
        return (not m["boss"] and n not in bosses and not any(w in path for w in PATH_NOT_HUNT) and m["exp"] > 0 and m["hp"] > 0
                and sum(m["attack_dps"].values()) > 0 and m["gold_kill"] > 0 and m["has_level"]
                and not any(n.startswith(x) or x in n for x in NOT_HUNT[:7]) and m["kf_tmp"] < 1.4)

    cands = []
    for k, m in monsters.items():
        m["kf_tmp"] = H.time_factor(model, m)
        if not usable(m):
            continue
        xi, gi = m["xp_kill"] / xp_trend(m["level"]), (m["gold_kill"] / gold_trend(m["level"]) if m["gold_kill"] > 0 else 0)
        mu = mult(m)
        score = -abs(math.log(max(xi, 1e-3) / 1.2)) - 0.5 * abs(math.log(max(gi, 0.05) / 1.1)) - (0.8 if mu < 0.5 else 0) + (0.35 if spawn_count.get(m["name"].lower(), 0) == 0 else 0)
        cands.append({"key": k, "m": m, "xi": xi, "gi": gi, "mu": mu, "score": score, "spawns": spawn_count.get(m["name"].lower(), 0)})
    out, used = [], set()
    from itertools import combinations

    def evaluate(mix, T):
        hm = [{"mon": c["m"], "count": n, "spawntime": 60} for c, n in mix]
        tot = sum(n for _, n in mix)
        pn = PULL_N(T)
        L = max(1, math.ceil(sum(c["m"]["level"] * n for c, n in mix) / tot * pn ** model["huntLevelExponent"]))
        xp = cal * gm([max(H.evaluate_hunt(model, cfg, c, L, pn, hm)["xp_h"], 1) for c in classes])
        gold = cal * gm([max(H.evaluate_hunt(model, cfg, c, L, pn, hm)["gold_h"], 1) for c in classes])
        return L, xp, gold, xp / hunt_xp(L), gold / hunt_gold(L), pn

    missing = []
    for T in (targets or TARGETS):
        lvl = T / PULL_FACTOR(T)
        win = [c for c in cands if 0.85 * lvl <= c["m"]["level"] <= 1.15 * lvl and c["key"] not in used and 0.6 <= c["xi"] <= 2.2 and 0.4 <= c["gi"] <= 2.0]
        win.sort(key=lambda c: -c["score"])
        win = win[:16]
        best = None
        options = [[(c, 40)] for c in win] + [[(a_, 28), (b_, 14)] for a_, b_ in combinations(win, 2)]
        for mix in options:
            L, xp, gold, ix, ig, pn = evaluate(mix, T)
            if abs(L - T) > 0.12 * T or ix < 0.8 or ig < 0.5 or ix > 2.0:
                continue
            obj = abs(math.log(ix / 1.15)) + 0.5 * abs(math.log(max(ig, 0.05) / 1.1)) + 0.1 * (len(mix) == 1)
            if best is None or obj < best[0]:
                best = (obj, mix, L, xp, gold, ix, ig, pn)
        if best is None:
            missing.append(T)
            continue
        _, mix, L, xp, gold, ix, ig, pn = best
        used.update(c["key"] for c, _ in mix)
        out.append({"target": T, "rec": L, "xp_h": xp, "gold_h": gold, "idx_xp": ix, "idx_gold": ig, "respawn": 60, "pull": pn,
                    "monsters": [{"key": c["key"], "name": c["m"]["name"], "count": n, "level": c["m"]["level"], "xp_kill": c["m"]["xp_kill"], "gold_kill": c["m"]["gold_kill"],
                                  "spawns_now": c["spawns"], "min_class_mult": round(c["mu"], 2)} for c, n in mix]})
    cal = (cal, missing)
    return out, cal
