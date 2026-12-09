"""Monster level, same formula as the server (data/lib/301-monsterlevel.lua + luaGetMonsterList in src/luascript.cpp).

  offense = dps * horizon * (1 - burstWeight) + burst * burstWeight
  level   = floor(sqrt(health * offense) ^ exponent * multiplier)        (no damage known -> floor(exp ^ 0.6))

  python monster_levels.py --check      compares with the hardcoded table (data/lib/302-monsterlevels.lua)
  python monster_levels.py --canary     levels of the monsters of data/monster/Canary (csv in monster_levels_canary.csv)
"""
import argparse
import csv
import math
import re
import xml.etree.ElementTree as ET
from pathlib import Path

import huntlib as H

HORIZON, BURST_WEIGHT, EXPONENT, MULTIPLIER = 10.0, 0.4, 0.655, 0.61
OLD_EXPONENT, OLD_MULTIPLIER = 0.6, 1.0


def _config_value(text, key, default):
    m = re.search(r"^\s*" + key + r"\s*=\s*([\d.]+)", text, re.M)
    return float(m.group(1)) if m else default


def server_rates():
    text = (H.ROOT / "config.lua").read_text(encoding="utf-8", errors="replace")
    keys = {"attack": "rateMonsterAttack", "health": "rateMonsterHealth", "horizon": "monsterLevelHorizon",
            "weight": "monsterLevelBurstWeight", "exponent": "monsterLevelExponent", "multiplier": "monsterLevelMultiplier",
            "oldExponent": "dailyQuestMonsterLevelExponent", "oldMultiplier": "dailyQuestMonsterLevelMultiplier"}
    defaults = {"attack": 1.0, "health": 1.0, "horizon": HORIZON, "weight": BURST_WEIGHT, "exponent": EXPONENT, "multiplier": MULTIPLIER,
                "oldExponent": OLD_EXPONENT, "oldMultiplier": OLD_MULTIPLIER}
    return {k: _config_value(text, v, defaults[k]) for k, v in keys.items()}


def max_melee(skill, attack):
    return math.ceil(skill * attack * 0.05 + attack * 0.5)       # Weapons::getMaxMeleeDamage


def attack_stats(root, attack_rate=1.0):
    """dps, burst, max hit, attacks, attacks without damage (what luaGetMonsterList returns)"""
    dps = burst = max_hit = 0.0
    count = unknown = 0
    atk = root.find("attacks")
    if atk is not None:
        for at in atk.findall("attack"):
            if at.get("name") is None and at.get("script") is None:
                continue                                          # deserializeSpell fails: not in the list
            count += 1
            try:
                interval = max(1, int(at.get("speed") or at.get("interval") or 2000))
                chance = int(at.get("chance", 100))
                if chance < 0 or chance > 100:
                    chance = 100
                lo, hi = int(at.get("min", 0)), int(at.get("max", 0))
                if abs(lo) > abs(hi):
                    lo, hi = hi, lo
                if at.get("script") is None and (at.get("name") or "").lower() in ("melee", "distance") \
                        and at.get("attack") is not None and at.get("skill") is not None:
                    lo, hi = 0, -max_melee(int(at.get("skill")), int(at.get("attack")))
            except ValueError:
                unknown += 1
                continue
            low, high = abs(lo) * attack_rate, abs(hi) * attack_rate
            if low > high:
                low, high = high, low
            if high <= 0:
                unknown += 1
                continue
            dps += (low + high) / 2.0 * (chance / 100.0) * (1000.0 / interval)
            burst += high
            max_hit = max(max_hit, high)
    return {"dps": dps, "burst": burst, "max_hit": max_hit, "attacks": count, "unknown": unknown}


def level_from(health, exp, st, r):
    """(level, source, score) as MonsterLevel.calculate"""
    health = health * r["health"]
    if health <= 0 or (st["dps"] <= 0 and st["burst"] <= 0):
        return max(1, int(math.floor(max(0, exp) ** r["oldExponent"] * r["oldMultiplier"]))), "experience"
    w = max(0.0, min(1.0, r["weight"]))
    offense = st["dps"] * r["horizon"] * (1 - w) + st["burst"] * w
    score = math.sqrt(health * offense)
    return max(1, int(math.floor(score ** r["exponent"] * r["multiplier"]))), "stats"


def registered_files():
    base = H.ROOT / "data" / "monster"
    out = []
    for entry in ET.parse(base / "monsters.xml").getroot().iter("monster"):
        rel = entry.get("file")
        if rel and (base / rel).exists():
            out.append((entry.get("name"), rel.replace("\\", "/"), base / rel))
    return out


def compute_all():
    """name(lower) -> dict(level, source, dps, burst, max_hit, attacks, unknown, hp, exp, file)"""
    r = server_rates()
    out = {}
    for name, rel, path in registered_files():
        try:
            root = ET.fromstring(path.read_text(encoding="utf-8-sig", errors="replace").lstrip("﻿").encode("utf-8"))
        except ET.ParseError:
            continue
        if root.tag != "monster":
            continue
        name = root.get("name") or name
        hp = root.find("health")
        health = int(hp.get("max", hp.get("now", 0))) if hp is not None else 0
        exp = int(root.get("experience", 0))
        st = attack_stats(root, r["attack"])
        lv, src = level_from(health, exp, st, r)
        out[name.lower()] = {"name": name, "level": lv, "source": src, "hp": health, "exp": exp, "file": rel, **st}
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--canary", action="store_true")
    args = ap.parse_args()
    data = compute_all()
    if args.check:
        table = H.read_monster_levels()
        diff = [(k, v["level"], data[k]["level"]) for k, v in table.items() if k in data and v["level"] != data[k]["level"]]
        same = sum(1 for k, v in table.items() if k in data and v["level"] == data[k]["level"])
        print(f"{same} equal, {len(diff)} different, {len([k for k in table if k not in data])} missing of {len(table)}")
        for k, a, b in diff[:40]:
            print(f"  {k}: table {a} / here {b}")
    if args.canary:
        rows = [v for v in data.values() if v["file"].startswith("Canary/")]
        rows.sort(key=lambda v: (v["level"], v["name"]))
        out = Path(__file__).with_name("monster_levels_canary.csv")
        with open(out, "w", newline="", encoding="utf-8-sig") as f:
            w = csv.writer(f)
            w.writerow(["name", "level", "source", "hp", "exp", "dps", "burst", "max_hit", "attacks", "unknown_attacks", "file"])
            for v in rows:
                w.writerow([v["name"], v["level"], v["source"], v["hp"], v["exp"], round(v["dps"], 1), round(v["burst"]), round(v["max_hit"]),
                            v["attacks"], v["unknown"], v["file"]])
        print(f"{len(rows)} Canary monsters -> {out}")
        print("by source:", {s: sum(1 for v in rows if v["source"] == s) for s in ("stats", "experience")})


if __name__ == "__main__":
    main()
