"""Generates the images of the spell tree window (client module game_spelltree).

Run:  python make_icons.py "<path to otclientv8-master>"
Writes into <client>/data/images/game/spelltree/:
  node_<state>.png (48px circles), key_<state>.png (56px keystones), glyph_a_half / glyph_b_half / glyph_a_full / glyph_b_full (64px),
  ring_48 / ring_56 / ring_64 (selection rings) and icon_<name>.png (32px white icons, tinted by the client).
To add an icon: write a function in ICONS (draws white shapes on a 256x256 RGBA canvas) and use its name as `icon` of a node.
"""
import math
import os
import sys

from PIL import Image, ImageDraw

S = 256  # drawing canvas of the icons (scaled down to 32px for smooth edges)
WHITE = (255, 255, 255, 255)
CLEAR = (0, 0, 0, 0)


def canvas():
    img = Image.new("RGBA", (S, S), CLEAR)
    return img, ImageDraw.Draw(img)


def flame():
    img, d = canvas()
    d.polygon([(128, 12), (178, 80), (206, 150), (190, 210), (150, 244), (106, 244), (66, 210), (50, 150), (76, 96), (98, 120), (110, 70)], fill=WHITE)
    d.polygon([(128, 130), (160, 180), (150, 222), (128, 232), (106, 222), (96, 180)], fill=CLEAR)
    return img


def sword():
    img, d = canvas()
    d.polygon([(128, 16), (152, 48), (152, 170), (104, 170), (104, 48)], fill=WHITE)
    d.rectangle([60, 170, 196, 192], fill=WHITE)
    d.rectangle([116, 192, 140, 238], fill=WHITE)
    d.ellipse([108, 228, 148, 254], fill=WHITE)
    return img


def crack():
    img, d = canvas()
    d.polygon([(32, 30), (224, 30), (224, 130), (128, 244), (32, 130)], fill=WHITE)
    d.polygon([(128, 30), (108, 90), (146, 120), (116, 170), (140, 244), (156, 244), (134, 170), (166, 120), (128, 90), (148, 30)], fill=CLEAR)
    return img


def wing():
    img, d = canvas()
    for x in (36, 112):
        d.polygon([(x, 40), (x + 70, 128), (x, 216), (x + 40, 216), (x + 110, 128), (x + 40, 40)], fill=WHITE)
    return img


def skull():
    img, d = canvas()
    d.ellipse([36, 20, 220, 190], fill=WHITE)
    d.rectangle([76, 150, 180, 238], fill=WHITE)
    d.ellipse([66, 90, 118, 150], fill=CLEAR)
    d.ellipse([138, 90, 190, 150], fill=CLEAR)
    d.polygon([(128, 150), (110, 182), (146, 182)], fill=CLEAR)
    for x in (100, 128, 156):
        d.rectangle([x - 4, 200, x + 4, 238], fill=CLEAR)
    return img


def burst():
    img, d = canvas()
    points = []
    for i in range(16):
        r = 118 if i % 2 == 0 else 52
        a = math.pi * i / 8 - math.pi / 2
        points.append((128 + r * math.cos(a), 128 + r * math.sin(a)))
    d.polygon(points, fill=WHITE)
    return img


def push():
    img, d = canvas()
    d.rectangle([24, 40, 52, 216], fill=WHITE)
    d.rectangle([64, 108, 156, 148], fill=WHITE)
    d.polygon([(150, 54), (238, 128), (150, 202)], fill=WHITE)
    return img


def bolt():
    img, d = canvas()
    d.polygon([(150, 10), (56, 140), (118, 140), (92, 246), (200, 100), (136, 100)], fill=WHITE)
    return img


def mark():
    img, d = canvas()
    d.ellipse([28, 28, 228, 228], outline=WHITE, width=22)
    d.ellipse([92, 92, 164, 164], fill=WHITE)
    for box in ([118, 4, 138, 70], [118, 186, 138, 252], [4, 118, 70, 138], [186, 118, 252, 138]):
        d.rectangle(box, fill=WHITE)
    return img


def cross():
    img, d = canvas()
    d.rectangle([92, 24, 164, 232], fill=WHITE)
    d.rectangle([24, 92, 232, 164], fill=WHITE)
    return img


def spread():
    img, d = canvas()
    centre, others = (128, 60), [(48, 196), (128, 214), (208, 196)]
    for p in others:
        d.line([centre, p], fill=WHITE, width=18)
    for p in [centre] + others:
        d.ellipse([p[0] - 34, p[1] - 34, p[0] + 34, p[1] + 34], fill=WHITE)
    return img


def meteor():
    img, d = canvas()
    d.polygon([(10, 20), (140, 110), (110, 140)], fill=WHITE)
    d.polygon([(10, 100), (100, 150), (80, 172)], fill=WHITE)
    d.ellipse([110, 100, 238, 228], fill=WHITE)
    d.ellipse([150, 140, 190, 180], fill=CLEAR)
    return img


def star():
    img, d = canvas()
    points = []
    for i in range(10):
        r = 122 if i % 2 == 0 else 52
        a = math.pi * i / 5 - math.pi / 2
        points.append((128 + r * math.cos(a), 134 + r * math.sin(a)))
    d.polygon(points, fill=WHITE)
    return img


def shield():
    img, d = canvas()
    d.polygon([(40, 28), (216, 28), (216, 130), (128, 238), (40, 130)], fill=WHITE)
    d.polygon([(76, 62), (180, 62), (180, 120), (128, 184), (76, 120)], fill=CLEAR)
    return img


def drop():
    img, d = canvas()
    d.polygon([(128, 14), (200, 120), (200, 160)], fill=WHITE)
    d.polygon([(128, 14), (56, 120), (56, 160)], fill=WHITE)
    d.ellipse([52, 90, 204, 242], fill=WHITE)
    return img


ICONS = {"flame": flame, "sword": sword, "crack": crack, "wing": wing, "skull": skull, "burst": burst, "push": push, "bolt": bolt,
         "mark": mark, "cross": cross, "spread": spread, "meteor": meteor, "star": star, "shield": shield, "drop": drop}

# --- circles (drawn 4x bigger, then scaled down for smooth edges) ----------------------------------------------------

STATES = {  # fill, ring
    "locked": ((30, 30, 34, 255), (84, 84, 90, 255)),
    "available": ((38, 36, 28, 255), (230, 192, 96, 255)),
    "partial": ((38, 84, 52, 255), (168, 224, 168, 255)),
    "owned": ((47, 111, 58, 255), (127, 224, 127, 255)),
    "pending": ((34, 26, 26, 255), (110, 70, 70, 255)),
}
GLYPH_COLORS = {"a": ((122, 58, 30, 255), (217, 128, 74, 255)), "b": ((30, 63, 122, 255), (74, 138, 217, 255))}
SCALE = 4


def circle(size, fill, ring, width):
    big = size * SCALE
    img = Image.new("RGBA", (big, big), CLEAR)
    d = ImageDraw.Draw(img)
    d.ellipse([0, 0, big - 1, big - 1], fill=ring)
    inset = width * SCALE
    d.ellipse([inset, inset, big - 1 - inset, big - 1 - inset], fill=fill)
    return img


def shrink(img, size):
    return img.resize((size, size), Image.LANCZOS)


def half(size, fill, ring, width, left):
    img = circle(size, fill, ring, width)
    big = size * SCALE
    # only the half is saved (size/2 x size), so each half is its own click area
    box = (0, 0, big // 2, big) if left else (big // 2, 0, big, big)
    return img.crop(box).resize((size // 2, size), Image.LANCZOS)


def selection_ring(size):
    big = size * SCALE
    img = Image.new("RGBA", (big, big), CLEAR)
    d = ImageDraw.Draw(img)
    d.ellipse([0, 0, big - 1, big - 1], outline=(255, 255, 255, 255), width=2 * SCALE)
    return shrink(img, size)


def main(client):
    out = os.path.join(client, "data", "images", "game", "spelltree")
    os.makedirs(out, exist_ok=True)

    for name, draw in ICONS.items():
        draw().resize((32, 32), Image.LANCZOS).save(os.path.join(out, "icon_%s.png" % name))

    for state, (fill, ring) in STATES.items():
        shrink(circle(48, fill, ring, 3), 48).save(os.path.join(out, "node_%s.png" % state))
        shrink(circle(56, fill, (232, 170, 60, 255) if state in ("locked", "available") else ring, 5), 56).save(os.path.join(out, "key_%s.png" % state))

    for letter, (fill, ring) in GLYPH_COLORS.items():
        shrink(circle(64, fill, ring, 4), 64).save(os.path.join(out, "glyph_%s_full.png" % letter))
        half(64, fill, ring, 4, letter == "a").save(os.path.join(out, "glyph_%s_half.png" % letter))

    for size in (48, 56, 64):
        selection_ring(size + 12).save(os.path.join(out, "ring_%d.png" % size))

    print("written to", out, "-", len(os.listdir(out)), "files")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
