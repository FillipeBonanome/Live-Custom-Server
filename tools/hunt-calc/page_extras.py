"""Data of the 'Classes' and 'Sugestões' tabs of the page: element mix of each class, coverage of hunts by level and new hunt suggestions."""
import hunt_progression as P
import hunt_suggestions as S
import class_elements as CE
import huntlib as H


def compute(model, cfg, monsters, spawns, built, routes, index):
    """index: monster key -> position in the list of the page"""
    mons_idx = {i: monsters[k] for k, i in index.items()}
    sc = {}
    for s in spawns:
        sc[s["name"].lower()] = sc.get(s["name"].lower(), 0) + 1
    hunts = P.select_hunts(model, cfg, mons_idx, built, routes)
    classes = list(model["classes"])
    table = P.xp_table(model, cfg, mons_idx, hunts, classes)
    per_band, opts = S.coverage(model, cfg, mons_idx, hunts, table, P.GRID)
    gap_list, ref = S.gaps(per_band)
    sug, (cal, missing) = S.suggest(model, cfg, monsters, sc, hunts, [e["rt"] for e in hunts], mons_idx, S.targets_from_gaps(gap_list))
    for s in sug:
        for m in s["monsters"]:
            m["i"] = index[m["key"]]
            del m["key"]
    spells, n_spells, libs = CE.census()
    elements = {}
    for c in classes:
        tot = {e: spells[c].get(e, 0.0) + libs[c].get(e, 0.0) for e in CE.ELEMENTS}
        t = sum(tot.values()) or 1.0
        elements[c] = {"census": {e: tot[e] / t for e in CE.ELEMENTS}, "spells": n_spells.get(c, 0), "refs": round(t)}
    return {"elements": elements, "bands": per_band, "gaps": gap_list, "ref_density": ref, "opts": opts, "suggestions": sug, "missing": missing, "cal": cal}
