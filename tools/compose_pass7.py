#!/usr/bin/env python3
"""Pass-7 art: high-contrast shop anvils, a big forge anvil, outlined swords."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path("/workspace/kilichane/assets/game")
GAME = ROOT


def new(w, h, color=(0, 0, 0, 0)):
    return Image.new("RGBA", (w, h), color)


def px(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def rect(im, x, y, w, h, c):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            px(im, xx, yy, c)


def hline(im, x, y, w, c):
    for xx in range(x, x + w):
        px(im, xx, y, c)


def vline(im, x, y, h, c):
    for yy in range(y, y + h):
        px(im, x, yy, c)


def outline(im, color=(24, 18, 16, 255)):
    """1px outline around opaque pixels (doesn't overwrite existing)."""
    src = im.copy()
    sp = src.load()
    for y in range(im.height):
        for x in range(im.width):
            if sp[x, y][3] > 0:
                continue
            hit = False
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < im.width and 0 <= ny < im.height and sp[nx, ny][3] > 120:
                    hit = True
                    break
            if hit:
                px(im, x, y, color)
    return im


def shop_anvil(level=1):
    """32x32 steel anvil with tile-consistent shading and a 1px outline."""
    im = new(32, 32)
    if level == 1:
        face = (132, 128, 124, 255)
        face_hi = (176, 170, 162, 255)
        face_lo = (96, 90, 86, 255)
        mid = (78, 72, 68, 255)
        mid_hi = (110, 102, 96, 255)
        dark = (36, 30, 28, 255)
        ink = (10, 8, 7, 255)
        gold = None
    elif level == 2:
        face = (90, 100, 114, 255)
        face_hi = (118, 128, 144, 255)
        face_lo = (62, 72, 86, 255)
        mid = (48, 58, 74, 255)
        mid_hi = (72, 86, 104, 255)
        dark = (22, 28, 40, 255)
        ink = (8, 10, 14, 255)
        gold = (196, 150, 48, 255)
    else:
        face = (150, 132, 96, 255)
        face_hi = (196, 176, 120, 255)
        face_lo = (110, 92, 64, 255)
        mid = (72, 56, 36, 255)
        mid_hi = (110, 88, 52, 255)
        dark = (36, 26, 16, 255)
        ink = (12, 8, 6, 255)
        gold = (220, 170, 48, 255)
    # contact shadow
    rect(im, 7, 29, 18, 2, (0, 0, 0, 80))
    # feet
    rect(im, 8, 24, 6, 6, dark)
    rect(im, 18, 24, 6, 6, dark)
    hline(im, 8, 24, 6, mid)
    hline(im, 18, 24, 6, mid)
    hline(im, 8, 29, 6, ink)
    hline(im, 18, 29, 6, ink)
    # waist / body with left shade and right edge
    rect(im, 11, 16, 10, 9, mid)
    vline(im, 11, 16, 9, dark)
    vline(im, 12, 16, 9, dark)
    vline(im, 13, 17, 7, mid_hi)
    vline(im, 20, 16, 9, dark)
    # lip under the face
    rect(im, 4, 13, 24, 4, mid)
    hline(im, 4, 13, 24, face_lo)
    # face: highlight, mid, underside
    rect(im, 5, 8, 22, 6, face)
    hline(im, 5, 8, 22, face_hi)
    hline(im, 6, 9, 20, face_hi)
    hline(im, 5, 13, 22, face_lo)
    # horn left
    rect(im, 1, 9, 5, 5, mid)
    rect(im, 1, 9, 4, 3, face)
    hline(im, 1, 9, 4, face_hi)
    px(im, 1, 10, face_lo)
    # heel / spike right
    rect(im, 27, 9, 4, 6, mid)
    rect(im, 27, 9, 4, 3, face)
    hline(im, 27, 9, 4, face_hi)
    if gold:
        hline(im, 11, 16, 10, gold)
        hline(im, 11, 17, 10, (140, 100, 28, 255))
        px(im, 16, 11, gold)
    outline(im, ink)
    return im


def forge_anvil(level=1):
    """96x64 close-up: readable horn, face, waist, feet."""
    im = new(96, 64)
    if level == 1:
        face = (200, 192, 180, 255)
        hi = (236, 228, 214, 255)
        mid = (110, 100, 94, 255)
        dark = (48, 40, 38, 255)
        ink = (16, 12, 10, 255)
        hole = (28, 22, 20, 255)
    else:
        face = (128, 140, 156, 255)
        hi = (176, 186, 200, 255)
        mid = (52, 68, 92, 255)
        dark = (22, 28, 44, 255)
        ink = (8, 10, 16, 255)
        hole = (16, 18, 28, 255)
        gold = (224, 184, 68, 255)
    # shadow on floor
    rect(im, 18, 56, 62, 5, (0, 0, 0, 60))
    # feet
    rect(im, 24, 48, 16, 10, dark)
    rect(im, 56, 48, 16, 10, dark)
    hline(im, 24, 57, 16, ink)
    hline(im, 56, 57, 16, ink)
    # waist
    rect(im, 34, 34, 28, 16, mid)
    vline(im, 34, 34, 16, dark)
    vline(im, 61, 34, 16, dark)
    hline(im, 34, 34, 28, (min(255, mid[0] + 20), min(255, mid[1] + 20), min(255, mid[2] + 20), 255))
    # body under face
    rect(im, 16, 22, 64, 14, mid)
    # face
    rect(im, 14, 12, 68, 14, mid)
    rect(im, 16, 12, 64, 10, face)
    hline(im, 16, 12, 64, hi)
    hline(im, 16, 21, 64, mid)
    # hardy hole
    rect(im, 60, 16, 5, 4, hole)
    # horn (left, long, taper)
    for i, x in enumerate(range(2, 16)):
        top = 14 + i // 4
        bot = 24 - i // 5
        for y in range(top, bot):
            c = hi if y == top else (face if y < top + 3 else mid)
            px(im, x, y, c)
    # right step / heel
    rect(im, 78, 16, 10, 12, mid)
    rect(im, 78, 16, 10, 6, face)
    hline(im, 78, 16, 10, hi)
    if level >= 2:
        hline(im, 34, 34, 28, gold)
        hline(im, 34, 35, 28, (160, 120, 40, 255))
        # maker's mark
        px(im, 48, 18, gold)
        px(im, 49, 18, gold)
        px(im, 48, 19, (160, 120, 40, 255))
        # slightly taller horn already from size; extra rivets
        px(im, 22, 20, hi)
        px(im, 74, 20, hi)
    outline(im, ink)
    return im


def punch_work_layers():
    """Dark outline + stronger highlight/fuller on existing work_* sheets."""
    ink = (22, 16, 14, 255)
    shine = (240, 236, 230, 255)
    fuller = (90, 92, 104, 255)
    for path in sorted(GAME.glob("work_*.png")):
        im = Image.open(path).convert("RGBA")
        pxd = im.load()
        # strengthen horizontal highlight (topmost opaque in each column)
        # and a darker mid-line fuller on blade sheets
        is_blade = path.name.endswith("_blade.png")
        is_hilt = path.name.endswith("_hilt.png")
        w, h = im.size
        if is_blade:
            for x in range(w):
                ys = [y for y in range(h) if pxd[x, y][3] > 120]
                if not ys:
                    continue
                top, bot = ys[0], ys[-1]
                mid = (top + bot) // 2
                # top highlight
                if pxd[x, top][3] > 0:
                    pxd[x, top] = shine
                if top + 1 <= bot and pxd[x, top + 1][3] > 0:
                    r, g, b, a = pxd[x, top + 1]
                    pxd[x, top + 1] = (min(255, r + 30), min(255, g + 30), min(255, b + 30), a)
                # fuller
                if mid != top and mid != bot and pxd[x, mid][3] > 0:
                    pxd[x, mid] = fuller
                if mid + 1 < bot and pxd[x, mid + 1][3] > 0:
                    pxd[x, mid + 1] = (70, 72, 82, 255)
        outline(im, ink)
        im.save(path)
        print("punched", path.name)


def main():
    a1 = shop_anvil(1)
    a1.save(GAME / "anvil.png")
    a2 = shop_anvil(2)
    a2.save(GAME / "anvil_lv2.png")
    a1.resize((128, 128), Image.NEAREST).save("/tmp/prev-shop-anvil.png")
    a2.resize((128, 128), Image.NEAREST).save("/tmp/prev-shop-anvil-lv2.png")
    f1 = forge_anvil(1)
    f1.save(GAME / "forge_anvil.png")
    f2 = forge_anvil(2)
    f2.save(GAME / "forge_anvil_lv2.png")
    f1.resize((96 * 3, 64 * 3), Image.NEAREST).save("/tmp/prev-forge-anvil.png")
    f2.resize((96 * 3, 64 * 3), Image.NEAREST).save("/tmp/prev-forge-anvil-lv2.png")
    punch_work_layers()
    # also punch composite short sword preview
    sw = Image.open(GAME / "work_short_sword.png")
    sw.resize((96 * 6, 28 * 6), Image.NEAREST).save("/tmp/prev-sword7.png")
    print("pass7 art written")


if __name__ == "__main__":
    main()
