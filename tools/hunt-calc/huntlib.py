"""Hunt calculator library: reads the server data files and models XP / gold per kill and per hour.

Everything here is an ESTIMATE built from the data files (monster xml, spawn xml, npc price lists, config.lua).
The tunable assumptions (class DPS, level scaling, pull size, overheads) live in `model.json`.
"""
import json
import math
import re
import xml.etree.ElementTree as ET
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]          # server root
HERE = Path(__file__).resolve().parent

MAX_LOOTCHANCE = 100000
# monster attack name -> damage type (fields have no damage in the xml and are ignored; poison is earth damage)
ATTACK_ELEMENT = {"melee": "physical", "physical": "physical", "fire": "fire", "firecondition": "fire", "fireball": "fire", "energy": "energy",
                  "energycondition": "energy", "earth": "earth", "poison": "earth", "poisoncondition": "earth", "ice": "ice", "death": "death",
                  "holy": "holy", "drown": "drown", "drowncondition": "drown", "lifedrain": "lifedrain", "manadrain": "manadrain"}
COIN_VALUES = {2148: 1, 2152: 100, 2160: 10000}      # gold / platinum / crystal coin ("worth" in items.xml)


# ----------------------------------------------------------------------------- config
def read_config():
    cfg = {"rateExperience": 1.0, "rateLoot": 1.0, "rateMonsterHealth": 1.0, "rateSpawn": 1, "experienceStages": False,
           "mapName": "world.otbm"}
    text = (ROOT / "config.lua").read_text(encoding="utf-8", errors="replace")
    for key in cfg:
        m = re.search(r"^\s*" + key + r"\s*=\s*(.+?)\s*(--.*)?$", text, re.M)
        if not m:
            continue
        v = m.group(1).strip()
        if v in ("true", "false"):
            cfg[key] = v == "true"
        elif v.startswith('"'):
            cfg[key] = v.strip('"')
        else:
            try:
                cfg[key] = float(v)
            except ValueError:
                pass
    return cfg


def read_stages():
    """experience stages (only used when experienceStages = true)."""
    stages = []
    p = ROOT / "data" / "XML" / "stages.xml"
    if p.exists():
        for st in ET.parse(p).getroot().iter("stage"):
            stages.append((int(st.get("minlevel", 1)), int(st.get("maxlevel", 10 ** 9)), float(st.get("multiplier", 1))))
    return stages


def exp_rate(cfg, stages, level):
    if cfg.get("experienceStages") and stages:
        for lo, hi, mult in stages:
            if lo <= level <= hi:
                return mult
        return stages[-1][2]
    return cfg["rateExperience"]


# ----------------------------------------------------------------------------- monsters
def _parse_loot_items(node, parent_p=1.0):
    out = []
    for it in node.findall("item"):
        ids = it.get("id")
        if ids is None:
            continue
        chance = it.get("chance") or it.get("chance1")
        chance = min(MAX_LOOTCHANCE, int(chance)) if chance is not None else MAX_LOOTCHANCE
        count = it.get("count") or it.get("countmax")
        count = max(1, min(100, int(count))) if count else 1
        entry = {"id": int(ids), "chance": chance, "count": count}
        out.append(entry)
        inside = it.find("inside")
        if inside is not None:
            entry["inside"] = _parse_loot_items(inside)
    return out


def read_monsters():
    """name(lower) -> dict(name, file, exp, hp, elements, loot). monsters.xml is the registry the server loads
    (the same name can exist in several files; only the registered one counts)."""
    monsters = {}
    base = ROOT / "data" / "monster"
    reg = ET.parse(base / "monsters.xml").getroot()
    for entry in reg.iter("monster"):
        rel = entry.get("file")
        f = base / rel if rel else None
        if not f or not f.exists():
            continue
        try:
            root = ET.fromstring(f.read_text(encoding="utf-8-sig", errors="replace").lstrip("﻿").encode("utf-8"))
        except ET.ParseError:
            continue
        if root.tag != "monster":
            continue
        name = root.get("name") or entry.get("name")
        hp = root.find("health")
        elements = {}
        el = root.find("elements")
        if el is not None:
            for e in el:
                for k, v in e.attrib.items():
                    if k.endswith("Percent"):
                        elements[k[:-7]] = int(v)
        # immunity="1" = immune: counts as 100% resistance to that element
        imm = root.find("immunities")
        if imm is not None:
            for e in imm:
                for k, v in e.attrib.items():
                    if v == "1" and k in ("physical", "energy", "fire", "earth", "ice", "holy", "death", "drown"):
                        elements[k] = 100
        run_hp = 0
        flags = root.find("flags")
        if flags is not None:
            for fl in flags:
                if fl.get("runonhealth"):
                    run_hp = int(fl.get("runonhealth"))
        invisible = heal = 0.0
        defs = root.find("defenses")
        if defs is not None:
            for d in defs.findall("defense"):
                interval = max(1, int(d.get("interval", 2000)))
                chance = int(d.get("chance", 100)) / 100.0
                if d.get("name") == "invisible":
                    invisible += chance * int(d.get("duration", 0)) / interval        # fraction of the time invisible
                elif d.get("name") == "healing":
                    heal += chance * (int(d.get("min", 0)) + int(d.get("max", 0))) / 2.0 * 1000.0 / interval   # hp per second
        attack_dps = {}
        atk = root.find("attacks")
        if atk is not None:
            for at in atk.findall("attack"):
                nm = at.get("name", "").lower()
                elem = ATTACK_ELEMENT.get(nm)
                if not elem:
                    continue
                try:
                    interval = max(1, int(at.get("interval", 2000)))
                    chance = int(at.get("chance", 100)) / 100.0
                    if at.get("min") is not None or at.get("max") is not None:
                        avg = (abs(int(at.get("min", 0))) + abs(int(at.get("max", 0)))) / 2.0
                    elif nm == "melee":
                        skill, attack = int(at.get("skill", 0)), int(at.get("attack", 0))
                        avg = math.ceil(skill * attack * 0.05 + attack * 0.5) / 2.0
                    else:
                        continue
                except ValueError:
                    continue
                attack_dps[elem] = attack_dps.get(elem, 0.0) + avg * chance * 1000.0 / interval
        lk = root.find("look")
        look = {}
        if lk is not None:
            look = {"type": int(lk.get("type", 0) or 0), "typeex": int(lk.get("typeex", 0) or 0), "head": int(lk.get("head", 0) or 0),
                    "body": int(lk.get("body", 0) or 0), "legs": int(lk.get("legs", 0) or 0), "feet": int(lk.get("feet", 0) or 0)}
        loot_node = root.find("loot")
        loot = _parse_loot_items(loot_node) if loot_node is not None else []
        monsters[name.lower()] = {"attack_dps": attack_dps, "look": look, "run_hp": run_hp, "invisible": min(invisible, 1.0), "heal": heal,
            "name": name, "file": rel.replace("\\", "/"), "boss": "boss" in rel.lower(),
            "exp": int(root.get("experience", 0)), "hp": int(hp.get("max", hp.get("now", 0))) if hp is not None else 0,
            "elements": elements, "loot": loot,
        }
    return monsters


LEVEL_RE = re.compile(r'\["(.+?)"\]\s*=\s*(\d+),\s*--\s*.*?\|\s*hp\s+(\d+)\s*\|\s*exp\s+(\d+)\s*\|\s*dps\s+([\d.]+)\s*\|\s*burst\s+(\d+)')


def read_monster_levels():
    """data/lib/302-monsterlevels.lua -> name -> (level, dps, burst)"""
    out = {}
    p = ROOT / "data" / "lib" / "302-monsterlevels.lua"
    if not p.exists():
        return out
    for m in LEVEL_RE.finditer(p.read_text(encoding="utf-8", errors="replace")):
        out[m.group(1)] = {"level": int(m.group(2)), "dps": float(m.group(5)), "burst": int(m.group(6))}
    return out


# ----------------------------------------------------------------------------- prices
def read_prices():
    """item id -> best NPC sell price (what a player receives). Sources: shop_sellable parameters and addSellableItem calls."""
    prices = {}

    def put(item_id, price):
        if price > prices.get(item_id, 0):
            prices[item_id] = price

    for f in (ROOT / "data" / "npc").glob("*.xml"):
        text = f.read_text(encoding="utf-8", errors="replace")
        for m in re.finditer(r'key="shop_sellable"\s+value="([^"]*)"', text):
            for part in m.group(1).split(";"):
                bits = part.split(",")
                if len(bits) >= 3 and bits[1].strip().isdigit() and bits[2].strip().isdigit():
                    put(int(bits[1]), int(bits[2]))
    for f in (ROOT / "data" / "npc" / "scripts").glob("*.lua"):
        text = f.read_text(encoding="utf-8", errors="replace")
        for m in re.finditer(r"addSellableItem\(\s*\{[^}]*\}\s*,\s*(\d+)\s*,\s*(\d+)", text):
            put(int(m.group(1)), int(m.group(2)))
    for cid, v in COIN_VALUES.items():
        prices[cid] = v
    return prices


def read_item_names():
    names = {}
    p = ROOT / "data" / "items" / "items.xml"
    for m in re.finditer(r'<item\s+id="(\d+)"[^>]*?name="([^"]*)"', p.read_text(encoding="utf-8", errors="replace")):
        names[int(m.group(1))] = m.group(2)
    return names


# ----------------------------------------------------------------------------- loot maths
def _stack_mean(count, chance, rate):
    """mean stack size of a stackable drop (server: random % count + 1, random uniform below min(chance, 100000/rate))."""
    r = max(1, min(chance, int(MAX_LOOTCHANCE / max(rate, 1e-9)) + 1))
    if count <= 1:
        return 1.0
    full, rest = divmod(r, count)
    total = full * (count * (count + 1) / 2) + rest * (rest + 1) / 2
    return total / r


def drop_probability(chance, rate):
    return min(1.0, chance * rate / MAX_LOOTCHANCE)


def expected_loot(items, rate, prices, parent_p=1.0, acc=None):
    """flattens the loot into {item id: expected quantity per kill}"""
    if acc is None:
        acc = defaultdict(float)
    for it in items:
        p = drop_probability(it["chance"], rate)
        qty = _stack_mean(it["count"], it["chance"], rate) if it["count"] > 1 else 1.0
        acc[it["id"]] += parent_p * p * qty
        if it.get("inside"):
            expected_loot(it["inside"], rate, prices, parent_p * p, acc)
    return acc


def monster_value(mon, cfg, prices, level=None, stages=None):
    """per kill: xp, gold (coins + sellable), loot detail and the loot with no known price"""
    rate_loot = cfg["rateLoot"]
    loot = expected_loot(mon["loot"], rate_loot, prices)
    coins = items_gold = 0.0
    unpriced = []
    detail = []
    for iid, qty in loot.items():
        price = prices.get(iid)
        if price is None:
            unpriced.append((iid, qty))
            continue
        val = qty * price
        if iid in COIN_VALUES:
            coins += val
        else:
            items_gold += val
        detail.append((iid, qty, val))
    xp = mon["exp"] * exp_rate(cfg, stages or [], level or 1)
    return {"xp": xp, "gold": coins + items_gold, "coins": coins, "items_gold": items_gold, "unpriced": unpriced,
            "detail": sorted(detail, key=lambda d: -d[2])}


# ----------------------------------------------------------------------------- spawns
def read_spawns(cfg=None):
    """list of dict(name, x, y, z, spawntime) with absolute positions"""
    cfg = cfg or read_config()
    stem = Path(str(cfg["mapName"])).stem
    p = ROOT / "data" / "world" / f"{stem}-spawn.xml"
    out = []
    for sp in ET.parse(p).getroot().iter("spawn"):
        cx, cy, cz = int(sp.get("centerx")), int(sp.get("centery")), int(sp.get("centerz"))
        for m in sp.findall("monster"):
            out.append({"name": m.get("name"), "x": cx + int(m.get("x", 0)), "y": cy + int(m.get("y", 0)),
                        "z": int(m.get("z", cz)), "spawntime": int(m.get("spawntime", 60))})
    return out


def cluster_spawns(spawns, gap=12):
    """groups spawn points of the same floor that are within `gap` tiles of each other (union-find over a grid)"""
    parent = list(range(len(spawns)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    cell = gap
    grid = defaultdict(list)
    for i, s in enumerate(spawns):
        grid[(s["z"], s["x"] // cell, s["y"] // cell)].append(i)
    for (z, gx, gy), idxs in grid.items():
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for j in grid.get((z, gx + dx, gy + dy), ()):
                    for i in idxs:
                        if i < j and abs(spawns[i]["x"] - spawns[j]["x"]) <= gap and abs(spawns[i]["y"] - spawns[j]["y"]) <= gap:
                            a, b = find(i), find(j)
                            if a != b:
                                parent[a] = b
    groups = defaultdict(list)
    for i in range(len(spawns)):
        groups[find(i)].append(spawns[i])
    return list(groups.values())


# ----------------------------------------------------------------------------- model (class DPS, kill speed)
def load_model():
    return json.loads((HERE / "model.json").read_text(encoding="utf-8"))


def class_dps(model, vocation, level, targets):
    """sustained DPS of a class at a level against `targets` enemies at once.
    Uses the level-100 values (1 and 5 enemies) from doc/sistemas/53-balanceamento.md scaled by (level/100)^exponent.
    Between 1 and 5 targets it is interpolated linearly; above 5 it grows at the same slope but is capped at `maxPull`."""
    c = model["classes"][vocation]
    n = max(1.0, min(float(targets), model["maxPull"]))
    d1, d5 = c["dps1"], c["dps5"]
    if n <= 5:
        base = d1 + (d5 - d1) * (n - 1) / 4.0
    else:
        base = d5 + (d5 - d1) / 4.0 * (n - 5) * model.get("overPullSlope", 0.5)
    return base * (max(level, 1) / 100.0) ** model["levelExponent"]


def resist_multiplier(model, vocation, elements):
    """damage taken fraction given the monster element table and the elements the class deals"""
    mix = model["classes"][vocation].get("elements", {"physical": 1.0})
    total = sum(mix.values()) or 1.0
    mult = 0.0
    for el, w in mix.items():
        mult += (w / total) * max(0.0, 1 - elements.get(el, 0) / 100.0)
    # against a monster immune to what the class uses, the player still does some damage with other means (runes, weapons, basic attack)
    return max(mult, model["minDamageShare"])


# ----------------------------------------------------------------------------- per-hour maths (shared by A and B)
def time_factor(model, mon):
    """extra time to kill a monster that runs away at low health (chasing it) or turns invisible (cannot be targeted)"""
    f = 1.0
    if mon.get("run_hp") and mon["hp"] > 0:
        f *= 1.0 + model["runOnHealthK"] * min(1.0, mon["run_hp"] / mon["hp"])
    if mon.get("invisible"):
        f /= 1.0 - min(model["invisibleMax"], mon["invisible"])
    return f


def kill_time(model, cfg, vocation, level, pull, mon):
    """seconds to kill one monster of this type while `pull` enemies are fighting the player: its life over the damage the
    class does after resistances (and minus what the monster heals), times the chase / invisibility factor"""
    dps = class_dps(model, vocation, level, pull) * resist_multiplier(model, vocation, mon["elements"])
    dps = max(dps - mon.get("heal", 0.0), 0.15 * dps)
    return mon["hp"] * cfg["rateMonsterHealth"] / max(dps, 1e-9) * time_factor(model, mon)


def monster_hour(model, cfg, vocation, level, pull, mon):
    """Option A: one monster type, hunted continuously (supply of monsters not limiting)"""
    t = kill_time(model, cfg, vocation, level, pull, mon)
    cycle = t + model["overheadSeconds"]
    kills_h = 3600 * model["efficiency"] / cycle
    return {"ttk": t, "kills_h": kills_h, "xp_h": kills_h * mon["xp_kill"], "gold_h": kills_h * mon["gold_kill"]}


def evaluate_hunt(model, cfg, vocation, level, pull, hunt_monsters):
    """Option B. hunt_monsters: list of dict(mon=<monster dict with xp_kill/gold_kill/level/dps>, count, spawntime(avg seconds)).
    Returns xp/h, gold/h (gross and net of the estimated supplies), kills/h and what limits the rate."""
    total = sum(h["count"] for h in hunt_monsters)
    if total == 0:
        return None
    pull_n = max(1.0, min(float(pull), total))
    w = [h["count"] / total for h in hunt_monsters]
    t_kill = sum(wi * kill_time(model, cfg, vocation, level, pull_n, h["mon"]) for wi, h in zip(w, hunt_monsters))
    cycle = t_kill + model["overheadSeconds"]
    demand = 3600 * model["efficiency"] / cycle
    supply = sum(h["count"] * 3600.0 / max(h["spawntime"], 1) for h in hunt_monsters) * model["supplyFactor"]
    kills_h = min(demand, supply)
    xp_kill = sum(wi * h["mon"]["xp_kill"] for wi, h in zip(w, hunt_monsters))
    gold_kill = sum(wi * h["mon"]["gold_kill"] for wi, h in zip(w, hunt_monsters))
    mon_dps = sum(wi * h["mon"]["dps"] for wi, h in zip(w, hunt_monsters))
    mon_lvl = sum(wi * h["mon"]["level"] for wi, h in zip(w, hunt_monsters))
    hunt_level = mon_lvl * pull_n ** model["huntLevelExponent"]
    fight_fraction = min(1.0, kills_h * t_kill / 3600.0)
    supplies_h = pull_n * mon_dps * model["hpDamageMitigation"] * fight_fraction * 3600 * model["goldPerHpHealed"]
    return {
        "kills_h": kills_h, "demand_h": demand, "supply_h": supply, "limit": "monsters" if supply < demand else "dps",
        "ttk": t_kill, "xp_kill": xp_kill, "gold_kill": gold_kill, "xp_h": kills_h * xp_kill,
        "gold_h": kills_h * gold_kill, "supplies_h": supplies_h, "net_h": kills_h * gold_kill - supplies_h,
        "hunt_level": hunt_level, "safe": level >= hunt_level, "pull": pull_n,
    }


# ----------------------------------------------------------------------------- bundle all data
def build_data():
    cfg = read_config()
    stages = read_stages()
    monsters = read_monsters()
    levels = read_monster_levels()
    prices = read_prices()
    names = read_item_names()
    for key, mon in monsters.items():
        val = monster_value(mon, cfg, prices, stages=stages)
        info = levels.get(key, {})
        mon.update({
            "xp_kill": val["xp"], "gold_kill": val["gold"], "coins_kill": val["coins"], "items_kill": val["items_gold"],
            "unpriced": [(names.get(i, str(i)), round(q, 4)) for i, q in sorted(val["unpriced"], key=lambda x: -x[1])],
            "top_loot": [(names.get(i, str(i)), round(q, 4), round(v, 1)) for i, q, v in val["detail"][:5]],
            "level": info.get("level", max(1, int(mon["exp"] ** 0.6))), "dps": info.get("dps", 0.0),
            "has_level": key in levels,
        })
    return cfg, stages, monsters, prices


def split_group(grp, max_size):
    """splits a spawn cluster larger than max_size tiles along its longest axis at the median, recursively"""
    xs, ys = [s["x"] for s in grp], [s["y"] for s in grp]
    wx, wy = max(xs) - min(xs), max(ys) - min(ys)
    if max(wx, wy) <= max_size or len(grp) < 8:
        return [grp]
    key = "x" if wx >= wy else "y"
    ordered = sorted(grp, key=lambda s: s[key])
    mid = len(ordered) // 2
    return split_group(ordered[:mid], max_size) + split_group(ordered[mid:], max_size)


def aggregate_groups(groups, monsters, names=None, min_spawns=4, extras=None):
    """spawn groups -> hunts: list of dict(id, name, center, bbox, z, spawns, monsters=[{mon, count, spawntime}])"""
    names = names or [None] * len(groups)
    hunts = []
    extras = extras or [None] * len(groups)
    for grp, custom, extra in zip(groups, names, extras):
        if len(grp) < min_spawns and not custom and not extra:
            continue
        agg = defaultdict(lambda: [0, 0])
        for s in grp:
            a = agg[s["name"].lower()]
            a[0] += 1
            a[1] += s["spawntime"]
        mons = []
        for key, (cnt, st) in agg.items():
            if key in monsters:
                mons.append({"mon": monsters[key], "count": cnt, "spawntime": st / cnt})
        if not mons:
            continue
        xs, ys = [s["x"] for s in grp], [s["y"] for s in grp]
        zs = sorted(s["z"] for s in grp)
        mons.sort(key=lambda m: -m["count"])
        hunts.append({"center": (sum(xs) // len(xs), sum(ys) // len(ys), zs[len(zs) // 2]),
                      "bbox": (min(xs), min(ys), max(xs), max(ys)), "z": zs[len(zs) // 2], "zrange": (zs[0], zs[-1]),
                      "spawns": len(grp), "monsters": mons, "custom": custom, "extra": extra, "spawn_list": grp})
    hunts.sort(key=lambda h: (h["z"], h["center"][0], h["center"][1]))
    for i, h in enumerate(hunts, 1):
        h["id"] = i
        h["top"] = ", ".join(f"{m['mon']['name']} x{m['count']}" for m in h["monsters"][:3])
    return hunts


def hunts_from_spawns(spawns, monsters, gap=8, min_spawns=4, max_size=45):
    """legacy grouping by distance on the plane (no map knowledge); kept for --legacy"""
    groups = []
    for g in cluster_spawns(spawns, gap):
        groups.extend(split_group(g, max_size) if max_size else [g])
    hunts = aggregate_groups(groups, monsters, None, min_spawns)
    for h in hunts:
        h["name"] = h["top"]
    return hunts
