"""Reader of the client files (Tibia.dat / Tibia.spr, protocol 8.60): item and outfit sprites as RGBA arrays.

The files are NOT part of this repository (they belong to the game); the path is found in this order:
  1. the environment variable HUNTCALC_CLIENT (a folder with Tibia.dat and Tibia.spr),
  2. tools/hunt-calc/client/,
  3. the 'Tibia Dat SPR' folder on the Desktop and the otclientv8 data folders next to the server.
"""
import os
import struct
from pathlib import Path

import numpy as np

import huntlib as H

# attribute ids of the 8.60 .dat (same numbers as OTClient's ThingAttr enum)
A_GROUND, A_GROUND_BORDER, A_ON_BOTTOM, A_ON_TOP = 0, 1, 2, 3
A_WRITABLE, A_WRITABLE_ONCE = 8, 9
A_LIGHT, A_DISPLACEMENT, A_ELEVATION, A_MINIMAP, A_LENS, A_CLOTH = 21, 24, 25, 28, 29, 32
U16_ATTRS = {A_GROUND, A_WRITABLE, A_WRITABLE_ONCE, A_ELEVATION, A_MINIMAP, A_LENS, A_CLOTH}


def find_client():
    cands = []
    if os.environ.get("HUNTCALC_CLIENT"):
        cands.append(Path(os.environ["HUNTCALC_CLIENT"]))
    cands.append(H.HERE / "client")
    cands.append(H.ROOT.parent / "otclientv8-master" / "data" / "things" / "860")   # the client of this server (outfits 10.98 imported, extended)
    for base in (H.ROOT.parents[2], H.ROOT.parents[3], Path.home() / "Desktop"):
        cands += [base / "Tibia Dat SPR", base / "otclientv8-master" / "data" / "things" / "860", base / "phoenix" / "data" / "things" / "860"]
    for c in cands:
        if (c / "Tibia.dat").exists() and (c / "Tibia.spr").exists():
            return c
    return None


class Thing:
    __slots__ = ("attrs", "w", "h", "layers", "px", "py", "pz", "phases", "sprites", "disp", "elev", "ground")

    def sprite_id(self, w, h, layer, x, y, z, phase):
        i = ((((((phase % self.phases) * self.pz + z) * self.py + y) * self.px + x) * self.layers + layer) * self.h + h) * self.w + w
        return self.sprites[i]


class Client:
    def __init__(self, folder=None):
        folder = Path(folder) if folder else find_client()
        if folder is None:
            raise FileNotFoundError("Tibia.dat / Tibia.spr not found (see the docstring of sprites.py)")
        self.folder = folder
        otfi = folder / "Tibia.otfi"
        # "extended: true" (OTClient): u32 sprite ids in the .dat and a u32 sprite count in the .spr
        self.extended = otfi.exists() and "extended: true" in otfi.read_text(errors="replace")
        self._parse_dat((folder / "Tibia.dat").read_bytes())
        self._spr = (folder / "Tibia.spr").read_bytes()
        if self.extended:
            count = struct.unpack_from("<I", self._spr, 4)[0]
            self._offsets = np.frombuffer(self._spr, dtype="<u4", count=count, offset=8)
        else:
            count = struct.unpack_from("<H", self._spr, 4)[0]
            self._offsets = np.frombuffer(self._spr, dtype="<u4", count=count, offset=6)
        self.sprite_count = count
        self._cache = {}

    # ------------------------------------------------------------------ .dat
    def _parse_dat(self, d):
        pos = 4
        n_items, n_creatures, n_effects, n_missiles = struct.unpack_from("<4H", d, pos)
        pos += 8
        self.items, self.creatures = {}, {}

        def read_thing(pos):
            t = Thing()
            t.attrs, t.disp, t.elev = {}, (0, 0), 0
            while True:
                a = d[pos]
                pos += 1
                if a == 0xFF:
                    break
                if a in U16_ATTRS:
                    t.attrs[a] = struct.unpack_from("<H", d, pos)[0]
                    pos += 2
                elif a == A_LIGHT:
                    pos += 4
                elif a == A_DISPLACEMENT:
                    t.disp = struct.unpack_from("<HH", d, pos)
                    pos += 4
                else:
                    t.attrs[a] = True
            t.elev = t.attrs.get(A_ELEVATION, 0)
            t.ground = A_GROUND in t.attrs
            t.w, t.h = d[pos], d[pos + 1]
            pos += 2
            if t.w > 1 or t.h > 1:
                pos += 1
            t.layers, t.px, t.py, t.pz, t.phases = d[pos:pos + 5]
            pos += 5
            n = t.w * t.h * t.layers * t.px * t.py * t.pz * t.phases
            sw = 4 if self.extended else 2
            t.sprites = struct.unpack_from(f"<{n}{'I' if self.extended else 'H'}", d, pos)
            pos += sw * n
            return t, pos

        for cid in range(100, n_items + 1):
            self.items[cid], pos = read_thing(pos)
        for cid in range(1, n_creatures + 1):
            self.creatures[cid], pos = read_thing(pos)
        for _ in range(n_effects + n_missiles):
            _, pos = read_thing(pos)
        if pos != len(d):
            raise ValueError(f"unexpected end of .dat ({pos} of {len(d)}): the file is not a 8.60 client")

    # ------------------------------------------------------------------ .spr
    def sprite(self, sid):
        """32x32x4 uint8 RGBA array (None for an empty sprite)"""
        if sid == 0 or sid > self.sprite_count:
            return None
        got = self._cache.get(sid)
        if got is not None:
            return got
        addr = int(self._offsets[sid - 1])
        if addr == 0:
            return None
        d = self._spr
        size = struct.unpack_from("<H", d, addr + 3)[0]
        pos, end = addr + 5, addr + 5 + size
        px = np.zeros((32 * 32, 4), dtype=np.uint8)
        i = 0
        while pos < end and i < 1024:
            transparent, colored = struct.unpack_from("<HH", d, pos)
            pos += 4
            i += transparent
            if colored:
                chunk = np.frombuffer(d, dtype=np.uint8, count=colored * 3, offset=pos).reshape(colored, 3)
                j = min(colored, 1024 - i)
                px[i:i + j, :3] = chunk[:j]
                px[i:i + j, 3] = 255
                i += j
                pos += colored * 3
        arr = px.reshape(32, 32, 4)
        self._cache[sid] = arr
        return arr

    # ------------------------------------------------------------------ outfits
    @staticmethod
    def outfit_color(c):
        """RGB of an outfit palette index (0..132), as OTClient computes it"""
        steps, values = 19, 7
        if c >= steps * values:
            c = 0
        if c % steps != 0:
            h = (c % steps) / 18.0
            s, v = {0: (0.25, 1.0), 1: (0.25, 0.75), 2: (0.5, 0.75), 3: (0.667, 0.75), 4: (1.0, 1.0), 5: (1.0, 0.75), 6: (1.0, 0.5)}[c // steps]
        else:
            h, s, v = 0.0, 0.0, 1 - (c // steps) / values
        if s == 0:
            g = int(v * 255)
            return g, g, g
        h6 = (h % 1.0) * 6
        i = int(h6)
        f = h6 - i
        p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
        r, g, b = [(v, t, p), (q, v, p), (p, v, t), (p, q, v), (t, p, v), (v, p, q)][i % 6]
        return int(r * 255), int(g * 255), int(b * 255)

    def draw_thing(self, canvas, thing, ox, oy, x=0, y=0, z=0, direction=0, addon=0, colors=None, phase=0):
        """draws a thing on `canvas` (H x W x 4 uint8) with its bottom-right tile at pixel (ox, oy); returns nothing"""
        for layer in range(thing.layers):
            for h in range(thing.h):
                for w in range(thing.w):
                    sid = thing.sprite_id(w, h, layer, direction % thing.px, addon % thing.py, z % thing.pz, phase)
                    spr = self.sprite(sid)
                    if spr is None:
                        continue
                    if layer == 1 and colors:
                        spr = self.colorize(spr, colors)
                    over(canvas, spr, ox - w * 32, oy - h * 32)

    def colorize(self, mask, colors):
        """the second layer of an outfit: yellow = head, red = body, green = legs, blue = feet (intensity kept)"""
        head, body, legs, feet = [self.outfit_color(c) for c in colors]
        out = np.zeros_like(mask)
        r, g, b, a = [mask[..., i].astype(np.int32) for i in range(4)]
        for cond, col, inten in (((r > 0) & (g > 0) & (b == 0), head, np.maximum(r, g)), ((r > 0) & (g == 0) & (b == 0), body, r),
                                 ((g > 0) & (r == 0) & (b == 0), legs, g), ((b > 0) & (r == 0) & (g == 0), feet, b)):
            cond = cond & (a > 0)
            for k in range(3):
                out[..., k][cond] = (col[k] * inten[cond] // 255).astype(np.uint8)
            out[..., 3][cond] = 255
        return out


def over(canvas, spr, x, y):
    """alpha 'over' of a 32x32 RGBA sprite on the canvas at pixel (x, y) (clipped)"""
    h, w = canvas.shape[:2]
    sx0, sy0 = max(0, -x), max(0, -y)
    sx1, sy1 = min(spr.shape[1], w - x), min(spr.shape[0], h - y)
    if sx1 <= sx0 or sy1 <= sy0:
        return
    src = spr[sy0:sy1, sx0:sx1]
    dst = canvas[y + sy0:y + sy1, x + sx0:x + sx1]
    a = src[..., 3:4].astype(np.uint16)
    if a.min() == 255:
        dst[...] = src
        return
    mask = a > 0
    if not mask.any():
        return
    blended = (src[..., :3].astype(np.uint16) * a + dst[..., :3].astype(np.uint16) * (255 - a)) // 255
    dst_a = np.maximum(dst[..., 3:4], src[..., 3:4])
    dst[...] = np.where(mask, np.concatenate([blended, dst_a], axis=-1), dst).astype(np.uint8)


def trim(img):
    """crops the transparent border of an RGBA array"""
    ys, xs = np.nonzero(img[..., 3])
    if len(ys) == 0:
        return img[:1, :1]
    return img[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
