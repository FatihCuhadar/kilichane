#!/usr/bin/env python3
"""CC0 original pixel art for the 320×180 HUD/forge pass."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path("/workspace/kilichane/assets")
GAME = ROOT / "game"
UI = ROOT / "ui"
FX = ROOT / "fx"
ANIM = GAME / "anim"
for d in (GAME, UI, FX, ANIM):
    d.mkdir(parents=True, exist_ok=True)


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
    rect(im, x, y, w, 1, c)


def vline(im, x, y, h, c):
    rect(im, x, y, 1, h, c)


# --- palettes ---
INK = (28, 18, 12, 255)
CREAM = (236, 224, 198, 255)
GOLD = (232, 190, 80, 255)
GOLD_D = (168, 120, 40, 255)
WOOD = (124, 78, 40, 255)
WOOD_D = (82, 50, 24, 255)
WOOD_L = (160, 108, 58, 255)
IRON = (120, 122, 128, 255)
IRON_D = (70, 72, 80, 255)
IRON_L = (180, 184, 190, 255)
STEEL = (168, 184, 200, 255)
STEEL_D = (88, 104, 124, 255)
STEEL_L = (220, 230, 236, 255)
COPPER = (196, 112, 54, 255)
BROWN = (96, 58, 32, 255)
ORANGE = (232, 130, 40, 255)
YEL = (255, 220, 90, 255)
WHITE = (255, 255, 255, 255)
RED_D = (120, 32, 20, 255)


# Tiny 3x5 caps for signs (A-Z, space)
FONT = {
    "A": ["010", "101", "111", "101", "101"],
    "B": ["110", "101", "110", "101", "110"],
    "C": ["011", "100", "100", "100", "011"],
    "D": ["110", "101", "101", "101", "110"],
    "E": ["111", "100", "110", "100", "111"],
    "F": ["111", "100", "110", "100", "100"],
    "G": ["011", "100", "101", "101", "011"],
    "H": ["101", "101", "111", "101", "101"],
    "I": ["111", "010", "010", "010", "111"],
    "K": ["101", "101", "110", "101", "101"],
    "L": ["100", "100", "100", "100", "111"],
    "M": ["101", "111", "111", "101", "101"],
    "N": ["110", "101", "101", "101", "101"],
    "O": ["010", "101", "101", "101", "010"],
    "P": ["110", "101", "110", "100", "100"],
    "R": ["110", "101", "110", "101", "101"],
    "S": ["011", "100", "010", "001", "110"],
    "T": ["111", "010", "010", "010", "010"],
    "U": ["101", "101", "101", "101", "011"],
    "V": ["10001", "10001", "01010", "01010", "00100"],
    "Y": ["101", "101", "010", "010", "010"],
    "Z": ["111", "001", "010", "100", "111"],
    " ": ["000", "000", "000", "000", "000"],
}


def blit_text(im, x, y, text, color, scale=1):
    cx = x
    for ch in text.upper():
        g = FONT.get(ch, FONT[" "])
        for row, line in enumerate(g):
            for col, bit in enumerate(line):
                if bit == "1":
                    for yy in range(scale):
                        for xx in range(scale):
                            px(im, cx + col * scale + xx, y + row * scale + yy, color)
        cx += 4 * scale


# ----- HUD icons 12x12 -----
def icon_stock():
    im = new(12, 12)
    rect(im, 2, 4, 8, 6, WOOD)
    hline(im, 2, 4, 8, WOOD_L)
    hline(im, 2, 9, 8, WOOD_D)
    vline(im, 2, 4, 6, WOOD_D)
    vline(im, 9, 4, 6, WOOD_D)
    hline(im, 3, 6, 6, WOOD_D)
    rect(im, 5, 3, 2, 2, GOLD)  # latch
    return im


def icon_anvil():
    im = new(12, 12)
    rect(im, 2, 3, 8, 2, IRON_L)  # face
    rect(im, 3, 5, 6, 2, IRON)
    rect(im, 5, 7, 2, 3, IRON_D)  # leg
    hline(im, 4, 10, 4, IRON_D)
    px(im, 2, 4, IRON)
    px(im, 9, 3, IRON_L)  # horn
    return im


def icon_day():
    im = new(12, 12)
    # sun
    rect(im, 4, 4, 4, 4, YEL)
    for x, y in [(6, 1), (6, 10), (1, 6), (10, 6), (3, 3), (8, 3), (3, 8), (8, 8)]:
        px(im, x, y, GOLD)
    return im


def icon_flame():
    im = new(12, 12)
    # flame
    for y, xs in [(10, range(4, 8)), (9, range(3, 9)), (8, range(3, 9)), (7, range(4, 9)),
                  (6, range(4, 8)), (5, range(5, 8)), (4, range(5, 8)), (3, range(5, 7)), (2, [6])]:
        for x in xs:
            px(im, x, y, ORANGE)
    for y, xs in [(9, range(5, 7)), (8, range(5, 7)), (7, [6])]:
        for x in xs:
            px(im, x, y, YEL)
    return im


def icon_hammer():
    im = new(12, 12)
    # handle
    for i in range(7):
        px(im, 3 + i, 8 - i, BROWN)
        px(im, 4 + i, 8 - i, WOOD_L)
    # head
    rect(im, 7, 1, 4, 4, IRON)
    hline(im, 7, 1, 4, IRON_L)
    vline(im, 10, 1, 4, IRON_D)
    return im


def icon_sep():
    im = new(4, 12)
    vline(im, 1, 2, 8, (90, 70, 40, 180))
    vline(im, 2, 2, 8, (40, 28, 16, 180))
    return im


# ----- speech bubble 9-slice and tail -----
def bubble_slice():
    # 16x16 9-slice, 5px corners
    im = new(16, 16, (20, 14, 10, 240))
    # cream-gold border
    hline(im, 0, 0, 16, GOLD_D)
    hline(im, 0, 15, 16, GOLD_D)
    vline(im, 0, 0, 16, GOLD_D)
    vline(im, 15, 0, 16, GOLD_D)
    hline(im, 1, 1, 14, GOLD)
    hline(im, 1, 14, 14, CREAM)
    vline(im, 1, 1, 14, GOLD)
    vline(im, 14, 1, 14, CREAM)
    return im


def bubble_tail():
    # 11x7 pointing down, matches bubble fill
    im = new(11, 7)
    fill = (20, 14, 10, 240)
    # triangle
    rows = [
        (0, 11, GOLD_D),
        (1, 9, GOLD),
        (2, 7, fill),
        (3, 5, fill),
        (4, 3, fill),
        (5, 1, GOLD_D),
    ]
    # simpler pixel tail
    for y in range(7):
        w = 11 - y * 2
        x = y
        if w <= 0:
            break
        for i in range(w):
            c = GOLD_D if y == 0 or i == 0 or i == w - 1 or y == 6 or w <= 2 else fill
            if 0 < y < 6 and 0 < i < w - 1:
                c = fill
            if y == 0:
                c = GOLD_D
            px(im, x + i, y, c)
    return im


# ----- ore stall overlay 80x80, placed near (0, 56) -----
def ore_stall():
    im = new(88, 88)
    # awning poles
    rect(im, 8, 28, 3, 44, WOOD_D)
    rect(im, 72, 28, 3, 44, WOOD_D)
    # striped awning
    for i, c in enumerate([(180, 50, 36, 255), (220, 190, 140, 255), (180, 50, 36, 255),
                           (220, 190, 140, 255), (180, 50, 36, 255), (220, 190, 140, 255)]):
        rect(im, 6 + i * 12, 20, 12, 12, c)
    hline(im, 6, 20, 72, WOOD_D)
    hline(im, 6, 31, 72, WOOD_D)
    # counter
    rect(im, 6, 60, 74, 10, WOOD)
    hline(im, 6, 60, 74, WOOD_L)
    hline(im, 6, 69, 74, WOOD_D)
    rect(im, 8, 70, 8, 10, WOOD_D)
    rect(im, 70, 70, 8, 10, WOOD_D)
    # crates / ore on counter
    rect(im, 12, 50, 14, 10, WOOD_D)
    hline(im, 12, 50, 14, WOOD_L)
    # iron lumps
    rect(im, 16, 46, 6, 5, IRON)
    px(im, 17, 45, IRON_L)
    rect(im, 22, 47, 5, 4, IRON_D)
    # copper lumps
    rect(im, 54, 50, 16, 10, WOOD_D)
    rect(im, 58, 46, 6, 5, COPPER)
    px(im, 59, 45, (220, 150, 80, 255))
    rect(im, 64, 48, 5, 3, (160, 80, 36, 255))
    # hanging sign — slightly wider so a pointed 4-wide V fits
    vline(im, 42, 2, 8, WOOD_D)
    vline(im, 43, 2, 8, WOOD)
    rect(im, 16, 8, 54, 13, WOOD_D)
    hline(im, 16, 8, 54, WOOD_L)
    vline(im, 16, 8, 13, WOOD_L)
    vline(im, 69, 8, 13, WOOD)
    # Hand-spaced letters so V is clearly not U
    def letter(im, x, y, rows, col=CREAM):
        for r, line in enumerate(rows):
            for c, bit in enumerate(line):
                if bit == "1":
                    px(im, x + c, y + r, col)
    # 5-wide V so it cannot be read as Y (old 4-wide point looked like CEYHER).
    glyphs = {
        "C": ["01110", "10001", "10000", "10001", "01110"],
        "E": ["11111", "10000", "11110", "10000", "11111"],
        "V": ["10001", "10001", "01010", "01010", "00100"],
        "H": ["10001", "10001", "11111", "10001", "10001"],
        "R": ["11110", "10001", "11110", "10010", "10001"],
    }
    cx = 22
    for ch in "CEVHER":
        letter(im, cx, 11, glyphs[ch])
        cx += 7
    return im


# ----- distinct anvils -----
def anvil_lv1():
    # keep similar silhouette, warm grey iron (used only if we want a refresh)
    im = new(32, 32)
    # horn + face
    rect(im, 4, 8, 24, 6, (140, 132, 118, 255))
    hline(im, 4, 8, 24, (200, 190, 170, 255))
    rect(im, 2, 10, 5, 3, (150, 140, 124, 255))  # horn
    rect(im, 24, 10, 7, 4, (110, 104, 96, 255))  # heel
    # body
    rect(im, 8, 14, 14, 6, (96, 88, 78, 255))
    # legs
    rect(im, 9, 20, 4, 8, (80, 72, 64, 255))
    rect(im, 17, 20, 4, 8, (80, 72, 64, 255))
    hline(im, 8, 27, 14, (60, 52, 44, 255))
    return im


def anvil_lv2():
    """Clearly different: steel-blue body, gold bands, taller horn, rivets."""
    im = new(32, 32)
    # taller, bluer
    face = STEEL_L
    body = STEEL
    dark = STEEL_D
    # long horn
    rect(im, 1, 7, 8, 4, body)
    hline(im, 1, 7, 8, face)
    px(im, 1, 8, dark)
    # face / table — wider and brighter
    rect(im, 6, 6, 20, 7, body)
    hline(im, 6, 6, 20, face)
    hline(im, 6, 7, 20, (240, 248, 255, 255))
    hline(im, 6, 12, 20, dark)
    # gold band under the face
    hline(im, 7, 13, 18, GOLD)
    hline(im, 7, 14, 18, GOLD_D)
    # heel block
    rect(im, 22, 8, 9, 6, body)
    hline(im, 22, 8, 9, face)
    # hardy hole
    px(im, 24, 9, dark)
    px(im, 25, 9, INK)
    # body waist
    rect(im, 10, 15, 12, 5, dark)
    # gold rivets
    px(im, 12, 16, GOLD)
    px(im, 19, 16, GOLD)
    # legs — splayed, steel
    rect(im, 8, 20, 5, 9, dark)
    rect(im, 19, 20, 5, 9, dark)
    hline(im, 7, 28, 7, INK)
    hline(im, 18, 28, 7, INK)
    # small maker mark on face
    px(im, 15, 9, GOLD)
    px(im, 16, 9, GOLD_D)
    return im


def anvil_lv3():
    im = new(32, 32)
    face = (255, 230, 160, 255)
    body = (180, 140, 70, 255)
    dark = (110, 80, 30, 255)
    rect(im, 1, 6, 8, 4, body)
    hline(im, 1, 6, 8, face)
    rect(im, 6, 5, 20, 8, body)
    hline(im, 6, 5, 20, face)
    hline(im, 6, 6, 20, WHITE)
    rect(im, 22, 7, 9, 7, body)
    hline(im, 7, 13, 18, (80, 180, 220, 255))  # blue-steel inlay
    rect(im, 10, 14, 12, 5, dark)
    px(im, 12, 15, WHITE)
    px(im, 19, 15, WHITE)
    rect(im, 8, 19, 5, 10, dark)
    rect(im, 19, 19, 5, 10, dark)
    hline(im, 7, 28, 7, INK)
    hline(im, 18, 28, 7, INK)
    return im


# ----- swords: hilt (color-stable) + blade (grayscale mid for modulate) -----
def sword_parts(kind="short"):
    w, h = 96, 28
    hilt = new(w, h)
    blade = new(w, h)
    mid = (180, 180, 190, 255)  # mid grey steel — tints well
    edge = (230, 230, 235, 255)
    shade = (110, 112, 120, 255)

    if kind in ("short", "pala", "yatagan"):
        # pommel
        rect(hilt, 2, 11, 5, 6, IRON)
        px(hilt, 3, 12, GOLD)
        px(hilt, 4, 13, GOLD)
        # grip
        rect(hilt, 7, 11, 10, 6, BROWN)
        for i in range(0, 10, 2):
            hline(hilt, 7, 11 + (i % 3), 10, WOOD_L)
        # guard
        rect(hilt, 16, 8, 5, 12, IRON)
        hline(hilt, 16, 8, 5, IRON_L)
        vline(hilt, 16, 8, 12, IRON_D)
        if kind == "pala":
            # curved downward blade
            for x in range(21, 94):
                t = (x - 21) / 73
                top = int(9 + t * 4)
                bot = int(19 + t * 5)
                for y in range(top, bot):
                    c = edge if y == top or y == bot - 1 else mid
                    if y > (top + bot) // 2:
                        c = shade if y != bot - 1 else edge
                    px(blade, x, y, c)
                if 8 < x < 90 and (x % 8 == 0):
                    px(blade, x, (top + bot) // 2, (160, 160, 170, 255))
        elif kind == "yatagan":
            for x in range(21, 94):
                t = (x - 21) / 73
                # slight S recurve
                top = int(8 + t * 2 + (1 if 0.4 < t < 0.8 else 0))
                bot = int(18 + t * 3)
                for y in range(top, bot):
                    c = edge if y == top or y == bot - 1 else mid
                    px(blade, x, y, c)
        else:
            # straight short sword: tall ricasso, strong taper, sharp tip, fuller
            # pommel/grip/guard already drawn; reinforce them for silhouette
            rect(hilt, 1, 10, 6, 8, IRON)
            px(hilt, 2, 11, GOLD)
            px(hilt, 3, 13, GOLD)
            px(hilt, 4, 12, GOLD)
            px(hilt, 3, 15, IRON_L)
            rect(hilt, 7, 11, 10, 6, BROWN)
            for i in range(0, 10, 2):
                hline(hilt, 7, 12 + (i % 3), 10, WOOD_L)
            # wide crossguard
            rect(hilt, 16, 5, 6, 18, IRON)
            hline(hilt, 16, 5, 6, IRON_L)
            hline(hilt, 16, 22, 6, IRON_D)
            vline(hilt, 16, 5, 18, IRON_D)
            vline(hilt, 21, 5, 18, IRON_L)
            for x in range(22, 90):
                t = (x - 22) / 68.0
                # 16px at ricasso → 2px near the tip
                half = int(round(8 * (1.0 - t * 0.85)))
                half = max(1, half)
                cy = 14
                top, bot = cy - half, cy + half
                for y in range(top, bot):
                    if y == top or y == bot - 1:
                        c = edge
                    elif y in (cy - 1, cy):
                        c = (150, 152, 165, 255)  # darker fuller, survives heat tint
                    elif y > cy:
                        c = shade
                    else:
                        c = mid
                    px(blade, x, y, c)
            # needle tip
            px(blade, 90, 13, edge)
            px(blade, 91, 14, edge)
            px(blade, 90, 14, mid)
            px(blade, 91, 13, edge)
            px(blade, 92, 14, edge)
            px(blade, 93, 14, edge)

    elif kind in ("knife", "dagger"):
        rect(hilt, 3, 12, 4, 5, IRON if kind == "knife" else COPPER)
        rect(hilt, 7, 12, 8, 5, BROWN)
        hline(hilt, 7, 13, 8, WOOD_L)
        rect(hilt, 14, 10, 3, 9, IRON if kind == "knife" else COPPER)
        for x in range(17, 70):
            t = (x - 17) / 53
            inset = int(t * 4)
            top, bot = 10 + inset, 18 - inset
            for y in range(top, max(bot, top + 1)):
                px(blade, x, y, edge if y in (top, bot - 1) else mid)
        if 70 < w:
            px(blade, 70, 13, edge)

    elif kind == "spear":
        rect(hilt, 2, 13, 28, 3, WOOD)  # shaft
        hline(hilt, 2, 13, 28, WOOD_L)
        rect(hilt, 28, 11, 4, 7, IRON)
        # leaf head
        for x in range(32, 80):
            t = (x - 32) / 48
            half = int(5 * (1 - abs(t - 0.35) * 2))
            half = max(1, half)
            for y in range(14 - half, 15 + half):
                px(blade, x, y, edge if y in (14 - half, 14 + half) else mid)

    elif kind == "horseshoe":
        # U shape as the "blade" (the work piece)
        for x in range(30, 60):
            for y in range(6, 24):
                # U: thick sides and bottom, open top
                left = 32 <= x <= 37
                right = 52 <= x <= 57
                bottom = 18 <= y <= 23 and 32 <= x <= 57
                if left or right or bottom:
                    px(blade, x, y, mid if y < 22 else shade)
        rect(hilt, 20, 8, 8, 4, BROWN)  # tongs hint

    elif kind == "shield":
        # round shield
        cx, cy, r = 50, 14, 11
        for y in range(h):
            for x in range(w):
                d2 = (x - cx) ** 2 + (y - cy) ** 2
                if d2 <= r * r:
                    c = mid if d2 < (r - 1) ** 2 else edge
                    px(blade, x, y, c)
        # boss
        rect(hilt, cx - 2, cy - 2, 4, 4, GOLD)
        # grip behind (left)
        rect(hilt, 20, 12, 10, 4, BROWN)

    else:  # generic / cauldron
        rect(hilt, 20, 8, 8, 4, BROWN)
        rect(blade, 36, 8, 28, 14, mid)
        hline(blade, 36, 8, 28, edge)
        hline(blade, 36, 21, 28, shade)
        # handles
        hline(blade, 32, 10, 5, shade)
        hline(blade, 64, 10, 5, shade)

    return hilt, blade


def compose_sword(kind):
    hilt, blade = sword_parts(kind)
    out = new(96, 28)
    out.alpha_composite(blade)
    out.alpha_composite(hilt)
    return out, hilt, blade


# ----- hammer (pivot near handle end) -----
def hammer_sprite():
    im = new(40, 40)
    # handle from (10, 32) to (22, 12)
    for i in range(22):
        x = 12 + int(i * 0.5)
        y = 34 - i
        px(im, x, y, BROWN)
        px(im, x + 1, y, WOOD)
        px(im, x + 2, y, WOOD_L)
    # head
    rect(im, 22, 6, 14, 8, IRON)
    hline(im, 22, 6, 14, IRON_L)
    vline(im, 35, 6, 8, IRON_D)
    rect(im, 20, 8, 3, 4, IRON_D)  # peen
    return im


# ----- forge close-up background 320x180 -----
def forge_bg():
    im = new(320, 180, (10, 7, 6, 255))
    # brick wall
    brick = (42, 28, 20, 255)
    mortar = (22, 14, 10, 255)
    rect(im, 0, 0, 320, 100, mortar)
    for row in range(0, 8):
        oy = 4 + row * 12
        shift = 8 if row % 2 else 0
        for col in range(-1, 22):
            x = shift + col * 16
            rect(im, x, oy, 15, 11, brick)
            # slight variation
            if (row + col) % 3 == 0:
                rect(im, x, oy, 15, 11, (50, 32, 22, 255))
    # soot
    for y in range(40, 100):
        for x in range(100, 220):
            p = im.getpixel((x, y))
            k = max(0, 18 - abs(x - 160) // 8 - abs(y - 70) // 10)
            im.putpixel((x, y), (max(0, p[0] - k), max(0, p[1] - k), max(0, p[2] - k), 255))
    # floor
    plank = (58, 36, 22, 255)
    plank_d = (40, 24, 14, 255)
    for y in range(100, 180):
        hline(im, 0, y, 320, plank if (y // 5) % 2 == 0 else (64, 40, 24, 255))
        if y % 5 == 0:
            hline(im, 0, y, 320, plank_d)
    # ember glow pool under anvil
    for y in range(90, 160):
        for x in range(80, 240):
            dx, dy = (x - 160) / 70, (y - 128) / 28
            d = dx * dx + dy * dy
            if d < 1:
                a = int((1 - d) * 70)
                p = im.getpixel((x, y))
                im.putpixel((x, y), (
                    min(255, p[0] + a + 20),
                    min(255, p[1] + a // 2),
                    min(255, p[2]),
                    255,
                ))
    # anvil pedestal stone
    rect(im, 118, 118, 84, 22, (48, 42, 38, 255))
    hline(im, 118, 118, 84, (80, 70, 60, 255))
    # hanging tools silhouette on wall
    rect(im, 28, 24, 3, 28, (16, 12, 10, 255))
    rect(im, 24, 22, 12, 5, (16, 12, 10, 255))
    rect(im, 280, 20, 3, 32, (16, 12, 10, 255))
    rect(im, 274, 18, 14, 6, (16, 12, 10, 255))
    # dark vignette corners
    return im


# ----- recipe icons 14x14 -----
def recipe_icon(kind):
    im = new(14, 14)
    mid = (180, 180, 190, 255)
    if kind in ("short", "pala", "yatagan"):
        rect(im, 1, 6, 3, 3, BROWN)
        rect(im, 4, 5, 2, 5, IRON)
        for x in range(6, 13):
            px(im, x, 7, mid)
            px(im, x, 6, CREAM)
            px(im, x, 8, IRON_D)
    elif kind in ("knife", "dagger"):
        rect(im, 2, 6, 3, 3, BROWN)
        for x in range(5, 12):
            px(im, x, 7, mid)
        px(im, 12, 7, CREAM)
    elif kind == "spear":
        vline(im, 6, 2, 10, WOOD)
        rect(im, 5, 1, 3, 4, mid)
    elif kind == "horseshoe":
        hline(im, 4, 10, 6, mid)
        vline(im, 4, 4, 7, mid)
        vline(im, 9, 4, 7, mid)
    elif kind == "shield":
        rect(im, 3, 3, 8, 8, mid)
        rect(im, 5, 5, 4, 4, GOLD)
    else:
        rect(im, 3, 5, 8, 6, mid)
        hline(im, 2, 5, 10, IRON)
    return im


def save(im, path):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path)
    print("wrote", path, im.size)


def main():
    save(icon_stock(), UI / "icon_stock.png")
    save(icon_anvil(), UI / "icon_anvil.png")
    save(icon_day(), UI / "icon_day.png")
    save(icon_flame(), UI / "icon_flame.png")
    save(icon_hammer(), UI / "icon_hammer.png")
    save(icon_sep(), UI / "icon_sep.png")
    save(bubble_slice(), UI / "bubble.png")
    save(bubble_tail(), UI / "bubble_tail.png")
    save(ore_stall(), GAME / "ore_stall.png")
    # overwrite lv2/lv3 to be obviously different; leave lv1 (source) as-is
    save(anvil_lv2(), GAME / "anvil_lv2.png")
    save(anvil_lv3(), GAME / "anvil_lv3.png")
    save(hammer_sprite(), GAME / "hammer.png")
    save(forge_bg(), GAME / "forge_bg.png")

    kinds = {
        "short_sword": "short",
        "iron_knife": "knife",
        "copper_dagger": "dagger",
        "horseshoe": "horseshoe",
        "spear": "spear",
        "expedition_spear": "spear",
        "shield": "shield",
        "pala": "pala",
        "yatagan": "yatagan",
        "cauldron": "cauldron",
    }
    for rec, kind in kinds.items():
        full, hilt, blade = compose_sword(kind)
        save(full, GAME / f"work_{rec}.png")
        save(hilt, GAME / f"work_{rec}_hilt.png")
        save(blade, GAME / f"work_{rec}_blade.png")
        save(recipe_icon(kind), UI / f"recipe_{rec}.png")

    print("done")


if __name__ == "__main__":
    main()
