"""Map reading for the hunt calculator: walkable tiles, stairs, protection zones, towns and waypoints from the .otbm,
and the grouping of spawn points into hunts by walking distance (walls, floors and stairs respected).

The parse takes about a minute the first time and is cached in .cache/ (keyed by size and date of the map file).
"""
import json
import pickle
import re
import struct
import xml.etree.ElementTree as ET
from collections import defaultdict, deque
from pathlib import Path

import numpy as np

import huntlib as H

CACHE = H.HERE / ".cache"
FLAG_BLOCK_SOLID = 1 << 0

ESC = re.compile(rb"\xfd(.)", re.S)
ITEM_ATTR_SERVERID = 0x10


def unesc(b):
    return ESC.sub(rb"\1", b) if b"\xfd" in b else b


def iter_nodes(data):
    """yields (depth, type, raw_props) for every node, in file order. depth 0 = root node.
    The props end at the first child or at the end of the node, so they are complete when the event is yielded."""
    arr = np.frombuffer(data, dtype=np.uint8)
    pos = np.flatnonzero(arr >= 0xFD).tolist()
    depth = -1
    pending = None            # (depth, type, props_start)
    esc_end = -1
    for p in pos:
        if p == esc_end:
            continue
        b = data[p]
        if b == 0xFD:
            esc_end = p + 1
            continue
        if pending is not None:
            yield pending[0], pending[1], data[pending[2]:p]
            pending = None
        if b == 0xFE:
            depth += 1
            pending = (depth, data[p + 1], p + 2)
        else:
            depth -= 1


# ----------------------------------------------------------------------------- items.otb
def read_otb_blockers():
    """server id -> blocks walking (solid flag). Also returns the set of ground ids."""
    data = (H.ROOT / "data" / "items" / "items.otb").read_bytes()[4:]
    solid, ground = set(), set()
    for depth, typ, raw in iter_nodes(data):
        if depth != 1:
            continue
        props = unesc(raw)
        if len(props) < 4:
            continue
        flags = struct.unpack_from("<I", props, 0)[0]
        i, sid = 4, None
        while i + 3 <= len(props):
            at, ln = props[i], struct.unpack_from("<H", props, i + 1)[0]
            if at == ITEM_ATTR_SERVERID and ln == 2:
                sid = struct.unpack_from("<H", props, i + 3)[0]
            i += 3 + ln
        if sid is None:
            continue
        if flags & FLAG_BLOCK_SOLID:
            solid.add(sid)
        if typ == 1:
            ground.add(sid)
    return solid, ground


def read_floorchange():
    """server id -> floorchange value of items.xml (down, north, ...)"""
    out = {}
    text = (H.ROOT / "data" / "items" / "items.xml").read_text(encoding="utf-8", errors="replace")
    for m in re.finditer(r'<item\s+id="(\d+)"[^>]*>(.*?)</item>', text, re.S):
        fc = re.search(r'key="floorchange"\s+value="(\w+)"', m.group(2))
        if fc:
            out[int(m.group(1))] = fc.group(1)
    return out


# ----------------------------------------------------------------------------- map
def _key(x, y, z):
    return (z * 32768 + y) * 32768 + x


def item_attrs(p, i):
    """attributes of an item node (after the 2 byte id): only the ones we need are kept (6 text, 8 teleport destination)"""
    out = {}
    n = len(p)
    try:
        while i < n:
            a = p[i]
            i += 1
            if a in (4, 5, 22):
                i += 2
            elif a in (6, 7, 19):
                ln = struct.unpack_from("<H", p, i)[0]
                if a == 6:
                    out[6] = p[i + 2:i + 2 + ln].decode("latin-1").strip()
                i += 2 + ln
            elif a == 8:
                out[8] = struct.unpack_from("<HHB", p, i)
                i += 5
            elif a in (12, 14, 15, 17):
                i += 1
            elif a in (16, 18, 20, 21):
                i += 4
            else:
                break
    except struct.error:
        pass
    return out


def parse_map(map_path):
    solid, ground = read_otb_blockers()
    floorchange = read_floorchange()
    data = map_path.read_bytes()[4:]

    walk, pz, stairs = [], [], []
    towns, waypoints = [], []
    teleports, texts = [], []       # (x, y, z, dest) and (x, y, z, text) of items
    state = {"tile": None}
    base = [0, 0, 0]

    def flush():
        t = state["tile"]
        if not t:
            return
        x, y, z, flags, items = t
        state["tile"] = None
        has_ground = blocked = False
        local = []
        for iid in items:
            if iid in ground:
                has_ground = True
            if iid in solid:
                blocked = True
            fc = floorchange.get(iid)
            if fc:
                local.append((x, y, z, fc.lower()))
        if has_ground and not blocked:
            stairs.extend(local)
            walk.append(_key(x, y, z))
            if flags & 1:
                pz.append(_key(x, y, z))

    for depth, typ, raw in iter_nodes(data):
        if typ == 6:
            t = state["tile"]
            if t is not None and len(raw) >= 2:
                r = unesc(raw) if b"\xfd" in raw else raw
                t[4].append(r[0] | (r[1] << 8))
                if len(r) > 2:
                    at = item_attrs(r, 2)
                    if 8 in at:
                        teleports.append((t[0], t[1], t[2], at[8]))
                    if 6 in at and at[6]:
                        texts.append((t[0], t[1], t[2], at[6]))
            continue
        flush()
        if typ == 4:
            p = unesc(raw)
            base[:] = struct.unpack_from("<HHB", p, 0)
        elif typ in (5, 14):
            p = unesc(raw)
            x, y = base[0] + p[0], base[1] + p[1]
            i = 2 + (4 if typ == 14 else 0)
            flags, items = 0, []
            while i < len(p):
                at = p[i]
                if at == 3 and i + 5 <= len(p):
                    flags = struct.unpack_from("<I", p, i + 1)[0]
                    i += 5
                elif at == 9 and i + 3 <= len(p):
                    items.append(struct.unpack_from("<H", p, i + 1)[0])
                    i += 3
                else:
                    break
            state["tile"] = (x, y, base[2], flags, items)
        elif typ == 13:   # town: id u32, name, temple pos
            p = unesc(raw)
            ln = struct.unpack_from("<H", p, 4)[0]
            name = p[6:6 + ln].decode("latin-1")
            x, y, z = struct.unpack_from("<HHB", p, 6 + ln)
            towns.append((name, x, y, z))
        elif typ == 16:   # waypoint
            p = unesc(raw)
            ln = struct.unpack_from("<H", p, 0)[0]
            name = p[2:2 + ln].decode("latin-1")
            x, y, z = struct.unpack_from("<HHB", p, 2 + ln)
            waypoints.append((name, x, y, z))
    flush()
    return {"walk": np.array(sorted(set(walk)), dtype=np.int64), "pz": np.array(sorted(set(pz)), dtype=np.int64),
            "stairs": stairs, "towns": towns, "waypoints": waypoints, "teleports": teleports, "texts": texts, "v": 2}


def load_map(cfg=None, verbose=True):
    cfg = cfg or H.read_config()
    map_path = H.ROOT / "data" / "world" / str(cfg["mapName"])
    st = map_path.stat()
    CACHE.mkdir(exist_ok=True)
    cache = CACHE / "map.pkl"
    stamp = (st.st_size, int(st.st_mtime))
    if cache.exists():
        try:
            obj = pickle.loads(cache.read_bytes())
            if obj["stamp"] == stamp and obj["map"].get("v") == 2:
                return obj["map"]
        except Exception:
            pass
    if verbose:
        print("reading the map (first time, about a minute)...", flush=True)
    m = parse_map(map_path)
    cache.write_bytes(pickle.dumps({"stamp": stamp, "map": m}, protocol=4))
    return m


# ----------------------------------------------------------------------------- grouping spawns by walking distance
DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)]
STAIR_SHIFT = {"north": (0, -1), "south": (0, 1), "east": (1, 0), "west": (-1, 0),
               "northex": (0, -2), "southex": (0, 2), "eastex": (2, 0), "westex": (-2, 0)}


def group_spawns(spawns, gmap, link=14):
    """groups the spawn points whose walking distance (around walls, through stairs) is <= `link` tiles.
    Spawns that are not near a walkable tile (unreachable in the map data) stay alone."""
    half = max(1, link // 2)
    walk_all = gmap["walk"]
    # keep only the tiles near a spawn (the search never goes farther than `half`)
    cells = set()
    for s in spawns:
        for dz in (-1, 0, 1):
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    cells.add((s["z"] + dz, s["x"] // 16 + dx, s["y"] // 16 + dy))
    xs = walk_all & 32767
    ys = (walk_all >> 15) & 32767
    zs = walk_all >> 30
    cell_keys = np.array([(z * 4096 + cy) * 4096 + cx for z, cx, cy in cells if cx >= 0 and cy >= 0], dtype=np.int64)
    tile_cells = (zs * 4096 + (ys >> 4)) * 4096 + (xs >> 4)
    near = walk_all[np.isin(tile_cells, cell_keys)]
    walk = set(near.tolist())
    pzset = set(gmap["pz"].tolist())

    links = defaultdict(list)       # tile key -> extra neighbours (other floors)
    for x, y, z, kind in gmap["stairs"]:
        if kind == "down":
            tz, cx, cy = z + 1, x, y
        elif kind in STAIR_SHIFT:
            dx, dy = STAIR_SHIFT[kind]
            tz, cx, cy = z - 1, x + dx, y + dy
        else:
            continue
        a = _key(x, y, z)
        if a not in walk:
            continue
        for ox in range(-1, 2):
            for oy in range(-1, 2):
                b = _key(cx + ox, cy + oy, tz)
                if b in walk:
                    links[a].append(b)
                    links[b].append(a)

    parent = list(range(len(spawns)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    label, dist = {}, {}
    q = deque()
    for i, s in enumerate(spawns):
        start = None
        for r in range(0, 3):
            for ox in range(-r, r + 1):
                for oy in range(-r, r + 1):
                    k = _key(s["x"] + ox, s["y"] + oy, s["z"])
                    if k in walk and start is None:
                        start = k
            if start is not None:
                break
        if start is None:
            continue
        if start in label:
            a, b = find(label[start]), find(i)
            if a != b:
                parent[a] = b
            continue
        label[start] = i
        dist[start] = 0
        q.append(start)
    while q:
        u = q.popleft()
        d = dist[u]
        if d >= half:
            continue
        ux, uy, uz = u & 32767, (u >> 15) & 32767, u >> 30
        nbrs = [_key(ux + dx, uy + dy, uz) for dx, dy in DIRS]
        nbrs += links.get(u, [])
        for v in nbrs:
            if v not in walk:
                continue
            if v in label:
                a, b = find(label[u]), find(label[v])
                if a != b:
                    parent[a] = b
            else:
                label[v] = label[u]
                dist[v] = d + 1
                q.append(v)
    groups = defaultdict(list)
    for i, s in enumerate(spawns):
        groups[find(i)].append(s)
    return list(groups.values())


# ----------------------------------------------------------------------------- names
def place_name(x, y, z, gmap):
    """nearest waypoint (same area, up to 60 tiles) or town"""
    best, bd = None, 10 ** 9
    for name, wx, wy, wz in gmap["waypoints"]:
        d = max(abs(wx - x), abs(wy - y)) + 4 * abs(wz - z)
        if d < bd:
            best, bd = name, d
    if best and bd <= 60:
        return best
    best, bd = None, 10 ** 9
    for name, tx, ty, tz in gmap["towns"]:
        d = max(abs(tx - x), abs(ty - y))
        if d < bd:
            best, bd = name, d
    return f"near {best}" if best and bd <= 80 else ""


# ----------------------------------------------------------------------------- manual overrides (hunts.json)
def load_overrides():
    p = H.HERE / "hunts.json"
    if not p.exists():
        return {}
    return json.loads(p.read_text(encoding="utf-8"))


def apply_overrides(groups, ov):
    """returns (groups, names): groups list of spawn lists, names parallel list (None = automatic name)"""
    names = [None] * len(groups)

    def find_group(pt):
        x, y, z = pt
        best, bd = None, 10 ** 9
        for gi, g in enumerate(groups):
            for s in g:
                if s["z"] != z:
                    continue
                d = max(abs(s["x"] - x), abs(s["y"] - y))
                if d < bd:
                    best, bd = gi, d
        return best if bd <= 12 else None

    entries = ov.get("hunts", [])
    # custom rectangles first: they take the spawns out of the automatic groups
    for e in entries:
        rects = e.get("rects") or ([e["rect"]] if "rect" in e else [])
        if not rects:
            continue
        taken = []
        for gi, g in enumerate(groups):
            keep = []
            for s in g:
                if any(r[4] == s["z"] and r[0] <= s["x"] <= r[2] and r[1] <= s["y"] <= r[3] for r in rects):
                    taken.append(s)
                else:
                    keep.append(s)
            groups[gi] = keep
        groups.append(taken)
        names.append(e["name"])
    for e in entries:
        if "merge" in e:
            idx = {find_group(p) for p in e["merge"]} - {None}
            idx = sorted(idx)
            if len(idx) >= 1:
                first = idx[0]
                for gi in idx[1:]:
                    groups[first] = groups[first] + groups[gi]
                    groups[gi] = []
                names[first] = e["name"]
        elif "at" in e:
            gi = find_group(e["at"])
            if gi is not None:
                names[gi] = e["name"]
    for pt in ov.get("exclude", []):
        gi = find_group(pt)
        if gi is not None:
            groups[gi] = []
    keep = [(g, n) for g, n in zip(groups, names) if g]
    return [g for g, _ in keep], [n for _, n in keep]


def _merge_small(parts, min_size=4):
    """parts smaller than min_size are attached to the closest bigger part, so no spawn is lost"""
    big = [p for p in parts if len(p) >= min_size]
    if not big:
        return parts
    for p in [p for p in parts if len(p) < min_size]:
        best, bd = None, 10 ** 9
        for q in big:
            d = min(max(abs(a["x"] - b["x"]), abs(a["y"] - b["y"])) + 40 * abs(a["z"] - b["z"]) for a in p for b in q)
            if d < bd:
                best, bd = q, d
        best.extend(p)
    return big


def refine(groups, gmap, link, max_spawns, max_span, big_span_min=40):
    """a group that is too big (a whole cave system joined by corridors) is grouped again with a smaller link distance.
    A group is too big when it has more than `max_spawns` spawns, or it spans more than `max_span` tiles and has at least
    `big_span_min` spawns (a sparse cave of a few spawns is never split). Tiny fragments are merged into the closest part."""
    out = []
    for g in groups:
        xs, ys = [s["x"] for s in g], [s["y"] for s in g]
        span = max(max(xs) - min(xs), max(ys) - min(ys))
        if (len(g) > max_spawns or (span > max_span and len(g) >= big_span_min)) and link > 4:
            parts = _merge_small(group_spawns(g, gmap, max(4, int(link * 0.6))))
            if len(parts) > 1:
                out.extend(refine(parts, gmap, max(4, int(link * 0.6)), max_spawns, max_span, big_span_min))
                continue
        out.append(g)
    return out


# ----------------------------------------------------------------------------- final hunts
def in_hub(x, y, z, hubs):
    return any(h[0] == z and h[1] <= x <= h[3] and h[2] <= y <= h[4] for h in hubs)


def find_entrances(groups, gmap, hubs, reach=15):
    """for every group of spawns, the signed teleports of TP rooms that lead into it (destination within `reach` tiles of one
    of its spawns). Returns a list parallel to groups: dict(name, tps) or None."""
    cell = defaultdict(list)       # (z, x//16, y//16) -> [(group idx, x, y)]
    for gi, g in enumerate(groups):
        for sp_ in g:
            cell[(sp_["z"], sp_["x"] // 16, sp_["y"] // 16)].append((gi, sp_["x"], sp_["y"]))
    out = [None] * len(groups)
    for tx, ty, tz, (dx, dy, dz), text in signed_teleports(gmap):
        if not in_hub(tx, ty, tz, hubs):
            continue
        best, bd = None, 10 ** 9
        for ox in (-1, 0, 1):
            for oy in (-1, 0, 1):
                for gi, sx, sy in cell.get((dz, dx // 16 + ox, dy // 16 + oy), ()):
                    d = max(abs(sx - dx), abs(sy - dy))
                    if d < bd:
                        best, bd = gi, d
        if best is None or bd > reach:
            continue
        if out[best] is None:
            out[best] = {"names": [], "tps": []}
        out[best]["tps"].append((tx, ty, tz, text))
        out[best]["names"].append(text)
    for e in out:
        if e:
            c = defaultdict(int)
            for n_ in e["names"]:
                c[n_] += 1
            e["name"] = max(c, key=c.get)
    return out


def signed_teleports(gmap):
    """teleports with a sign next to them (up to 1 tile in any direction: signs stand beside or above/below): list of (x, y, z, dest, text)"""
    by_row = defaultdict(list)
    for x, y, z, t in gmap["texts"]:
        by_row[(x, y, z)].append(t)
    out = []
    for x, y, z, d in gmap["teleports"]:
        texts = [t for dx in (-1, 0, 1) for dy in (-1, 0, 1) for t in by_row.get((x + dx, y + dy, z), ())]
        if texts and len(texts[0]) <= 40:
            out.append((x, y, z, d, texts[0]))
    return out


def find_hubs(gmap, min_tps=6, size=40):
    """TP rooms: areas with many signed teleports that lead far away. Returns a list of (z, x1, y1, x2, y2)"""
    pts = [(x, y, z) for x, y, z, (dx, dy, dz), t in signed_teleports(gmap) if dz != z or max(abs(dx - x), abs(dy - y)) > 60]
    parent = list(range(len(pts)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for i in range(len(pts)):
        for j in range(i + 1, len(pts)):
            if pts[i][2] == pts[j][2] and abs(pts[i][0] - pts[j][0]) <= size and abs(pts[i][1] - pts[j][1]) <= size:
                parent[find(i)] = find(j)
    comp = defaultdict(list)
    for i, p_ in enumerate(pts):
        comp[find(i)].append(p_)
    hubs = []
    for c in comp.values():
        if len(c) >= min_tps:
            hubs.append((c[0][2], min(p_[0] for p_ in c) - 8, min(p_[1] for p_ in c) - 8, max(p_[0] for p_ in c) + 8, max(p_[1] for p_ in c) + 8))
    return hubs


def is_hub(group, hubs):
    """most of the spawns of the group stand inside a TP room"""
    inside = sum(1 for s in group if any(h[0] == s["z"] and h[1] <= s["x"] <= h[3] and h[2] <= s["y"] <= h[4] for h in hubs))
    return inside * 2 > len(group)


def build_hunts(spawns, monsters, cfg=None, link=None, min_spawns=4, legacy=False):
    """hunts of the map: spawns grouped by walking distance + names + manual overrides of hunts.json.
    A hunt that is the destination of a teleport of a TP room is always listed and takes the name written on the sign
    next to the teleport. TP rooms themselves (many teleports in one area) are not hunts."""
    if legacy:
        return H.hunts_from_spawns(spawns, monsters, 8, min_spawns, 45)
    ov = load_overrides()
    link = link or ov.get("linkDistance", 14)
    gmap = load_map(cfg)
    groups = refine(group_spawns(spawns, gmap, link), gmap, link, ov.get("maxSpawns", 120), ov.get("maxSpan", 130))
    groups, names = apply_overrides(groups, ov)
    hubs = find_hubs(gmap)
    keep = [i for i, g in enumerate(groups) if not is_hub(g, hubs)]
    groups, names = [groups[i] for i in keep], [names[i] for i in keep]
    ent = find_entrances(groups, gmap, hubs)
    given = [names[i] or (ent[i]["name"] if ent[i] and ent[i]["name"] else None) for i in range(len(groups))]
    hunts = H.aggregate_groups(groups, monsters, given, min_spawns, extras=ent)
    for h in hunts:
        cx, cy, cz = h["center"]
        h["place"] = place_name(cx, cy, cz, gmap)
        e = h.pop("extra", None)
        h["entrances"] = e["tps"] if e else []
        h["name"] = h["custom"] or (f"{h['place']}: {h['top']}" if h["place"] else h["top"])
    return hunts
