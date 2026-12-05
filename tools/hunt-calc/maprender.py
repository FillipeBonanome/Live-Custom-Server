"""Images of the map for the hunts: the tiles of each hunt drawn with the client sprites (needs Tibia.dat / Tibia.spr, see
sprites.py), one PNG per hunt and floor in hunt_maps/, 16 px per tile. Also the icons of the monsters.

The images are generated locally and are not meant to be committed (the sprites belong to the game).
"""
import hashlib
import pickle
import struct
from collections import defaultdict

import numpy as np
from PIL import Image

import huntlib as H
import huntmap as HM
import sprites as SP

OUT = H.HERE / "hunt_maps"
TILE = 16               # pixels per tile in the saved images
PAD = 3                 # extra tiles read around a region: big sprites are drawn up and to the left of their tile


# ----------------------------------------------------------------------------- server id -> client id
def read_client_ids():
    """items.otb: server id -> client id (attribute 0x11)"""
    data = (H.ROOT / "data" / "items" / "items.otb").read_bytes()[4:]
    out = {}
    for depth, typ, raw in HM.iter_nodes(data):
        if depth != 1:
            continue
        props = HM.unesc(raw)
        i, sid, cid = 4, None, None
        while i + 3 <= len(props):
            at, ln = props[i], struct.unpack_from("<H", props, i + 1)[0]
            if at == 0x10 and ln == 2:
                sid = struct.unpack_from("<H", props, i + 3)[0]
            elif at == 0x11 and ln == 2:
                cid = struct.unpack_from("<H", props, i + 3)[0]
            i += 3 + ln
        if sid is not None and cid is not None:
            out[sid] = cid
    return out


# ----------------------------------------------------------------------------- tiles of the regions
def region_of(route, z):
    return route["x0"] - PAD, route["y0"] - PAD, route["x0"] + route["w"] + PAD, route["y0"] + route["h"] + PAD


def collect_tiles(routes, cfg):
    """(z, x, y) -> tuple of server item ids, only for the tiles near the drawn areas"""
    cells = set()
    for rt in routes:
        if not rt:
            continue
        for z in rt["floors"]:
            x1, y1, x2, y2 = region_of(rt, z)
            for cx in range(x1 >> 4, (x2 >> 4) + 1):
                for cy in range(y1 >> 4, (y2 >> 4) + 1):
                    cells.add((z, cx, cy))
    map_path = H.ROOT / "data" / "world" / str(cfg["mapName"])
    st = map_path.stat()
    sig = hashlib.md5(repr((st.st_size, int(st.st_mtime), sorted(cells))).encode()).hexdigest()
    cache = H.HERE / ".cache" / f"tiles_{sig[:12]}.pkl"
    if cache.exists():
        return pickle.loads(cache.read_bytes())
    data = map_path.read_bytes()[4:]
    tiles = {}
    base = [0, 0, 0]
    cur = None          # (key, items list) of the tile being read, or None when the tile is not wanted

    for depth, typ, raw in HM.iter_nodes(data):
        if typ == 6:
            if cur is not None and len(raw) >= 2:
                r = HM.unesc(raw) if b"\xfd" in raw else raw
                cur[1].append(r[0] | (r[1] << 8))
            continue
        if cur is not None:
            tiles[cur[0]] = tuple(cur[1])
            cur = None
        if typ == 4:
            base[:] = struct.unpack_from("<HHB", HM.unesc(raw), 0)
        elif typ in (5, 14):
            p = HM.unesc(raw)
            x, y, z = base[0] + p[0], base[1] + p[1], base[2]
            if (z, x >> 4, y >> 4) not in cells:
                continue
            items = []
            i = 2 + (4 if typ == 14 else 0)
            while i < len(p):
                at = p[i]
                if at == 3 and i + 5 <= len(p):
                    i += 5
                elif at == 9 and i + 3 <= len(p):
                    items.append(struct.unpack_from("<H", p, i + 1)[0])
                    i += 3
                else:
                    break
            cur = ((z, x, y), items)
    if cur is not None:
        tiles[cur[0]] = tuple(cur[1])
    cache.parent.mkdir(exist_ok=True)
    cache.write_bytes(pickle.dumps(tiles, protocol=4))
    return tiles


# ----------------------------------------------------------------------------- drawing
def draw_order(thing):
    if thing.ground:
        return 0
    if SP.A_GROUND_BORDER in thing.attrs:
        return 1
    if SP.A_ON_BOTTOM in thing.attrs:
        return 2
    if SP.A_ON_TOP in thing.attrs:
        return 4
    return 3


def render_region(client, tiles, cid_of, z, x1, y1, x2, y2):
    """RGB image (uint8) of the tiles x1..x2-1, y1..y2-1 of floor z at 32 px per tile, drawn like the client does"""
    w, h = x2 - x1, y2 - y1
    canvas = np.zeros((h * 32, w * 32, 4), dtype=np.uint8)
    for ty in range(y1 - 1, y2 + PAD):
        for tx in range(x1 - 1, x2 + PAD):
            items = tiles.get((z, tx, ty))
            if not items:
                continue
            things = []
            for sid in items:
                cid = cid_of.get(sid)
                t = client.items.get(cid) if cid else None
                if t is not None:
                    things.append(t)
            things.sort(key=draw_order)
            ox, oy = (tx - x1) * 32, (ty - y1) * 32
            elevation = 0
            for t in things:
                px = ox - t.disp[0] - elevation
                py = oy - t.disp[1] - elevation
                client.draw_thing(canvas, t, px, py, x=tx, y=ty, z=z)
                elevation = min(24, elevation + t.elev)
    rgb = canvas[..., :3].copy()
    return rgb


def save_png(rgb, path):
    img = Image.fromarray(rgb, "RGB")
    img = img.resize((img.width * TILE // 32, img.height * TILE // 32), Image.BOX)
    img.save(path, optimize=False, compress_level=6)


def render_hunts(routes, cfg, progress=True):
    """writes the images and returns, for every route, {"img": {z: file}} (None when there is no image)"""
    client = SP.Client()
    cid_of = read_client_ids()
    tiles = collect_tiles(routes, cfg)
    OUT.mkdir(exist_ok=True)
    map_path = H.ROOT / "data" / "world" / str(cfg["mapName"])
    stamp = f"{map_path.stat().st_size}-{int(map_path.stat().st_mtime)}"
    info, done, total = [], 0, sum(len(r["floors"]) for r in routes if r)
    for rt in routes:
        if not rt:
            info.append(None)
            continue
        files = {}
        for z in rt["floors"]:
            x1, y1 = rt["x0"], rt["y0"]
            x2, y2 = x1 + rt["w"], y1 + rt["h"]
            name = hashlib.md5(f"{stamp}|{z}|{x1}|{y1}|{x2}|{y2}|{TILE}".encode()).hexdigest()[:14] + ".png"
            path = OUT / name
            if not path.exists():
                save_png(render_region(client, tiles, cid_of, z, x1, y1, x2, y2), path)
            files[z] = name
            done += 1
            if progress and done % 100 == 0:
                print(f"  maps {done}/{total}", flush=True)
        info.append(files)
    return info


# ----------------------------------------------------------------------------- monster icons
def monster_icons(monsters_xml_looks, client=None, cid_of=None, size=32):
    """name(lower) -> base64 PNG of the monster (south, idle), at most `size` pixels on the longest side"""
    import base64
    import io
    client = client or SP.Client()
    cid_of = cid_of or read_client_ids()
    out = {}
    for key, look in monsters_xml_looks.items():
        canvas = np.zeros((64 + 32, 64 + 32, 4), dtype=np.uint8)
        try:
            if look.get("type"):
                th = client.creatures.get(look["type"])
                if th is None:
                    continue
                client.draw_thing(canvas, th, 64, 64, direction=2, colors=(look["head"], look["body"], look["legs"], look["feet"]))
            elif look.get("typeex"):
                th = client.items.get(cid_of.get(look["typeex"]))
                if th is None:
                    continue
                client.draw_thing(canvas, th, 64, 64)
            else:
                continue
        except Exception:
            continue
        img = SP.trim(canvas)
        im = Image.fromarray(np.ascontiguousarray(img), "RGBA")
        if max(im.size) > size:
            k = size / max(im.size)
            im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
        buf = io.BytesIO()
        im.save(buf, "PNG", optimize=True)
        out[key] = base64.b64encode(buf.getvalue()).decode()
    return out
