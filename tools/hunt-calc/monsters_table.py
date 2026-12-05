"""Option A: per-monster table. XP and gold per kill (exact from the data files) and per hour (estimated).

  python monsters_table.py --class Knight --level 100 --pull 3 --csv out.csv
  python monsters_table.py --class Sorcerer --level 150 --sort xp_h --top 30
"""
import argparse
import csv
import sys

import huntlib as H


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--class", dest="vocation", default="Knight")
    ap.add_argument("--level", type=int, default=100)
    ap.add_argument("--pull", type=float, default=None, help="enemies fighting at once (default from model.json)")
    ap.add_argument("--sort", default="xp_h", choices=["xp_h", "gold_h", "xp_kill", "gold_kill", "level", "name"])
    ap.add_argument("--top", type=int, default=40)
    ap.add_argument("--min-level", type=int, default=0)
    ap.add_argument("--max-level", type=int, default=10 ** 6)
    ap.add_argument("--bosses", action="store_true", help="include bosses (excluded from the console list by default)")
    ap.add_argument("--all", action="store_true", help="include monsters that have no spawn on the map")
    ap.add_argument("--csv", help="write every monster to this csv")
    args = ap.parse_args()

    model = H.load_model()
    if args.vocation not in model["classes"]:
        sys.exit("unknown class; choose one of: " + ", ".join(model["classes"]))
    pull = args.pull or model["defaultPull"]
    cfg, stages, monsters, prices = H.build_data()

    spawn_count = {}
    for sp in H.read_spawns(cfg):
        spawn_count[sp["name"].lower()] = spawn_count.get(sp["name"].lower(), 0) + 1

    rows = []
    for mon in monsters.values():
        if mon["exp"] <= 0 and mon["gold_kill"] <= 0:
            continue
        r = H.monster_hour(model, cfg, args.vocation, args.level, pull, mon)
        rows.append({
            "name": mon["name"], "level": mon["level"], "hp": mon["hp"], "exp": mon["exp"],
            "xp_kill": round(mon["xp_kill"], 1), "gold_kill": round(mon["gold_kill"], 1),
            "coins_kill": round(mon["coins_kill"], 1), "items_kill": round(mon["items_kill"], 1),
            "unpriced_items": len(mon["unpriced"]), "boss": int(mon["boss"]), "spawns": spawn_count.get(mon["name"].lower(), 0), "ttk_s": round(r["ttk"], 1), "kills_h": round(r["kills_h"]),
            "xp_h": round(r["xp_h"]), "gold_h": round(r["gold_h"]), "file": mon["file"],
        })
    if args.csv:
        with open(args.csv, "w", newline="", encoding="utf-8-sig") as f:
            w = csv.DictWriter(f, fieldnames=list(rows[0]))
            w.writeheader()
            w.writerows(rows)
        print(f"{len(rows)} monsters written to {args.csv}")

    shown = [r for r in rows if args.min_level <= r["level"] <= args.max_level
             and (args.bosses or not r["boss"]) and (args.all or r["spawns"] > 0)]
    shown.sort(key=lambda r: r[args.sort], reverse=args.sort != "name")
    print(f"\n{args.vocation} lvl {args.level}, pull {pull:g} | rateExp {cfg['rateExperience']:g} rateLoot {cfg['rateLoot']:g}\n")
    print(f"{'monster':26}{'lvl':>5}{'xp/kill':>10}{'gold/kill':>10}{'ttk s':>7}{'kills/h':>9}{'xp/h':>11}{'gold/h':>10}{'noprice':>8}{'spawns':>7}")
    for r in shown[:args.top]:
        print(f"{r['name'][:25]:26}{r['level']:>5}{r['xp_kill']:>10.0f}{r['gold_kill']:>10.1f}{r['ttk_s']:>7.1f}{r['kills_h']:>9}{r['xp_h']:>11}{r['gold_h']:>10}{r['unpriced_items']:>8}{r['spawns']:>7}")


if __name__ == "__main__":
    main()
