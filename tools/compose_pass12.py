"""Pass 12: hand-built forge art on a 2x2-pixel unit grid (same density as the
forge anvil): heat-ramped work-piece sheets (4 shape stages x 6 heat levels),
a 4-frame pixel hammer strike, and stump-mounted shop anvils.
Run from the repo root: python3 tools/compose_pass12.py [work|hammer|anvils|all]"""
from pathlib import Path
from PIL import Image
import sys
sys.path.insert(0, str(Path(__file__).parent))
from e32 import c

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "assets/game"
UI = ROOT / "assets/ui"
U = 2  # one art unit = 2x2 screen pixels (matches the 2x forge anvil)
DARK = c("181425")

# heat ramps: (outline, shadow, mid, highlight) - all Endesga 32
HEAT = [
    ("181425", "5a6988", "8b9bb4", "c0cbdc"),  # 0 cold steel
    ("3e2731", "733e39", "a22633", "be4a2f"),  # 1 dark red
    ("3e2731", "a22633", "e43b44", "f77622"),  # 2 red
    ("733e39", "be4a2f", "f77622", "feae34"),  # 3 orange
    ("be4a2f", "f77622", "feae34", "fee761"),  # 4 amber
    ("d77643", "feae34", "fee761", "ffffff"),  # 5 yellow-hot
]
FIXED = {
    "G": c("8b9bb4"), "g": c("5a6988"), "L": c("c0cbdc"),      # steel fittings
    "W": c("b86f50"), "w": c("733e39"), "V": c("c28569"),      # wood / leather
    "Y": c("feae34"), "y": c("be4a2f"),                          # gold
    "d": c("3e2731"),                                            # dark interior
}


class Grid:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.cells = {}

    def put(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.cells[(x, y)] = col

    def ring(self, part, col, overwrite):
        for (x, y) in part:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (x + dx, y + dy)
                if n not in part and (overwrite or n not in self.cells):
                    self.put(n[0], n[1], col)

    def body(self, part, ramp, ridge=True):
        """Heated metal: bevel by column (highlight top, shadow bottom)."""
        o, s, m, h = [c(k) for k in ramp]
        cols = {}
        for (x, y) in part:
            cols.setdefault(x, []).append(y)
        for x, ys in cols.items():
            ys.sort()
            for i, y in enumerate(ys):
                if len(ys) == 1:
                    col = m
                elif i == 0:
                    col = h
                elif i == len(ys) - 1:
                    col = s
                else:
                    col = m
                self.put(x, y, col)
        self.ring(part, o, overwrite=False)

    def fixed(self, part, colour_of):
        for (x, y) in part:
            self.put(x, y, colour_of(x, y))
        self.ring(part, DARK, overwrite=True)

    def image(self):
        im = Image.new("RGBA", (self.w * U, self.h * U), (0, 0, 0, 0))
        px = im.load()
        for (x, y), col in self.cells.items():
            for dx in range(U):
                for dy in range(U):
                    px[x * U + dx, y * U + dy] = col
        return im


def rect(x0, y0, x1, y1):
    return {(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)}


def ascii_cells(rows, ox, oy, ch="b"):
    return {(ox + x, oy + y) for y, r in enumerate(rows) for x, k in enumerate(r) if k == ch}


# ---------------------------------------------------------------- shapes ---
# Each builder returns a list of 4 stages; a stage is a list of
# ("body", cells) / ("fix", cells, colour_fn) in paint order.
def blade_cells(x0, x1, top, bot, tip=4, drop=0):
    """Straight spine on `top`, edge rising into the point over the last `tip` columns."""
    cells = set()
    for x in range(x0, x1 + 1):
        k = x - (x1 - tip)
        b = bot - max(0, k) if k > 0 else bot
        if k > tip - 1:
            b = top
        off = (x - x0) // drop if drop else 0
        for y in range(top, b + 1):
            cells.add((x, y + off))
    return cells


def bar_cells(x0, x1, y0, y1, nicks=()):
    cells = rect(x0, y0, x1, y1)
    for n in nicks:
        cells.discard(n)
    return cells


def sword_stages(L=20, top=5, bot=8, guard_h=3, tang=True, drop=0, grip=6):
    mid = (top + bot) // 2
    pom_x = 4
    grip_x0 = pom_x + 2
    guard_x = grip_x0 + grip
    blade_x0 = guard_x + 2
    blade_x1 = blade_x0 + L - 1
    g_top, g_bot = top - guard_h + 1, bot + guard_h - 1
    thick = bot - top + 1

    def wood(x, y):
        return FIXED["W"] if ((x - grip_x0) // 2) % 2 == 0 else FIXED["w"]

    def guard_c(x, y):
        return FIXED["L"] if y == g_top else FIXED["g"] if y == g_bot else FIXED["G"]

    pommel = rect(pom_x, mid - 1, pom_x + 1, mid + 1 + (1 if thick > 3 else 0))
    gripc = rect(grip_x0, mid, guard_x - 1, mid + 1)
    guardc = rect(guard_x, g_top, guard_x + 1, g_bot)
    tangc = rect(grip_x0, mid, guard_x - 1, mid)
    blade = blade_cells(blade_x0, blade_x1, top, bot, tip=4, drop=drop)
    # stage 0: raw bar with chipped edges
    s0 = bar_cells(blade_x0 - 3, blade_x1 - 2, top, bot - 1,
                   nicks=[(blade_x0 + 1, top), (blade_x1 - 6, bot - 1), (blade_x0 - 3, bot - 1)])
    s0 |= {(blade_x0 + 6, top - 1), (blade_x0 + 7, top - 1)}
    # stage 1: flattened, blunt tip, tang stub
    s1 = blade_cells(blade_x0 - 1, blade_x1 - 1, top, bot, tip=2, drop=drop) - {(blade_x1 - 1, top)}
    s1 |= tangc
    # stage 2: pointed blade, guard, bare tang
    s2 = blade | tangc
    return [
        [("body", s0)],
        [("body", s1)],
        [("body", s2), ("fix", guardc, guard_c)],
        [("body", blade), ("fix", gripc, wood), ("fix", pommel, lambda x, y: FIXED["Y"] if y != mid + 1 else FIXED["y"]),
         ("fix", guardc, guard_c)],
    ]


def spear_stages():
    shaft = rect(4, 6, 29, 7)
    head = ascii_cells([
        "..bb....",
        ".bbbbb..",
        "bbbbbbbb",
        "bbbbbbbb",
        ".bbbbb..",
        "..bb....",
    ], 30, 4)
    head = {(x, y) for (x, y) in head}
    socket = rect(29, 5, 30, 8)
    bar = rect(12, 6, 29, 8) - {(15, 6), (24, 8)}
    rough = ascii_cells([
        ".bbbbbbb",
        "bbbbbbbb",
        "bbbbbbbb",
        ".bbbbbb.",
    ], 28, 4)

    def wood(x, y):
        return FIXED["W"] if y == 6 else FIXED["w"]
    return [
        [("body", bar)],
        [("body", rough | rect(18, 6, 27, 7))],
        [("body", head), ("fix", socket, lambda x, y: FIXED["Y"] if y < 7 else FIXED["y"])],
        [("fix", shaft, wood), ("body", head), ("fix", socket, lambda x, y: FIXED["Y"] if y < 7 else FIXED["y"])],
    ]


def horseshoe_stages():
    ox, oy = 13, 3
    final = ascii_cells([
        "...bbbbbbbb...",
        ".bbbbbbbbbbbb.",
        ".bbbb....bbbb.",
        "bbbb......bbbb",
        "bbb........bbb",
        "bbb........bbb",
        "bbbb......bbbb",
        "bbbb......bbbb",
    ], ox, oy)
    holes = {(ox + 1, oy + 3), (ox + 12, oy + 3), (ox + 1, oy + 5), (ox + 12, oy + 5)}
    mid = ascii_cells([
        "...bbbbbbbb...",
        ".bbbbbbbbbbbb.",
        "bbbbb....bbbbb",
        "bbbb......bbbb",
        "bbb........bbb",
        "bbb........bbb",
    ], ox, oy + 1)
    bent = ascii_cells([
        "....bbbbbb....",
        "..bbbbbbbbbb..",
        "bbbbbbbbbbbbbb",
        "bbb........bbb",
    ], ox, oy + 3)
    bar = rect(ox, oy + 5, ox + 13, oy + 7) - {(ox + 4, oy + 5)}
    return [[("body", bar)], [("body", bent)], [("body", mid)], [("body", final), ("hole", holes)]]


def ellipse(cx, cy, rx, ry):
    return {(x, y) for x in range(cx - rx - 1, cx + rx + 2) for y in range(cy - ry - 1, cy + ry + 2)
            if ((x + 0.5 - cx) / (rx + 0.5)) ** 2 + ((y + 0.5 - cy) / (ry + 0.5)) ** 2 <= 1.0}


def shield_stages():
    cx, cy = 20, 8
    plate = rect(12, 5, 27, 11) - {(12, 5), (27, 11), (20, 11)}
    rough = ellipse(cx, cy, 9, 4) | {(cx + 10, cy)}
    oval = ellipse(cx, cy, 10, 4)
    rim = oval - ellipse(cx, cy, 8, 3)
    boss = ellipse(cx, cy, 2, 1)
    return [
        [("body", plate)],
        [("body", rough)],
        [("body", oval), ("fix", rim, lambda x, y: FIXED["L"] if y < cy else FIXED["g"])],
        [("body", oval), ("fix", rim, lambda x, y: FIXED["L"] if y < cy else FIXED["g"]),
         ("fix", boss, lambda x, y: FIXED["Y"] if y <= cy else FIXED["y"])],
    ]


def cauldron_stages():
    ox, oy = 12, 3
    disc = rect(ox + 1, oy + 5, ox + 14, oy + 7) - {(ox + 1, oy + 5), (ox + 14, oy + 7)}
    dish = ascii_cells([
        "bbbbbbbbbbbbbbbb",
        ".bbbbbbbbbbbbbb.",
        "..bbbbbbbbbbbb..",
    ], ox, oy + 4)
    pot = ascii_cells([
        "..bbbbbbbbbbbb..",
        ".bbbbbbbbbbbbbb.",
        "bbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbb",
        "bbbbbbbbbbbbbbbb",
        ".bbbbbbbbbbbbbb.",
        "..bbbbbbbbbbbb..",
    ], ox, oy + 2)
    rim_in = rect(ox + 3, oy + 3, ox + 12, oy + 3)
    feet = {(ox + 3, oy + 9), (ox + 4, oy + 9), (ox + 11, oy + 9), (ox + 12, oy + 9)}
    handle = {(ox - 1, oy + 4), (ox - 1, oy + 5), (ox, oy + 3), (ox + 16, oy + 3), (ox + 16, oy + 4), (ox + 17, oy + 4), (ox + 17, oy + 5)}
    dark = lambda x, y: FIXED["d"]
    return [
        [("body", disc)],
        [("body", dish)],
        [("body", pot), ("fix", rim_in, dark)],
        [("body", pot), ("fix", rim_in, dark), ("fix", feet, lambda x, y: FIXED["g"]),
         ("fix", handle, lambda x, y: FIXED["G"])],
    ]


RECIPE_SHAPES = {
    "short_sword": lambda: sword_stages(L=20),
    "pala": lambda: sword_stages(L=22, top=5, bot=9, guard_h=3),
    "yatagan": lambda: sword_stages(L=22, top=4, bot=7, drop=8),
    "iron_knife": lambda: sword_stages(L=12, top=6, bot=8, guard_h=2, grip=4),
    "copper_dagger": lambda: sword_stages(L=15, top=5, bot=8, guard_h=3, grip=4),
    "spear": spear_stages,
    "expedition_spear": spear_stages,
    "horseshoe": horseshoe_stages,
    "shield": shield_stages,
    "cauldron": cauldron_stages,
}

FW, FH = 40, 16  # unit frame -> 80x32 px


def render_stage(stage, level):
    g = Grid(FW, FH)
    drawn = set()
    for item in stage:
        if item[0] == "body":
            g.body(item[1], HEAT[level])
            drawn |= item[1]
        elif item[0] == "fix":
            g.fixed(item[1], item[2])
            drawn |= item[1]
        elif item[0] == "hole":
            for p in item[1]:
                g.put(p[0], p[1], c(HEAT[level][0]))
    # contact shadow on the anvil face, one unit below the lowest cells
    low = {}
    for (x, y) in drawn:
        low[x] = max(low.get(x, -1), y)
    for x, y in low.items():
        if (x, y + 2) not in g.cells:
            g.put(x, y + 2, c("3a4466"))
    return g.image()


def build_work():
    for rid, fn in RECIPE_SHAPES.items():
        stages = fn()
        sheet = Image.new("RGBA", (FW * U * len(HEAT), FH * U * 4), (0, 0, 0, 0))
        for si, st in enumerate(stages):
            for lv in range(len(HEAT)):
                sheet.alpha_composite(render_stage(st, lv), (lv * FW * U, si * FH * U))
        sheet.save(GAME / f"work_sheet_{rid}.png")
    print("work sheets", len(RECIPE_SHAPES))


# ---------------------------------------------------------------- hammer ---
import math

HW, HH = 90, 26  # units -> 180x52 px; handle runs off the right of the 320 view
HG = (28, 13)    # grip point (unchanged so the head still lands on the blade)
HL = 18
ANGLES = [196, 179, 162, 172]  # rest, mid-swing, impact, rebound (degrees)


def line_cells(p0, p1, thick=2):
    (x0, y0), (x1, y1) = p0, p1
    cells = set()
    n = int(max(abs(x1 - x0), abs(y1 - y0)))
    for i in range(n + 1):
        t = i / max(n, 1)
        x = round(x0 + (x1 - x0) * t)
        y = round(y0 + (y1 - y0) * t)
        cells.add((x, y))
        if abs(x1 - x0) >= abs(y1 - y0):
            cells.add((x, y + 1))
            cells.add((x, y - 1))
        else:
            cells.add((x + 1, y))
            cells.add((x - 1, y))
    return cells


def hammer_frame(deg):
    a = math.radians(deg)
    hx, hy = HG[0] + HL * math.cos(a), HG[1] + HL * math.sin(a)
    head_c = (round(hx), round(hy))
    handle = line_cells(HG, head_c)
    # Continue the handle through the grip and off the right of the frame,
    # so it reads as coming from off-screen rather than floating in mid-air.
    dx, dy = HG[0] - head_c[0], HG[1] - head_c[1]
    if dx == 0:
        end = (HW - 1, HG[1])
    else:
        t = (HW - 1 - HG[0]) / dx
        end = (HW - 1, max(1, min(HH - 2, round(HG[1] + t * dy))))
    handle |= line_cells(HG, end)
    handle |= {(HG[0] + 1, HG[1]), (HG[0] + 1, HG[1] + 1)}
    x0, y0 = head_c[0] - 2, head_c[1] - 4
    head = rect(x0, y0, x0 + 4, y0 + 7) - {(x0, y0), (x0 + 4, y0), (x0, y0 + 7), (x0 + 4, y0 + 7)}
    g = Grid(HW, HH)

    def wood(x, y):
        if abs(x - HG[0]) + abs(y - HG[1]) < 5:
            return FIXED["w"] if (x + y) % 2 else c("3e2731")
        return FIXED["W"] if (y + (x // 3)) % 2 == 0 else FIXED["w"]
    g.fixed(handle, wood)
    # Leather glove at the grip, slightly thicker than the haft.
    glove = rect(HG[0] - 1, HG[1] - 2, HG[0] + 3, HG[1] + 3)
    glove |= {(HG[0] + 4, HG[1] - 1), (HG[0] + 4, HG[1]), (HG[0] + 4, HG[1] + 1),
              (HG[0] + 5, HG[1]), (HG[0] - 2, HG[1] - 1), (HG[0] - 2, HG[1]),
              (HG[0] - 2, HG[1] + 1)}
    def leather(x, y):
        # cuff (darker band) at the wrist, facing the off-screen arm
        if x >= HG[0] + 3:
            return c("3e2731") if y == HG[1] else c("733e39")
        return FIXED["W"] if (x + y) % 2 == 0 else FIXED["w"]
    g.fixed(glove, leather)
    g.body(head, HEAT[0])
    # face band: dark line on the striking (lower) edge
    for x in range(x0 + 1, x0 + 4):
        g.put(x, y0 + 7, c("3a4466"))
        g.put(x, y0, c("5a6988"))
    for y in range(y0 + 1, y0 + 7):
        g.put(x0, y, c("c0cbdc"))
    # re-assert outline around the head over the handle
    g.ring(head, DARK, overwrite=False)
    return g.image(), head_c, (head_c[0], y0 + 8)


def build_hammer():
    sheet = Image.new("RGBA", (HW * U * len(ANGLES), HH * U), (0, 0, 0, 0))
    info = []
    for i, d in enumerate(ANGLES):
        im, hc, face = hammer_frame(d)
        sheet.alpha_composite(im, (i * HW * U, 0))
        info.append((hc, face))
    sheet.save(GAME / "hammer_sheet.png")
    print("hammer head centers", info, "frame px", HW * U, HH * U)


# --------------------------------------------------------- shop anvils ---
SHOP_W, SHOP_H = 48, 40


def stump():
    w, h = 26, 11
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    for y in range(h):
        for x in range(w):
            top_ring = ((x + 0.5 - w / 2) / (w / 2)) ** 2 + ((y + 0.5 - 2.5) / 3.0) ** 2 <= 1.0
            side = 3 <= y < h - 1 and 1 <= x < w - 1
            if top_ring and y <= 4:
                px[x, y] = c("c28569") if (y == 2 or abs(x - w // 2) < 3) else c("b86f50")
            elif side:
                px[x, y] = c("733e39") if (x + y // 2) % 5 else c("3e2731")
                if x < 4:
                    px[x, y] = c("b86f50") if (x + y) % 3 else c("733e39")
    # outline
    out = im.copy()
    op, ip = out.load(), im.load()
    for y in range(h):
        for x in range(w):
            if ip[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and ip[nx, ny][3]:
                        op[x, y] = c("181425")
                        break
    return out


def ground_shadow(w=40, h=5):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    for y in range(h):
        for x in range(w):
            if ((x + 0.5 - w / 2) / (w / 2)) ** 2 + ((y + 0.5 - h / 2) / (h / 2)) ** 2 <= 1.0:
                px[x, y] = c("3e2731")
    return im


def build_shop_anvils():
    from compose_pass11 import lpc_anvil, LPC_SMALL, TIERS
    names = {1: "anvil.png", 2: "anvil_lv2.png", 3: "anvil_lv3.png"}
    st, sh = stump(), ground_shadow()
    for lv, t in TIERS.items():
        a = lpc_anvil(LPC_SMALL, t["ramp"], t["top"], t["band"], shadow=None)
        f = Image.new("RGBA", (SHOP_W, SHOP_H), (0, 0, 0, 0))
        f.alpha_composite(sh, ((SHOP_W - sh.width) // 2, SHOP_H - sh.height))
        f.alpha_composite(st, ((SHOP_W - st.width) // 2, SHOP_H - st.height - 2))
        f.alpha_composite(a, ((SHOP_W - a.width) // 2, SHOP_H - st.height - 2 - a.height + 4))
        f.save(GAME / names[lv])
    print("shop anvils", SHOP_W, SHOP_H)



# ----------------------------------------------------------- recipe icons ---
ICON_W, ICON_H = 16, 12
# Spears are too long to shrink whole; keep the head and a short shaft.
SPEAR_HEAD = {"spear", "expedition_spear"}


def fit_nn(im, tw, th):
    """Integer-preferring nearest-neighbour fit into tw x th, centred."""
    w, h = im.size
    best = None
    for d in (1, 2, 3, 4, 5, 6, 7, 8):
        nw, nh = max(1, w // d), max(1, h // d)
        if nw <= tw and nh <= th:
            best = d
            break
    if best:
        nw, nh = max(1, w // best), max(1, h // best)
        scaled = im.resize((nw, nh), Image.NEAREST)
    else:
        s = min(tw / w, th / h)
        nw, nh = max(1, int(round(w * s))), max(1, int(round(h * s)))
        scaled = im.resize((nw, nh), Image.NEAREST)
    out = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    out.alpha_composite(scaled, ((tw - nw) // 2, (th - nh) // 2))
    return out


# 16x12 icon glyphs, squashed slightly so a sword still reads at HUD size.
# Palette keys match the work-piece ramps (cold steel + wood + gold).
ICON_CH = {
    "D": "181425",  # outline
    "s": "5a6988",  # steel shadow / edge
    "G": "8b9bb4",  # steel mid
    "L": "c0cbdc",  # steel light
    "w": "733e39",  # leather / wood dark
    "W": "b86f50",  # leather / wood mid
    "Y": "feae34",  # gold
    "y": "be4a2f",  # gold shadow
    "n": "3e2731",  # dark interior (cauldron)
}
ICON_GLYPHS = {
    "short_sword": [
        "................",
        "................",
        "....LL..........",
        "YyWWGGGGGGGGGGD.",
        "YyWWGLLLLLLLLLLD",
        "YyWWGGGGGGGGGGs.",
        "....ss..........",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    "pala": [
        "................",
        "....LL..........",
        "YyWWGGGGGGGGGD..",
        "YyWWGLLLLLLLLLD.",
        "YyWWGLLLLLLLLLLD",
        "YyWWGGGGGGGGGGs.",
        "....ss..........",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    "yatagan": [
        "................",
        "....LL..........",
        "YyWWGGGGGGD.....",
        "YyWWGLLLLLLLD...",
        "YyWWGLLLLLLLLLD.",
        "YyWWGGGGGGGGGGGD",
        "....ss...ssssss.",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    "iron_knife": [
        "................",
        "................",
        "...LL...........",
        "YyWWGGGGGGGD....",
        "YyWWGLLLLLLLD...",
        "YyWWGGGGGGGs....",
        "...ss...........",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    "copper_dagger": [
        "................",
        "....LL..........",
        "YyWWGGGGGGGD....",
        "YyWWGLLLLLLLLD..",
        "YyWWGGGGGGGGs...",
        "....ss..........",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    "spear": [
        "................",
        "..........LD....",
        "WWWWWWyGGGGGLD..",
        "WWWWWWyGGGGGGGLD",
        "WWWWWWyGGGGGLD..",
        "..........sD....",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    "expedition_spear": [
        "................",
        ".........Y.LD...",
        "WWWWWWyGGGGGGLD.",
        "WWWWWWyGGGGGGGLD",
        "WWWWWWyGGGGGGLD.",
        ".........y.sD...",
        "................",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    "horseshoe": [
        "................",
        "...sGGGGGGs.....",
        "..GLLLLLLLLG....",
        ".sLL......LLs...",
        ".GL........LG...",
        ".GL........LG...",
        ".sLL......LLs...",
        "..GLs....sLG....",
        "................",
        "................",
        "................",
        "................",
    ],
    "shield": [
        "................",
        "..sGGGGGGGGGs...",
        ".GLLLLLLLLLLLG..",
        ".GLLssYYssLLLG..",
        ".GLLLsYYsLLLLG..",
        ".GLLLLLLLLLLLG..",
        "..sGGGGGGGGGs...",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
    "cauldron": [
        "................",
        "sG..........Gs..",
        "sGGGGGGGGGGGGGs.",
        ".GLnnnnnnnnnLG..",
        ".GLLLLLLLLLLLG..",
        ".sGGGGGGGGGGGs..",
        "..sG......Gs....",
        "................",
        "................",
        "................",
        "................",
        "................",
    ],
}


def paint_icon(rows):
    im = Image.new("RGBA", (ICON_W, ICON_H), (0, 0, 0, 0))
    px = im.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in ICON_CH:
                px[x, y] = c(ICON_CH[ch])
    return im


def build_icons():
    """16x12 HUD / rack / bubble icons, hand-drawn from the work-piece silhouettes."""
    for rid in RECIPE_SHAPES:
        if rid in ICON_GLYPHS:
            icon = paint_icon(ICON_GLYPHS[rid])
        else:
            sh = Image.open(GAME / f"work_sheet_{rid}.png").convert("RGBA")
            part = sh.crop((0, 32 * 3, 80, 32 * 4))
            bb = part.getbbox()
            icon = fit_nn(part.crop(bb) if bb else part, ICON_W, ICON_H)
        icon.save(UI / f"recipe_{rid}.png")
    print("recipe icons", ICON_W, ICON_H, len(RECIPE_SHAPES))


if __name__ == "__main__":
    what = sys.argv[1:] or ["all"]
    if "work" in what or "all" in what:
        build_work()
    if "hammer" in what or "all" in what:
        build_hammer()
    if "anvils" in what or "all" in what:
        build_shop_anvils()
    if "icons" in what or "all" in what:
        build_icons()
