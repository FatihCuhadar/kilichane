"""Pass 11: 16x32 characters (CC0 base by zaphgames), LPC anvils (CC-BY 3.0,
bluecarrot16), a crisp tile-built shop background and an Endesga 32 lock on
all game art. Run from the repo root: python3 tools/compose_pass11.py"""
from pathlib import Path
from PIL import Image
import sys
sys.path.insert(0, str(Path(__file__).parent))
from e32 import c, quantize, ramp_map, off_palette

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "assets/game"
ANIM = GAME / "anim"
UI = ROOT / "assets/ui"
TP = ROOT / "assets/third_party"

CODE = {(62, 39, 49): "#", (109, 93, 91): "g", (177, 162, 141): "t",
        (194, 133, 105): "s", (232, 183, 150): "S", (255, 255, 255): "W"}


def frame(sheet, row, col):
    im = sheet.crop((col * 16, row * 32, col * 16 + 16, row * 32 + 32))
    px = im.load()
    g = [[None] * 16 for _ in range(32)]
    for y in range(32):
        for x in range(16):
            p = px[x, y]
            if p[3]:
                g[y][x] = CODE.get(p[:3], "?")
    return g


OUT = c("3e2731")


class Painter:
    def __init__(self, g, side, female):
        self.g, self.side, self.female = g, side, female
        self.im = Image.new("RGBA", (16, 32), (0, 0, 0, 0))
        self.px = self.im.load()

    def code(self, x, y):
        if 0 <= x < 16 and 0 <= y < 32:
            return self.g[y][x]
        return None

    def put(self, x, y, col):
        if 0 <= x < 16 and 0 <= y < 32:
            self.px[x, y] = col

    def get(self, x, y):
        return self.px[x, y] if 0 <= x < 16 and 0 <= y < 32 else (0, 0, 0, 0)

    def span(self, y):
        xs = [x for x in range(16) if self.g[y][x]]
        return (min(xs), max(xs)) if xs else (None, None)


def outline_pass(img):
    """Give any colour pixel that touches transparency on top an outline above it."""
    return img


def paint(g, o, side=False, female=False):
    p = Painter(g, side, female)
    skin_l, skin_s = c(o.get("skin", "e8b796")), c(o.get("skin_s", "c28569"))
    sh_l, sh_s = c(o["shirt"][0]), c(o["shirt"][1])
    pants_l, pants_s = c(o["pants"][0]), c(o["pants"][1])
    boots = c(o.get("boots", "3e2731"))
    belt = c(o.get("belt", "733e39"))
    sleeves = o.get("sleeves", "long")
    for y in range(32):
        for x in range(16):
            k = g[y][x]
            if not k:
                continue
            col = None
            light = k in ("S", "W")
            if k == "#":
                col = OUT
            elif k == "W":
                col = c("ffffff")
            elif k == "?":
                col = c("f6757a")
            elif y <= 15:
                col = skin_l if k == "S" else skin_s
            elif y <= 21:
                arm = (not side) and (x <= 4 or x >= 11)
                if arm and (sleeves == "none" or (sleeves == "short" and y >= 19)):
                    col = skin_l if k == "S" else skin_s
                else:
                    col = sh_l if k == "S" else sh_s
            elif y == 22:
                col = belt
                if not side and (x <= 4 or x >= 11):
                    col = skin_s
            elif y >= 28 or (o.get("tall_boots") and y >= 26):
                col = boots
            else:
                col = pants_l if k == "S" else pants_s
            p.put(x, y, col)
    # female torso: soften interior outline strokes into fabric shade
    if female:
        for y in range(16, 22):
            for x in range(6, 10):
                if g[y][x] == "#":
                    p.put(x, y, sh_s)
    l9, r9 = p.span(9)
    l12, r12 = p.span(12)
    # robe / dress: fill the leg gap and widen to a skirt
    if o.get("robe"):
        rl, rs = c(o["robe"][0]), c(o["robe"][1])
        for y in range(16, 28):
            l, r = p.span(y)
            if l is None:
                continue
            for x in range(l + 1, r):
                if side or not (y <= 21 and (x <= 4 or x >= 11)):
                    if g[y][x] != "W":
                        p.put(x, y, rs if (x == l + 1 or x == r - 1 or y == 27) else rl)
            p.put(l, y, OUT)
            p.put(r, y, OUT)
        if o.get("robe_belt"):
            l, r = p.span(22)
            for x in range(l + 1, r):
                p.put(x, 22, c(o["robe_belt"]))
    # apron (front strip)
    if o.get("apron"):
        al, as_ = c(o["apron"][0]), c(o["apron"][1])
        if side:
            for y in range(17, 27):
                l, r = p.span(y)
                if l is None:
                    continue
                for x in (r - 2, r - 1):
                    p.put(x, y, al if x == r - 2 else as_)
        else:
            for y in range(17, 27):
                for x in range(5, 11):
                    edge = x in (5, 10) or y == 26
                    p.put(x, y, as_ if edge else al)
            p.put(6, 16, as_)
            p.put(9, 16, as_)
    if o.get("tabard"):
        tl, ts = c(o["tabard"][0]), c(o["tabard"][1])
        if side:
            for y in range(16, 25):
                l, r = p.span(y)
                if l is None:
                    continue
                p.put(r - 1, y, tl)
                p.put(r - 2, y, ts)
        else:
            for y in range(16, 26):
                for x in range(6, 10):
                    p.put(x, y, ts if x in (6, 9) else tl)
            if o.get("emblem"):
                p.put(7, 18, c(o["emblem"]))
                p.put(8, 18, c(o["emblem"]))
                p.put(7, 19, c(o["emblem"]))
                p.put(8, 19, c(o["emblem"]))
    # pauldrons
    if o.get("pauldron"):
        pl, ps = c(o["pauldron"][0]), c(o["pauldron"][1])
        if side:
            l, r = p.span(17)
            for x in range(l + 1, l + 4):
                p.put(x, 16, pl)
                p.put(x, 17, ps)
        else:
            for x in (3, 4, 11, 12):
                p.put(x, 16, OUT)
                p.put(x, 17, pl)
                p.put(x, 18, ps)
            p.put(2, 17, OUT)
            p.put(13, 17, OUT)
            p.put(2, 18, OUT)
            p.put(13, 18, OUT)
    head(p, o)
    return p.im


def head(p, o):
    side = p.side
    hl = c(o.get("hair", "3e2731"))
    hs = c(o.get("hair_s", o.get("hair", "3e2731")))
    hat = o.get("hat")
    l, r = p.span(10)  # head outline columns
    # Base hair cap: outline row 8, hair rows 9-10 (+ back of head on side frames)
    style = o.get("hair_style", "short")
    if style != "bald" and hat not in ("helmet", "bork", "hood"):
        for x in range(l + 1, r):
            p.put(x, 8, OUT)
        p.put(l, 9, OUT)
        p.put(r, 9, OUT)
        for x in range(l + 1, r):
            p.put(x, 9, hl)
            p.put(x, 10, hs if x in (l + 1, r - 1) else hl)
        if side:
            for y in (11, 12):
                p.put(l + 1, y, hs)
                p.put(l + 2, y, hl if y == 11 else hs)
        else:
            p.put(l + 1, 11, hs)
            p.put(r - 1, 11, hs)
        if style == "long":
            ys = range(11, 19)
            cols = [l - 1, l] if side else [l - 1, l, r, r + 1]
            for y in ys:
                for x in ([l, l + 1] if side else [l, r]):
                    p.put(x, y, hl)
                if side:
                    p.put(l - 1, y, OUT)
                else:
                    p.put(l - 1, y, OUT)
                    p.put(r + 1, y, OUT)
            for x in ([l - 1, l, l + 1] if side else [l - 1, l, r, r + 1]):
                p.put(x, 19, OUT)
        if style == "braid" and side:
            for y in range(11, 21):
                p.put(l, y, hl if y % 2 else hs)
                p.put(l - 1, y, OUT)
            p.put(l, 21, OUT)
        elif style == "braid":
            for y in range(12, 21):
                p.put(r, y, hl if y % 2 else hs)
                p.put(r + 1, y, OUT)
            p.put(r, 21, OUT)
    if hat == "scarf":
        sl, ss = c(o["scarf"][0]), c(o["scarf"][1])
        for x in range(l + 1, r):
            p.put(x, 7, OUT)
            p.put(x, 8, sl)
            p.put(x, 9, sl if (x % 3) else c("ead4aa"))
        p.put(l, 8, OUT)
        p.put(r, 8, OUT)
        p.put(l, 9, ss)
        p.put(r, 9, ss)
        if side:
            p.put(l - 1, 9, ss)
            p.put(l - 2, 10, ss)
            p.put(l - 1, 10, sl)
            p.put(l - 2, 11, OUT)
            p.put(l - 3, 10, OUT)
            p.put(l - 2, 9, OUT)
    if hat in ("helmet", "helmet_spike", "helmet_plume"):
        hi, mid, lo = c("c0cbdc"), c("8b9bb4"), c("5a6988")
        for x in range(l + 1, r):
            p.put(x, 6, OUT)
        p.put(l, 7, OUT)
        p.put(r, 7, OUT)
        for y in (7, 8, 9, 10):
            p.put(l - (1 if y >= 8 else 0), y, OUT)
            p.put(r + (0 if side or y < 8 else 1), y, OUT)
            for x in range(l + (0 if y >= 8 else 1), r + (0 if (side or y < 8) else 1)):
                if x == l - 1 or x == r + 1:
                    continue
                col = hi if y == 7 else (mid if y < 10 else lo)
                if x in (l, r) and y >= 8:
                    col = lo
                p.put(x, y, col)
        for x in range(l - 1, r + (1 if side else 2)):
            p.put(x, 11, c("3a4466"))
        if not side:
            p.put(7, 12, lo)
            p.put(8, 12, lo)
        else:
            p.put(r - 1, 12, lo)
        cx = (l + r) // 2
        if o.get("hat") == "helmet_spike":
            p.put(cx, 5, mid)
            p.put(cx + (0 if side else 1), 5, mid)
            p.put(cx, 4, OUT)
            p.put(cx + (0 if side else 1), 4, OUT)
            p.put(cx - 1, 5, OUT)
            p.put(cx + (1 if side else 2), 5, OUT)
        if o.get("hat") == "helmet_plume":
            pc, pcs = c(o.get("plume", "e43b44")), c("a22633")
            xs = [cx] if side else [cx, cx + 1]
            for x in xs:
                for y in (3, 4, 5):
                    p.put(x, y, pc if y < 5 else pcs)
                p.put(x, 2, OUT)
            p.put(xs[0] - 1, 3, OUT)
            p.put(xs[0] - 1, 4, OUT)
            p.put(xs[0] - 1, 5, OUT)
            p.put(xs[-1] + 1, 3, OUT)
            p.put(xs[-1] + 1, 4, OUT)
            p.put(xs[-1] + 1, 5, OUT)
            if side:
                p.put(cx - 1, 4, pcs)
                p.put(cx - 2, 4, OUT)
                p.put(cx - 1, 3, OUT)
    if hat == "bork":
        fl, fs = c("b86f50"), c("733e39")
        for y in range(4, 11):
            ll = l + (1 if y == 4 else 0)
            rr = r - (1 if y == 4 else 0)
            for x in range(ll, rr + 1):
                edge = x in (ll, rr) or y == 4
                p.put(x, y, OUT if edge and y < 10 else (fs if y >= 9 or x in (ll + 1, rr - 1) else fl))
        for x in range(l, r + 1):
            p.put(x, 10, c("e4a672"))
            p.put(x, 11, c("e4a672") if x % 2 else fs)
    if hat == "hood":
        hl2, hs2 = c(o["hood"][0]), c(o["hood"][1])
        for x in range(l, r + 1):
            p.put(x, 6, OUT)
        for y in range(7, 17):
            p.put(l - 1, y, OUT)
            p.put(l, y, hs2)
            if not side:
                p.put(r + 1, y, OUT)
                p.put(r, y, hs2)
        for y in (7, 8, 9, 10):
            for x in range(l + 1, r if not side else r):
                p.put(x, y, hl2 if y < 10 else hs2)
            if side:
                p.put(r, y, OUT if y < 9 else hs2)
        if side:
            for y in range(11, 17):
                p.put(l + 1, y, hl2)
    return p


def hammer_overlay(im, up):
    px = im.load()
    hd, hm, hh = c("5a6988"), c("8b9bb4"), c("c0cbdc")
    wd, wl = c("733e39"), c("b86f50")
    if up:
        # hand near (12, 12): handle up, head across the top
        for y in range(5, 12):
            px[12, y] = wl if y % 2 else wd
        for x in range(9, 16):
            for y in (2, 3, 4, 5):
                edge = x in (9, 15) or y in (2, 5)
                px[x, y] = OUT if edge else (hh if y == 3 else hm)
    else:
        # swung down in front of the body: handle out, head pointing down
        for x in range(11, 15):
            px[x, 20] = wl if x % 2 else wd
        for y in range(17, 24):
            for x in (13, 14, 15):
                edge = x == 15 or y in (17, 23) or x == 13
                px[x, y] = OUT if edge else hm
        px[14, 18] = hh
    return im


OUTFITS = {
    # Nesli — the hero smith: red yazma, linen shirt, leather apron
    "smith": dict(female=True, hat="scarf", scarf=("a22633", "733e39"), hair="3e2731",
                  hair_style="braid", shirt=("124e89", "193c3e"), sleeves="short",
                  pants=("5a6988", "3a4466"), apron=("b86f50", "733e39"), belt="733e39",
                  boots="3e2731"),
    "merchant": dict(female=False, hat="hood", hood=("3e8948", "265c42"), shirt=("3e8948", "265c42"),
                     robe=("63c74d", "3e8948"), robe_belt="feae34", pants=("265c42", "193c3e"),
                     hair="733e39"),
    "cust_alparslan": dict(female=False, hat="helmet_spike", shirt=("8b9bb4", "5a6988"),
                           tabard=("e43b44", "a22633"), emblem="feae34", pants=("733e39", "3e2731"),
                           tall_boots=True, boots="3e2731", belt="feae34", hair="3e2731"),
    "cust_turgut": dict(female=False, hat="bork", shirt=("be4a2f", "733e39"), sleeves="long",
                        pants=("5a6988", "3a4466"), belt="3e2731", tall_boots=True,
                        boots="733e39", skin="c28569", skin_s="b86f50", hair="3e2731"),
    "cust_leyla": dict(female=True, hair="181425", hair_s="3e2731", hair_style="long",
                       shirt=("8b9bb4", "5a6988"), tabard=("0099db", "124e89"),
                       pants=("3a4466", "262b44"), belt="733e39", pauldron=("c0cbdc", "8b9bb4"),
                       boots="3e2731"),
    "cust_baybars": dict(female=False, hat="helmet_plume", plume="e43b44", shirt=("5a6988", "3a4466"),
                         pauldron=("8b9bb4", "5a6988"), tabard=("3a4466", "262b44"), emblem="c0cbdc",
                         pants=("3a4466", "262b44"), tall_boots=True, boots="262b44", belt="3e2731"),
    "cust_selcan": dict(female=True, hair="be4a2f", hair_s="733e39", hair_style="braid",
                        shirt=("3e8948", "265c42"), sleeves="short", pants=("733e39", "3e2731"),
                        belt="feae34", tall_boots=True, boots="3e2731"),
    "cust_gokhan": dict(female=False, hat="hood", hood=("68386c", "3e2731"), shirt=("68386c", "3e2731"),
                        robe=("b55088", "68386c"), robe_belt="733e39", pants=("3e2731", "181425"),
                        skin="c28569", skin_s="b86f50"),
}


def build_characters():
    male = Image.open(TP / "zaphgames_character_base/male_master_0.png").convert("RGBA")
    fem = Image.open(TP / "zaphgames_character_base/female_master_0.png").convert("RGBA")
    ANIM.mkdir(parents=True, exist_ok=True)
    made = []
    for key, o in OUTFITS.items():
        sheet = fem if o.get("female") else male
        idle = paint(frame(sheet, 1, 0), o, side=False, female=o.get("female", False))
        idle2 = paint(frame(sheet, 1, 2), o, side=False, female=o.get("female", False))
        walk = [paint(frame(sheet, 0, i), o, side=True, female=o.get("female", False)) for i in (2, 8, 14, 8)]
        idle.save(ANIM / f"{key}_idle.png")
        idle2.save(ANIM / f"{key}_idle2.png")
        for i, w in enumerate(walk[:3]):
            w.save(ANIM / f"{key}_walk{i}.png")
        if key == "smith":
            up = hammer_overlay(paint(frame(sheet, 0, 4), o, side=True, female=True), True)
            dn = hammer_overlay(paint(frame(sheet, 0, 0), o, side=True, female=True), False)
            up.save(ANIM / "smith_hammer0.png")
            dn.save(ANIM / "smith_hammer1.png")
        made.append(key)
    return made


def preview():
    keys = list(OUTFITS)
    sheet = Image.new("RGBA", (len(keys) * 6 * 18 * 4, 34 * 4), c("262b44"))
    x = 0
    for k in keys:
        names = [f"{k}_idle", f"{k}_idle2", f"{k}_walk0", f"{k}_walk1", f"{k}_walk2"]
        if k == "smith":
            names += ["smith_hammer0", "smith_hammer1"]
        for n in names:
            im = Image.open(ANIM / f"{n}.png").resize((64, 128), Image.NEAREST)
            sheet.paste(im, (x, 4), im)
            x += 18 * 4
        x += 12
    sheet.crop((0, 0, x, sheet.height)).save("/tmp/prev-chars.png")


# ---------------------------------------------------------------- anvils ---
LPC_SHEET = TP / "lpc_blacksmith/blacksmith-smelter.png"
LPC_SMALL = (288, 421, 32, 24)
LPC_BIG = (331, 419, 46, 27)
LPC_KEYS = {(46, 37, 51): 0, (61, 55, 72): 1, (70, 66, 93): 2, (114, 107, 126): 3}


def lpc_anvil(box, ramp, top=None, band=None, shadow="733e39"):
    """Recolour an LPC anvil: ramp = [outline, dark, mid, light]; top = highlight
    for the top-most light pixel of each column; band = waist trim colour."""
    sheet = Image.open(LPC_SHEET).convert("RGBA")
    src = sheet.crop((box[0], box[1], box[0] + box[2], box[1] + box[3]))
    sp = src.load()
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    op = out.load()
    for y in range(src.height):
        for x in range(src.width):
            p = sp[x, y]
            if p[3] == 0:
                continue
            if p[3] < 255:
                if shadow:
                    op[x, y] = c(shadow)
                continue
            op[x, y] = c(ramp[LPC_KEYS.get(p[:3], 2)])
    if top:
        for x in range(src.width):
            for y in range(src.height):
                if sp[x, y][3] == 255 and sp[x, y][:3] != (46, 37, 51):
                    if sp[x, y][:3] == (114, 107, 126):
                        op[x, y] = c(top)
                    break
    if band:
        # waist: the narrowest opaque row in the lower half
        best, by = 99, None
        for y in range(src.height // 2, src.height - 3):
            xs = [x for x in range(src.width) if sp[x, y][3] == 255]
            if xs and (max(xs) - min(xs)) < best:
                best, by = max(xs) - min(xs), y
        if by is not None:
            xs = [x for x in range(src.width) if sp[x, by][3] == 255]
            for x in xs[1:-1]:
                op[x, by] = c(band)
    return out


def framed(im, w, h):
    f = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    f.alpha_composite(im, ((w - im.width) // 2, h - im.height))
    return f


TIERS = {
    1: dict(box=LPC_SMALL, ramp=["262b44", "3a4466", "5a6988", "8b9bb4"], top=None, band=None),
    2: dict(box=LPC_BIG, ramp=["181425", "3a4466", "5a6988", "8b9bb4"], top="c0cbdc", band=None),
    3: dict(box=LPC_BIG, ramp=["181425", "262b44", "3a4466", "5a6988"], top="8b9bb4", band="feae34"),
}


def build_anvils():
    names = {1: "anvil.png", 2: "anvil_lv2.png", 3: "anvil_lv3.png"}
    for lv, t in TIERS.items():
        a = lpc_anvil(t["box"], t["ramp"], t["top"], t["band"])
        framed(a, 48, 32).save(GAME / names[lv])
        # Forge close-up: always the big silhouette, at an exact 2x.
        big = lpc_anvil(LPC_BIG, t["ramp"], t["top"], t["band"], shadow=None)
        big = big.resize((big.width * 2, big.height * 2), Image.NEAREST)
        fname = {1: "forge_anvil.png", 2: "forge_anvil_lv2.png", 3: "forge_anvil_lv3.png"}[lv]
        framed(big, 96, 64).save(GAME / fname)


# ------------------------------------------------------------ weapon rack ---
def build_rack():
    """Original standing weapon rack, 68x40: two posts, two rails with four pegs each."""
    w, h = 68, 40
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    wl, wm, wd = c("c28569"), c("b86f50"), c("733e39")

    def rect(x0, y0, x1, y1, fill, edge=OUT):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                px[x, y] = edge if x in (x0, x1) or y in (y0, y1) else fill
    rect(0, 0, 4, 39, wm)        # left post
    rect(63, 0, 67, 39, wm)      # right post
    for ry in (2, 21):           # rails
        rect(0, ry, 67, ry + 3, wm)
        for x in range(1, 67):
            px[x, ry + 1] = wl
        for i in range(4):       # pegs under each rail
            x = 4 + i * 15 + 6
            px[x, ry + 4] = c("5a6988")
            px[x + 1, ry + 4] = c("8b9bb4")
    for y in range(1, 39):
        px[2, y] = wl if y % 7 else wm
        px[65, y] = wl if y % 7 else wm
    rect(0, 37, 8, 39, wd)
    rect(59, 37, 67, 39, wd)
    im.save(GAME / "weapon_rack.png")


def build_icon_rep():
    """12x12 reputation icon: a gold laurel star."""
    rows = [
        "....##....",
        "...#yy#...",
        "...#yy#...",
        "####yY####",
        "#yyyyYyyy#",
        ".#yyYYyy#.",
        "..#yyyy#..",
        "..#yy#yy#.",
        ".#yy#.#yy#",
        ".###...###",
    ]
    im = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
    px = im.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            col = {"#": OUT, "y": c("feae34"), "Y": c("fee761")}.get(ch)
            if col:
                px[x + 1, y + 1] = col
    im.save(UI / "icon_rep.png")


def build_counter_cloth():
    """A strip of cloth on the counter where showcase pieces lie (16x6 tile)."""
    im = Image.new("RGBA", (16, 6), (0, 0, 0, 0))
    px = im.load()
    for x in range(16):
        for y in range(6):
            px[x, y] = c("a22633") if y < 5 else c("68386c")
        px[x, 0] = c("e43b44")
    im.save(GAME / "counter_cloth.png")


# --------------------------------------------------------------- shop bg ---
def plank_floor(im, x0, y0, x1, y1):
    import random
    rnd = random.Random(11)
    px = im.load()
    base, hi, lo, seam = c("b86f50"), c("c28569"), c("a2563f"[:0] + "733e39"), c("733e39")
    for y in range(y0, y1):
        row = (y - y0) // 4
        ry = (y - y0) % 4
        off = 0 if row % 2 == 0 else 8
        for x in range(x0, x1):
            plank = (x - x0 + off) // 16
            ex = (x - x0 + off) % 16
            if ry == 0:
                col = seam
            elif ex == 0 and (plank + row) % 2 == 0:
                col = seam
            elif ry == 1:
                col = hi if (plank * 7 + row * 3) % 5 else base
            else:
                col = base
            px[x, y] = col
    # sparse knots / grain on the 16 grid
    for _ in range(18):
        x = rnd.randrange(x0 + 2, x1 - 4)
        y = y0 + rnd.randrange(0, (y1 - y0) // 4) * 4 + 2
        px[x, y] = seam
        px[x + 1, y] = c("c28569")


def stone_tile(px, ox, oy, w=16, h=16, light="8b9bb4", mid="5a6988", dark="3a4466", mortar="262b44"):
    for y in range(h):
        for x in range(w):
            row = y // 8
            off = 0 if row % 2 == 0 else 8
            bx = (x + off) % 16
            ry = y % 8
            if ry == 7 or bx == 15:
                col = mortar
            elif ry == 0 or bx == 0:
                col = light
            elif ry == 6 or bx == 14:
                col = dark
            else:
                col = mid
            px[ox + x, oy + y] = c(col)


def hearth(im):
    px = im.load()
    x0, y0, w, h = 128, 0, 48, 58
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            pass
    # stone body
    for ty in range(0, h, 16):
        for tx in range(0, w, 16):
            stone_tile(px, x0 + tx, y0 + ty, 16, min(16, h - ty))
    # outline
    for x in range(x0, x0 + w):
        px[x, y0 + h - 1] = OUT
    for y in range(y0, y0 + h):
        px[x0, y] = OUT
        px[x0 + w - 1, y] = OUT
    # mantel
    for x in range(x0 - 2, x0 + w + 2):
        for y in (24, 25, 26):
            px[x, y] = OUT if y == 26 or x in (x0 - 2, x0 + w + 1) else (c("c28569") if y == 24 else c("733e39"))
    # firebox opening (fire sprite 32x32 drawn at 136,20 sits in here)
    ox0, oy0, ox1, oy1 = 136, 28, 167, 53
    for y in range(oy0, oy1 + 1):
        for x in range(ox0, ox1 + 1):
            col = c("181425")
            if y >= oy1 - 2:
                col = c("733e39") if (x + y) % 3 else c("be4a2f")
            if x in (ox0, ox1) or y == oy0:
                col = OUT
            px[x, y] = col
    # arch corners
    for (x, y) in ((ox0 + 1, oy0 + 1), (ox1 - 1, oy0 + 1)):
        px[x, y] = OUT


def counter(im, x0, x1, y0):
    px = im.load()
    for x in range(x0, x1):
        for y in range(y0, y0 + 16):
            ry = y - y0
            if ry == 0:
                col = OUT
            elif ry <= 1:
                col = c("e4a672")
            elif ry <= 4:
                col = c("c28569")
            elif ry == 5:
                col = OUT
            elif ry >= 15:
                col = OUT
            else:
                col = c("733e39") if ((x - x0) % 16) not in (0, 15) else c("3e2731")
                if ry == 6:
                    col = c("b86f50")
            px[x, y] = col
    for y in range(y0, y0 + 16):
        px[x0, y] = OUT
        px[x1 - 1, y] = OUT


def paste(im, path, pos):
    s = quantize(Image.open(GAME / path).convert("RGBA"))
    im.alpha_composite(s, pos)


def build_shop_bg():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), c("262b44"))
    px = im.load()
    plank_floor(im, 16, 32, 304, 180)
    plank_floor(im, 0, 160, 320, 180)
    # back wall band (rows 16-32) and side walls
    for tx in range(0, W, 16):
        stone_tile(px, tx, 16)
    for ty in range(32, 160, 16):
        stone_tile(px, 0, ty, light="5a6988", mid="3a4466", dark="262b44", mortar="181425")
        stone_tile(px, 304, ty, light="5a6988", mid="3a4466", dark="262b44", mortar="181425")
    for y in range(32, 160):
        px[15, y] = OUT
        px[304, y] = OUT
    # wall foot shadow line
    for x in range(16, 304):
        px[x, 32] = c("733e39")
    # wall dressing (mostly under the HUD band; bottoms peek out)
    # (the top 26 px sit under the HUD bar; no wall dressing that would peek out cut in half)
    hearth(im)
    counter(im, 64, 192, 112)
    # door in the right wall where customers enter
    paste(im, "door_side.png", (304, 112))
    for y in range(112, 128):
        px[303, y] = c("733e39")
    # props along the walls (kept off the walking lane y 100-126)
    paste(im, "barrel.png", (288, 34))
    paste(im, "crate.png", (288, 50))
    paste(im, "sack.png", (100, 36))
    paste(im, "chest_shut.png", (288, 68))
    im.save(GAME / "shop_bg.png")


# -------------------------------------------------------------- forge bg ---
def build_forge_bg():
    W, H = 320, 180
    im = Image.new("RGBA", (W, H), c("181425"))
    px = im.load()
    cx, cy = 160, 70
    floor_y = 80
    for y in range(floor_y):
        row = y // 8
        off = 0 if row % 2 == 0 else 8
        for x in range(W):
            bx = (x + off) // 16
            ry, rx = y % 8, (x + off) % 16
            bcx, bcy = bx * 16 - off + 8, row * 8 + 4
            d = ((bcx - cx) ** 2 + ((bcy - cy) * 1.6) ** 2) ** 0.5
            if d < 70:
                brick, hi, mortar = "733e39", "b86f50", "3e2731"
            elif d < 120:
                brick, hi, mortar = "3e2731", "733e39", "181425"
            else:
                brick, hi, mortar = "3e2731", "3e2731", "181425"
            if ry == 7 or rx == 15:
                col = mortar
            elif ry == 0 and d < 120:
                col = hi
            else:
                col = brick
            px[x, y] = c(col)
    # wall racks: hammer + tongs silhouettes on pegs, left and right
    def tool_rack(x0):
        for x in range(x0, x0 + 28):
            px[x, 16] = c("181425")
            px[x, 17] = c("733e39")
            px[x, 18] = c("181425")
        # hammer
        for y in range(19, 38):
            px[x0 + 6, y] = c("b86f50")
            px[x0 + 7, y] = c("733e39")
        for y in range(36, 42):
            for x in range(x0 + 2, x0 + 12):
                px[x, y] = c("181425") if x in (x0 + 2, x0 + 11) or y in (36, 41) else c("5a6988")
        # tongs
        for i, y in enumerate(range(19, 42)):
            px[x0 + 18 - (i // 8), y] = c("5a6988")
            px[x0 + 22 + (i // 8), y] = c("3a4466")
    tool_rack(14)
    tool_rack(278)
    # floor
    for y in range(floor_y, H):
        ry = (y - floor_y) % 6
        off = 0 if ((y - floor_y) // 6) % 2 == 0 else 16
        for x in range(W):
            seg = (x + off) // 32
            sx = seg * 32 - off + 16
            prow = (y - floor_y) // 6
            e = ((sx - cx) / 120.0) ** 2 + ((prow * 6 + 3) / 40.0) ** 2
            d = 0 if e < 1.0 else 999
            base = "733e39" if d < 90 else "3e2731"
            if ry == 0:
                col = "181425" if d >= 90 else "3e2731"
            elif ((x + off) % 32) == 0:
                col = "181425" if d >= 90 else "3e2731"
            elif ry == 1 and d < 90:
                col = "b86f50"
            else:
                col = base
            px[x, y] = c(col)
    for x in range(W):
        px[x, floor_y] = c("181425")
        px[x, floor_y + 1] = c("181425")
    im.save(GAME / "forge_bg.png")


# --------------------------------------------------- palette lock pass ---
SKIP = {"title_vignette.png", "shop_bg_base.png"}


def lock_palette():
    changed = []
    for d in (GAME, ANIM, UI):
        for f in sorted(d.glob("*.png")):
            if f.name in SKIP:
                continue
            im = Image.open(f).convert("RGBA")
            if off_palette(im) == 0:
                continue
            quantize(im).save(f)
            changed.append(str(f.relative_to(ROOT)))
    return changed


if __name__ == "__main__":
    what = sys.argv[1:]
    if "chars" in what or "all" in what:
        print(build_characters())
        preview()
    if "anvils" in what or "all" in what:
        build_anvils()
    if "rack" in what or "all" in what:
        build_rack()
        build_icon_rep()
    if "bg" in what or "all" in what:
        build_shop_bg()
    if "forgebg" in what or "all" in what:
        build_forge_bg()
    if "lock" in what or "all" in what:
        print("quantized:", len(lock_palette()))
