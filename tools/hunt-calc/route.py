"""Optimised hunting route of a hunt: stops (clusters of nearby spawns), walking distances around walls and through stairs,
a closed tour (exact for few stops, nearest neighbour + 2-opt otherwise) and the drawing data (walkable tiles and the path).
The time of a lap and the XP / gold per hour are computed from the route by evaluate_route() (the page has the same maths in JS).
"""
import base64
import hashlib
import json
import pickle
from collections import deque
from itertools import combinations

import numpy as np

import huntlib as H
import huntmap as HM

INF = 10 ** 9
STOP_RADIUS = 4


# ----------------------------------------------------------------------------- region graph
class Region:
    """walkable tiles around a hunt as an indexed graph (4 directions, stairs between floors)"""

    def __init__(self, gmap, x1, y1, x2, y2, zs, pad=10):
        arr = gmap["walk"]
        xs, ys, zz = arr & 32767, (arr >> 15) & 32767, arr >> 30
        sel = (xs >= x1 - pad) & (xs <= x2 + pad) & (ys >= y1 - pad) & (ys <= y2 + pad) & np.isin(zz, list(zs))
        keys = arr[sel].tolist()
        self.keys = keys
        self.index = {k: i for i, k in enumerate(keys)}
        self.adj = [[] for _ in keys]
        idx = self.index
        for i, k in enumerate(keys):
            x, y, z = k & 32767, (k >> 15) & 32767, k >> 30
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                j = idx.get(HM._key(x + dx, y + dy, z))
                if j is not None:
                    self.adj[i].append(j)
        for x, y, z, kind in gmap["stairs"]:
            if not (x1 - pad <= x <= x2 + pad and y1 - pad <= y <= y2 + pad):
                continue
            if kind == "down":
                tz, cx, cy = z + 1, x, y
            elif kind in HM.STAIR_SHIFT:
                dx, dy = HM.STAIR_SHIFT[kind]
                tz, cx, cy = z - 1, x + dx, y + dy
            else:
                continue
            a = idx.get(HM._key(x, y, z))
            if a is None:
                continue
            for ox in range(-1, 2):
                for oy in range(-1, 2):
                    b = idx.get(HM._key(cx + ox, cy + oy, tz))
                    if b is not None:
                        self.adj[a].append(b)
                        self.adj[b].append(a)

    def snap(self, x, y, z, radius=2):
        for r in range(radius + 1):
            for ox in range(-r, r + 1):
                for oy in range(-r, r + 1):
                    if max(abs(ox), abs(oy)) != r:
                        continue
                    i = self.index.get(HM._key(x + ox, y + oy, z))
                    if i is not None:
                        return i
        return None

    def bfs(self, src):
        dist = [-1] * len(self.keys)
        par = [-1] * len(self.keys)
        dist[src] = 0
        q = deque([src])
        adj = self.adj
        while q:
            u = q.popleft()
            du = dist[u] + 1
            for v in adj[u]:
                if dist[v] < 0:
                    dist[v] = du
                    par[v] = u
                    q.append(v)
        return dist, par

    def xyz(self, i):
        k = self.keys[i]
        return k & 32767, (k >> 15) & 32767, k >> 30


# ----------------------------------------------------------------------------- tour
def tour_length(order, d):
    return sum(d[order[i]][order[(i + 1) % len(order)]] for i in range(len(order)))


def solve_tour(d):
    """closed tour over the matrix d (list of lists). Exact (Held-Karp) up to 10 stops, heuristic above."""
    n = len(d)
    if n <= 2:
        return list(range(n))
    if n <= 10:
        full = 1 << (n - 1)
        best = [[INF] * (n - 1) for _ in range(full)]
        prev = [[-1] * (n - 1) for _ in range(full)]
        for j in range(n - 1):
            best[1 << j][j] = d[n - 1][j]
        for mask in range(1, full):
            for j in range(n - 1):
                if not (mask >> j) & 1 or best[mask][j] >= INF:
                    continue
                for k in range(n - 1):
                    if (mask >> k) & 1:
                        continue
                    nm = mask | (1 << k)
                    v = best[mask][j] + d[j][k]
                    if v < best[nm][k]:
                        best[nm][k] = v
                        prev[nm][k] = j
        mask, j, bv = full - 1, -1, INF
        for k in range(n - 1):
            v = best[mask][k] + d[k][n - 1]
            if v < bv:
                bv, j = v, k
        order = [n - 1]
        while j >= 0:
            order.append(j)
            mask, j = mask ^ (1 << j), prev[mask][j]
        return order[::-1] if order[0] == n - 1 else order
    # nearest neighbour from every start (cheap), keep the best, then 2-opt + or-opt
    best_order, best_len = None, INF
    for s in range(n):
        left, order = set(range(n)), [s]
        left.remove(s)
        while left:
            c = min(left, key=lambda j: d[order[-1]][j])
            order.append(c)
            left.remove(c)
        ln = tour_length(order, d)
        if ln < best_len:
            best_order, best_len = order, ln
    order = best_order
    improved = True
    while improved:
        improved = False
        for i in range(n - 1):
            for j in range(i + 2, n):
                if i == 0 and j == n - 1:
                    continue
                a, b, c, e = order[i], order[i + 1], order[j], order[(j + 1) % n]
                if d[a][c] + d[b][e] < d[a][b] + d[c][e]:
                    order[i + 1:j + 1] = order[i + 1:j + 1][::-1]
                    improved = True
        for i in range(n):                       # or-opt: move one stop to a better place
            node = order[i]
            rest = order[:i] + order[i + 1:]
            cur = tour_length(order, d)
            for j in range(len(rest)):
                cand = rest[:j + 1] + [node] + rest[j + 1:]
                if tour_length(cand, d) < cur:
                    order, improved = cand, True
                    break
    return order


# ----------------------------------------------------------------------------- stops
def make_stops(spawns, region, radius=STOP_RADIUS):
    """clusters of spawns (same floor, within `radius` tiles) -> stops with the walkable tile, monsters and respawn time"""
    pts = []
    skipped = 0
    for s in sorted(spawns, key=lambda s: (s["z"], s["x"], s["y"])):
        i = region.snap(s["x"], s["y"], s["z"])
        if i is None:
            skipped += 1
            continue
        pts.append((s, i))
    clusters = []
    for s, i in pts:
        for c in clusters:
            if c["z"] == s["z"] and max(abs(c["cx"] - s["x"]), abs(c["cy"] - s["y"])) <= radius:
                c["items"].append((s, i))
                n = len(c["items"])
                c["cx"] += (s["x"] - c["cx"]) / n
                c["cy"] += (s["y"] - c["cy"]) / n
                break
        else:
            clusters.append({"z": s["z"], "cx": float(s["x"]), "cy": float(s["y"]), "items": [(s, i)]})
    stops = []
    for c in clusters:
        s0, i0 = min(c["items"], key=lambda t: (t[0]["x"] - c["cx"]) ** 2 + (t[0]["y"] - c["cy"]) ** 2)
        mons = {}
        for s, _ in c["items"]:
            mons[s["name"].lower()] = mons.get(s["name"].lower(), 0) + 1
        stops.append({"tile": i0, "mons": mons, "resp": max(s["spawntime"] for s, _ in c["items"]), "n": len(c["items"])})
    return stops, skipped


# ----------------------------------------------------------------------------- build the route of a hunt
def b64_bits(bits, w, h):
    arr = np.packbits(np.array(bits, dtype=np.uint8).reshape(h, w), axis=None)
    return base64.b64encode(arr.tobytes()).decode()


def compress(points):
    """keeps only the corners of a tile path"""
    if len(points) <= 2:
        return points
    out = [points[0]]
    for a, b, c in zip(points, points[1:], points[2:]):
        if (b[0] - a[0], b[1] - a[1]) != (c[0] - b[0], c[1] - b[1]):
            out.append(b)
    out.append(points[-1])
    return out


def build_route(hunt, gmap, mon_index, radius=STOP_RADIUS):
    """route dict of one hunt, or None when it cannot be built (no walkable spawn)"""
    spawns = hunt["spawn_list"]
    xs, ys = [s["x"] for s in spawns], [s["y"] for s in spawns]
    zs = {s["z"] for s in spawns} | {s["z"] + dz for s in spawns for dz in (-1, 1)}
    region = Region(gmap, min(xs), min(ys), max(xs), max(ys), zs)
    stops, skipped = make_stops(spawns, region, radius)
    if not stops:
        return None
    n = len(stops)
    dists, pars = [], []
    for s in stops:
        d, p = region.bfs(s["tile"])
        dists.append(d)
        pars.append(p)
    # stops reachable from the biggest connected group
    comp = [[j for j in range(n) if dists[i][stops[j]["tile"]] >= 0] for i in range(n)]
    main = max(comp, key=lambda c: sum(stops[j]["n"] for j in c))
    keep = sorted(main)
    unreached = sum(stops[j]["n"] for j in range(n) if j not in keep)
    stops = [stops[j] for j in keep]
    dists = [dists[j] for j in keep]
    pars = [pars[j] for j in keep]
    n = len(stops)
    d = [[dists[i][stops[j]["tile"]] for j in range(n)] for i in range(n)]
    order = solve_tour(d)
    legs, paths = [], []
    for a in range(n):
        i, j = order[a], order[(a + 1) % n]
        legs.append(d[i][j] if n > 1 else 0)
        if n == 1 or i == j:
            paths.append([])
            continue
        tiles, cur = [], stops[j]["tile"]
        while cur != -1:
            tiles.append(cur)
            cur = pars[i][cur]
        tiles = tiles[::-1]
        segs, seg, zc = [], [], None
        for t in tiles:
            x, y, z = region.xyz(t)
            if z != zc:
                if seg:
                    segs.append((zc, compress(seg)))
                seg, zc = [], z
            seg.append((x, y))
        segs.append((zc, compress(seg)))
        paths.append(segs)
    # drawing: walkable tiles reachable from the stops, inside the region
    seen = set()
    for i in range(n):
        for t, dd in enumerate(dists[i]):
            if dd >= 0:
                seen.add(t)
    pts = [region.xyz(t) for t in seen]
    px1, px2 = min(p[0] for p in pts), max(p[0] for p in pts)
    py1, py2 = min(p[1] for p in pts), max(p[1] for p in pts)
    w, h = px2 - px1 + 1, py2 - py1 + 1
    floors = sorted({p[2] for p in pts})
    grid = {}
    for z in floors:
        bits = [0] * (w * h)
        for x, y, zz in pts:
            if zz == z:
                bits[(y - py1) * w + (x - px1)] = 1
        grid[z] = b64_bits(bits, w, h)
    out_stops = []
    for s in stops:
        x, y, z = region.xyz(s["tile"])
        out_stops.append({"x": x, "y": y, "z": z, "m": [[mon_index[k], c] for k, c in sorted(s["mons"].items()) if k in mon_index],
                          "r": s["resp"]})
    return {"x0": px1, "y0": py1, "w": w, "h": h, "floors": floors, "grid": grid, "stops": out_stops, "order": order, "legs": legs,
            "paths": [[[z, [c for xy in pts_ for c in xy]] for z, pts_ in segs] if segs else [] for segs in paths],
            "steps": sum(legs), "unreached": unreached, "skipped": skipped}


def routes_for(hunts, gmap, mon_index, cache=True):
    """routes of all hunts; cached in .cache/routes.pkl by the spawn list of each hunt"""
    path = H.HERE / ".cache" / "routes.pkl"
    store = {}
    if cache and path.exists():
        try:
            store = pickle.loads(path.read_bytes())
        except Exception:
            store = {}
    fresh = {}
    out = []
    for h in hunts:
        sig = hashlib.md5(json.dumps([sorted((s["x"], s["y"], s["z"], s["name"], s["spawntime"]) for s in h["spawn_list"]), STOP_RADIUS, 3]).encode()).hexdigest()
        r = store.get(sig)
        if r is None:
            r = build_route(h, gmap, mon_index)
        fresh[sig] = r
        out.append(r)
    if cache:
        path.parent.mkdir(exist_ok=True)
        path.write_bytes(pickle.dumps(fresh, protocol=4))
    return out


# ----------------------------------------------------------------------------- stats of a route
def player_speed(level):
    return 220 + 2 * (max(level, 1) - 1)


def evaluate_route(model, cfg, vocation, level, route, mons):
    """mons: monster index -> monster dict (xp_kill, gold_kill, level, dps, hp, elements). Returns the per-lap and per-hour numbers."""
    step_sec = model["groundSpeed"] / player_speed(level)
    walk = route["steps"] * step_sec
    fight = xp = gold = kills = sup_gold = 0.0
    lvl_w = pull_w = 0.0
    # reference respawn = median (weighted by monsters) of the stops; stops far above it (more than 10x, e.g. a typo in the
    # map) are ignored so that one of them does not stall the whole hunt
    weighted = sorted((s["r"], sum(cnt for _, cnt in s["m"])) for s in route["stops"])
    total_c, acc, r_ref = sum(w for _, w in weighted), 0, 0
    for r_, w_ in weighted:
        acc += w_
        if acc * 2 >= total_c:
            r_ref = r_
            break
    r_max = float(r_ref)
    for s in route["stops"]:
        c = sum(cnt for _, cnt in s["m"])
        if c == 0 or s["r"] > 10 * r_ref:
            continue
        pull = min(c, model["maxPull"])
        dps_sum = 0.0
        stop_fight = 0.0
        for mi, cnt in s["m"]:
            m = mons[mi]
            stop_fight += cnt * H.kill_time(model, cfg, vocation, level, pull, m)
            xp += cnt * m["xp_kill"]
            gold += cnt * m["gold_kill"]
            dps_sum += cnt * m["dps"]
            lvl_w += cnt * m["level"]
        kills += c
        pull_w += c * pull
        fight += stop_fight
        sup_gold += pull * (dps_sum / c) * model["hpDamageMitigation"] * stop_fight * model["goldPerHpHealed"]
    if kills == 0:
        return None
    nstops = sum(1 for s in route["stops"] if s["r"] <= 10 * r_ref and s["m"])
    lap = walk + fight + nstops * model["stopOverheadSeconds"]
    period = max(lap, r_max)
    laps_h = 3600 * model["routeEfficiency"] / period
    avg_pull = pull_w / kills
    hunt_level = (lvl_w / kills) * avg_pull ** model["huntLevelExponent"]
    if r_max > lap:
        limit = "respawn"
    else:
        limit = "caminhada" if walk > fight else "combate"
    return {"walk": walk, "fight": fight, "lap": lap, "period": period, "idle": period - lap, "limit": limit, "kills_lap": kills,
            "kills_h": kills * laps_h, "xp_h": xp * laps_h, "gold_h": gold * laps_h, "supplies_h": sup_gold * laps_h,
            "net_h": gold * laps_h - sup_gold * laps_h, "hunt_level": hunt_level, "safe": level >= hunt_level,
            "xp_lap": xp, "gold_lap": gold, "steps": route["steps"], "stops": nstops, "pull": avg_pull}
