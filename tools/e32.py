"""Endesga 32 palette helpers (palette by ENDESGA, free to use)."""
from PIL import Image

HEX = ("be4a2f d77643 ead4aa e4a672 b86f50 733e39 3e2731 a22633 e43b44 f77622 "
       "feae34 fee761 63c74d 3e8948 265c42 193c3e 124e89 0099db 2ce8f5 ffffff "
       "c0cbdc 8b9bb4 5a6988 3a4466 262b44 181425 ff0044 68386c b55088 f6757a "
       "e8b796 c28569").split()
E32 = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in HEX]
N = {h: E32[i] for i, h in enumerate(HEX)}


def c(h):
    return N[h] + (255,)


def nearest(rgb, pal=E32):
    r, g, b = rgb[:3]
    best, bd = None, 1e18
    for p in pal:
        rm = (r + p[0]) / 2
        d = (2 + rm / 256) * (r - p[0]) ** 2 + 4 * (g - p[1]) ** 2 + (2 + (255 - rm) / 256) * (b - p[2]) ** 2
        if d < bd:
            bd, best = d, p
    return best


def quantize(im, pal=E32, alpha_cut=128):
    im = im.convert("RGBA")
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    src, dst = im.load(), out.load()
    cache = {}
    for y in range(im.height):
        for x in range(im.width):
            p = src[x, y]
            if p[3] < alpha_cut:
                continue
            k = p[:3]
            if k not in cache:
                cache[k] = nearest(k, pal)
            dst[x, y] = cache[k] + (255,)
    return out


def ramp_map(im, ramp, lum_min=None, lum_max=None):
    """Map opaque pixels by luminance onto an ordered list of hex colours."""
    im = im.convert("RGBA")
    px = im.load()
    lums = sorted({int(0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2])
                   for p in (px[x, y] for y in range(im.height) for x in range(im.width)) if p[3] > 0})
    lo = lum_min if lum_min is not None else lums[0]
    hi = lum_max if lum_max is not None else lums[-1]
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    o = out.load()
    for y in range(im.height):
        for x in range(im.width):
            p = px[x, y]
            if p[3] < 128:
                continue
            l = 0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2]
            t = 0 if hi == lo else (l - lo) / (hi - lo)
            i = max(0, min(len(ramp) - 1, int(t * len(ramp))))
            o[x, y] = c(ramp[i])
    return out


def off_palette(im):
    im = im.convert("RGBA")
    s = set(E32)
    return sum(1 for p in im.getdata() if p[3] > 0 and p[:3] not in s)
