"""Option B: analyses hunts (groups of spawn points of the map) and estimates XP/h and gold/h for a class and level.

  python hunt_analyzer.py --rank --class Knight --level 100 --sort xp_h --top 15
  python hunt_analyzer.py --rank --class Druid --level 150 --monster "Dragon Lord"
  python hunt_analyzer.py --hunt 123 --class Knight --level 100            (detail of one hunt)
  python hunt_analyzer.py --rect 1000 1000 1040 1030 7 --class Paladin --level 80   (any area of the map)

A "hunt" is a cluster of spawn points of the same floor that are within --gap tiles of each other.
"""
import argparse
import sys

import json

import huntlib as H
import huntmap as HM


def fmt(n):
    return f"{n:,.0f}".replace(",", ".")


def hunts_in_rect(spawns, monsters, rect):
    x1, y1, x2, y2, z = rect
    sel = [s for s in spawns if s["z"] == z and x1 <= s["x"] <= x2 and y1 <= s["y"] <= y2]
    h = H.aggregate_groups([sel] if sel else [], monsters, ["custom area"], 1)
    for i in h:
        i["id"] = 0
        i["name"] = "custom area"
    return h


def row(hunt, model, cfg, vocation, level, pull):
    r = H.evaluate_hunt(model, cfg, vocation, level, pull, hunt["monsters"])
    return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--class", dest="vocation", default="Knight")
    ap.add_argument("--level", type=int, default=100)
    ap.add_argument("--pull", type=float, default=None)
    ap.add_argument("--link", type=int, default=None, help="walking distance (tiles) that joins two spawns in the same hunt (default 14 or hunts.json)")
    ap.add_argument("--legacy", action="store_true", help="old grouping by distance on the plane, without the map")
    ap.add_argument("--suggest", action="store_true", help="writes hunts_suggested.json (automatic hunts, to name and copy into hunts.json)")
    ap.add_argument("--min-spawns", type=int, default=6)
    ap.add_argument("--rank", action="store_true")
    ap.add_argument("--hunt", help="hunt id or part of its name")
    ap.add_argument("--rect", nargs=5, type=int, metavar=("X1", "Y1", "X2", "Y2", "Z"))
    ap.add_argument("--monster", help="only hunts that contain this monster")
    ap.add_argument("--sort", default="xp_h", choices=["xp_h", "gold_h", "net_h", "kills_h"])
    ap.add_argument("--top", type=int, default=15)
    ap.add_argument("--all-levels", action="store_true", help="also list hunts above the player level (unsafe)")
    args = ap.parse_args()

    model = H.load_model()
    if args.vocation not in model["classes"]:
        sys.exit("unknown class; choose one of: " + ", ".join(model["classes"]))
    pull = args.pull or model["defaultPull"]
    cfg, stages, monsters, prices = H.build_data()
    spawns = H.read_spawns(cfg)
    hunts = HM.build_hunts(spawns, monsters, cfg, args.link, args.min_spawns, args.legacy)
    if args.suggest:
        out = [{"name": "", "at": list(h["center"]), "info": f"{h['spawns']} spawns, floors {h['zrange'][0]}-{h['zrange'][1]}: {h['top']}"} for h in hunts]
        (H.HERE / "hunts_suggested.json").write_text(json.dumps({"hunts": out}, indent=1, ensure_ascii=False), encoding="utf-8")
        print(f"{len(out)} hunts written to hunts_suggested.json: fill in the names, delete what you do not want to rename, and save as hunts.json")
        return

    if args.rect:
        hunts = hunts_in_rect(spawns, monsters, args.rect)
        args.hunt = "0"
    if args.hunt is not None:
        key = args.hunt.lower()
        h = next((x for x in hunts if str(x["id"]) == key), None) or next((x for x in hunts if x["name"].lower() == key), None) or next((x for x in hunts if key in x["name"].lower()), None)
        if not h:
            sys.exit("hunt not found")
        r = row(h, model, cfg, args.vocation, args.level, pull)
        x1, y1, x2, y2 = h["bbox"]
        print(f"Hunt #{h['id']}  {h['name']}")
        for e in h.get("entrances", [])[:3]:
            print(f"entrance: teleport at {e[0]},{e[1]},{e[2]} (sign: {e[3]})")
        print(f"floors {h['zrange'][0]}-{h['zrange'][1]}  area x {x1}-{x2}, y {y1}-{y2}  ({h['spawns']} spawn points)")
        print(f"{args.vocation} level {args.level}, pull {r['pull']:g}\n")
        print(f"{'monster':26}{'qty':>5}{'respawn s':>10}{'lvl':>5}{'xp/kill':>10}{'gold/kill':>11}")
        for m in h["monsters"]:
            mo = m["mon"]
            print(f"{mo['name'][:25]:26}{m['count']:>5}{m['spawntime']:>10.0f}{mo['level']:>5}{fmt(mo['xp_kill']):>10}{fmt(mo['gold_kill']):>11}")
        print(f"\nkills/h {r['kills_h']:.0f}  (fight limit {r['demand_h']:.0f}, monster supply {r['supply_h']:.0f} -> limited by {r['limit']})")
        print(f"avg time to kill {r['ttk']:.1f}s | xp/kill {fmt(r['xp_kill'])} | gold/kill {fmt(r['gold_kill'])}")
        print(f"XP/h {fmt(r['xp_h'])} | gold/h {fmt(r['gold_h'])} | est. supplies/h {fmt(r['supplies_h'])} | net gold/h {fmt(r['net_h'])}")
        print(f"recommended level {r['hunt_level']:.0f} ({'ok' if r['safe'] else 'ABOVE the player level'})")
        return

    rows = []
    for h in hunts:
        if args.monster and not any(m["mon"]["name"].lower() == args.monster.lower() for m in h["monsters"]):
            continue
        r = row(h, model, cfg, args.vocation, args.level, pull)
        if not r or (not r["safe"] and not args.all_levels):
            continue
        rows.append((h, r))
    rows.sort(key=lambda t: t[1][args.sort], reverse=True)
    print(f"{args.vocation} level {args.level}, pull {pull:g} | {len(rows)} hunts {'(all)' if args.all_levels else 'at or below the player level'} | sorted by {args.sort}\n")
    print(f"{'id':>5} {'z':>2} {'center':>12} {'sp':>4} {'rec':>4} {'kills/h':>8} {'xp/h':>12} {'gold/h':>11} {'net/h':>11}  name / main monsters")
    for h, r in rows[:args.top]:
        cx, cy, cz = h["center"]
        print(f"{h['id']:>5} {cz:>2} {cx:>5},{cy:<6} {h['spawns']:>4} {r['hunt_level']:>4.0f} {r['kills_h']:>8.0f} {fmt(r['xp_h']):>12} {fmt(r['gold_h']):>11} {fmt(r['net_h']):>11}  {h['name']}")


if __name__ == "__main__":
    main()
