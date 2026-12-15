#!/usr/bin/env python3
"""Pixel-art hero image for the Analogizer guide, v2: a portrait handheld (orange shell) on its
stand with the yellow Analogizer case on top, a professional CRT monitor with a front panel of
knobs and buttons, a SNAC adapter and a SNES-style pad.  Original drawing; the only logo or text
is Analogizer's own.  Native 440x330, saved x3 (1320x990) with nearest-neighbour.

    python3 make_hero.py OUT.png
"""
import math, random, sys
import numpy as np
from PIL import Image

JR_PAL = {
    'k': '#0b0905', 'a': '#ffc10e', 'o': '#ff9800', 'y': '#ffe94a', 'w': '#ffffff', 'r': '#ff5a5f',
    'R': '#ff3b30', 'b': '#2f6bff', 'p': '#ff7eb6', 's': '#8fd8ff', 'g': '#aeb7c9', 'G': '#5d667a',
    'c': '#38e0e0', 'm': '#ff55d6', 'n': '#3bd67f',
}
JR_LAYERS = [
    [
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '......kkkkkkkkkkkkkkkkkkkkkkkkkkkk......',
        '......kyooookkyooooooooooooooooook......',
        '......kyoookkokyoooooooooooooooook......',
        '......kyookkyookyooooooooooooooook......',
        '......kyokkkkkkkkyoooooooooooooook......',
        '......kyyyyyyyyyyyyyyyyyyyyyyyyyyk......',
        '......kkkkkkkkkkkkkkkkkkkkkkkkkkkk......',
        '.........koaaaaaaaaaaaaaaaaaaak.........',
        '.........koaaakkkkkaaaaaaaaaaak.........',
        '.........koaaaaaaaaaakkkkkaaaak.kkkkk...',
        '.........koaaaaaaaaaaaaaaaaaaakkkaaakk..',
        '.........koaaaakkkkaaaaaaaaaaakkaaaaak..',
        '.........kokkakwkkkkaakkkaaaaakkaaaaak..',
        '.........kokaakwkkkkakwkkkaaaakkaaaaak..',
        '.........koakakkkkkkkkwkkkaaaakkkaaakk..',
        '.........koakakykkwkakykwkaaaak.kaakk...',
        '......kkkkoakaakkkkaaakkkaaaaakkkaak....',
        '......kaakoaakaaaaaaaaaaaaaakkkkaaak....',
        '......kaakoaaakkkkkkkkkkkkkkkkkkaakk....',
        '......kaakoaaaaakkkkrrrrrrkkkakaaak.....',
        '......kaakoaaaaaaakkkkkkkkkkaakaakk.....',
        '......kaakoaaaaaaaakkkkkkkkaaakaak......',
        '......kaakoaaaaaaaaaaaaaaaaaaakakk......',
        '......kkkkoaaaaaaaaaaakkkkkaaakkk.......',
        '.........koaaaaaaaaaaaaaaaaaaak.........',
        '.........koaaaaaaaaaaaaaaaaaaak.........',
        '.........koyyooooooooooooooyyak.........',
        '.........koyyoaaaaaaaaaaaaoyyak.........',
        '.........kkkkkkkkkkkkkkkkkkkkkk.........',
        '........................................',
        '........................................',
        '........................................',
    ],
    [
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '.....................................y..',
        '....................................ywy.',
        '.....................................y..',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
        '........................................',
    ],
]

W, H, S = 440, 330, 3
img = np.zeros((H, W, 3), np.uint8)
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def hx(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def px(x, y, c):
    x, y = int(x), int(y)
    if 0 <= x < W and 0 <= y < H:
        img[y, x] = hx(c) if isinstance(c, str) else c


def get(x, y):
    return tuple(int(v) for v in img[int(y), int(x)])


def rect(x0, y0, x1, y1, c):
    c = hx(c) if isinstance(c, str) else c
    img[max(y0, 0):min(y1, H), max(x0, 0):min(x1, W)] = c


def inside_rr(x, y, x0, y0, x1, y1, r):
    cx = min(max(x, x0 + r), x1 - 1 - r)
    cy = min(max(y, y0 + r), y1 - 1 - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.6


def rrect(x0, y0, x1, y1, r, c):
    c = hx(c) if isinstance(c, str) else c
    for y in range(y0, y1):
        for x in range(x0, x1):
            if inside_rr(x, y, x0, y0, x1, y1, r):
                px(x, y, c)


def disc(cx, cy, r, c):
    for y in range(int(cy - r - 1), int(cy + r + 2)):
        for x in range(int(cx - r - 1), int(cx + r + 2)):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                px(x, y, c)


def mixc(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def dmix(x, y, a, b, t):
    return b if (BAYER[y % 4][x % 4] + 0.5) / 16 < t else a


def bez(p0, p1, p2, p3, n=160):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append((u ** 3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t ** 3 * p3[0],
                    u ** 3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t ** 3 * p3[1]))
    return out


def poly(pts):
    out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) * 2 + 1
        for i in range(n + 1):
            out.append((x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n))
    return out


def cable(pts, body='#101216', edge='#2d323c', r=1.6):
    for (x, y) in pts:
        disc(x - 0.8, y - 0.8, r, hx(edge))
    for (x, y) in pts:
        disc(x, y, r, hx(body))


def shadow(x0, x1, y, h=3, strength=0.55):
    for yy in range(y, y + h):
        for x in range(x0, x1):
            t = strength * (1 - (yy - y) / h)
            px(x, yy, dmix(x, yy, get(x, yy), (6, 8, 12), t))


FONT = {  # 4x5 pixel letters
    'A': ('0110', '1001', '1111', '1001', '1001'), 'N': ('1001', '1101', '1011', '1001', '1001'),
    'L': ('1000', '1000', '1000', '1000', '1111'), 'O': ('0110', '1001', '1001', '1001', '0110'),
    'G': ('0111', '1000', '1011', '1001', '0111'), 'I': ('1110', '0100', '0100', '0100', '1110'),
    'Z': ('1111', '0001', '0110', '1000', '1111'), 'E': ('1111', '1000', '1110', '1000', '1111'),
    'R': ('1110', '1001', '1110', '1010', '1001'),
}


def text(x, y, s, c):
    for ch in s:
        for j, row in enumerate(FONT[ch]):
            for i, b in enumerate(row):
                if b == '1':
                    px(x + i, y + j, c)
        x += 5


# ============================================================ background
GY = 262
for y in range(GY):
    t = y / GY
    a, b = hx('#0a0d13'), hx('#111a2a')
    for x in range(W):
        img[y, x] = dmix(x, y, a, b, t ** 1.4)
for y in range(8, GY - 4, 12):
    for x in range(6 + (y // 12 % 2) * 6, W - 4, 12):
        px(x, y, '#141d2c')
SCX, SCY = 120, 150
for y in range(0, GY):
    for x in range(0, 270):
        d = math.hypot((x - SCX) / 1.25, (y - SCY))
        t = max(0.0, 1 - d / 140) ** 1.5 * 0.85
        t = round(t * 8) / 8
        if t > 0:
            px(x, y, dmix(x, y, get(x, y), hx('#16295c'), t))

rect(0, GY, W, H, '#1c2432')
for y in range(GY + 2, H):
    if (y - GY) % 26 in (0, 1):
        rect(0, y, W, y + 1, '#141a26')
rect(0, GY, W, GY + 1, '#5a6d92')
rect(0, GY + 1, W, GY + 2, '#364560')
random.seed(3)
for _ in range(230):
    y = random.randint(GY + 3, H - 1)
    x = random.randint(0, W - 12)
    if (y - GY) % 26 in (0, 1):
        continue
    c = random.choice(['#222c3c', '#19212e', '#263246'])
    for i in range(random.randint(4, 12)):
        px(x + i, y, c)

# ============================================================ game scene (used on both screens)
def scene(x0, y0, w, h, tiny=False):
    """A generic platformer scene, drawn in normalised coordinates."""
    for yy in range(h):
        for xx in range(w):
            u, v = xx / w, yy / h
            # sky
            bands = ('#2a78dc', '#3a8ae6', '#58a2ee', '#7dbcf6', '#a4d6ff')
            c = hx(bands[min(4, int(v / 0.62 * 5))])
            # distant mountains
            m = 0.50 + 0.07 * math.sin(u * 9 + 1) + 0.03 * math.sin(u * 23)
            if v > m:
                c = hx('#3f95a8') if (xx // 3 + yy // 3) % 2 else hx('#4aa3b3')
            # green hills with the stripe pattern
            hh = 0.63 + 0.05 * math.sin(u * 7 + 2) + 0.025 * math.sin(u * 17)
            if v > hh:
                k = (xx // 4 + yy // 4) % 2
                c = hx('#35b04a') if k else hx('#2a963d')
                if v < hh + 0.012:
                    c = hx('#7be07a')
            # ground
            if v > 0.80:
                t = 8 if not tiny else 4
                if v < 0.80 + 0.04:
                    c = hx('#58d05a') if (xx // 2) % 2 else hx('#3fb44a')
                else:
                    c = hx('#b8601e') if (xx // t + yy // t) % 2 == 0 else hx('#d77f2c')
            px(x0 + xx, y0 + yy, c)
    # clouds: a few round puffs with a flat shaded base
    for (cu, cv, sc) in ((0.20, 0.17, 1.0), (0.66, 0.27, 1.25), (0.90, 0.09, 0.8)):
        r0 = w * 0.05 * sc
        cx, cy = x0 + cu * w, y0 + cv * h
        pts = [(-1.6, 0.35, 0.65), (-0.8, 0.0, 0.95), (0.1, -0.25, 1.1), (1.0, 0.05, 0.9), (1.7, 0.35, 0.6)]
        for (ox, oy, rr) in pts:
            disc(cx + ox * r0, cy + oy * r0, rr * r0, '#ffffff')
        rect(int(cx - 1.7 * r0), int(cy + 0.35 * r0), int(cx + 1.7 * r0), int(cy + 0.9 * r0) + 1, '#ffffff')
        for yy in range(int(cy - 2 * r0), int(cy + r0 + 3)):
            for xx in range(int(cx - 3 * r0), int(cx + 3 * r0)):
                if get(xx, yy) == (255, 255, 255) and get(xx, yy + 1) != (255, 255, 255) and get(xx, yy + 1) != (207, 227, 251):
                    px(xx, yy, '#cfe3fb')
    # coins
    cs = [(0.52, 0.55), (0.60, 0.50), (0.68, 0.47), (0.76, 0.50), (0.84, 0.55)]
    for (u, v) in cs:
        cx, cy = x0 + u * w, y0 + v * h
        disc(cx, cy, 3 if not tiny else 1.5, '#ffd23a')
        if not tiny:
            disc(cx, cy, 1.2, '#b8860b')
            px(cx - 1, cy - 2, '#fff2a0')


# ============================================================ cables that end behind the monitor
cable([(296, 90), (296, 84)] + bez((296, 84), (296, 40), (240, 34), (226, 150), 220)[1:]
      + poly([(226, 150), (214, 170)]))

# ============================================================ CRT monitor (professional video monitor)
MX0, MX1, MY0, MY1 = 18, 222, 80, GY
shadow(14, 232, MY1, 5, 0.85)
rect(26, MY0 - 8, MX1 - 8, MY0, '#26282d')            # top face
rect(26, MY0 - 8, MX1 - 8, MY0 - 7, '#42454d')
for x in range(54, 186, 5):
    rect(x, MY0 - 5, x + 3, MY0 - 3, '#111214')
rrect(MX0, MY0, MX1, MY1 - 5, 5, '#17181c')
rect(MX0 + 2, MY0, MX1 - 2, MY0 + 2, '#33363d')
rect(MX0, MY0 + 3, MX0 + 2, MY1 - 8, '#2a2d33')
rect(MX1 - 2, MY0 + 3, MX1, MY1 - 8, '#0b0c0e')
rect(MX0 + 3, MY1 - 8, MX1 - 3, MY1 - 5, '#0b0c0e')
rect(30, MY1 - 5, 62, MY1, '#0b0c0e')
rect(178, MY1 - 5, 210, MY1, '#0b0c0e')
# bezel and recess
rrect(32, 90, 208, 217, 15, '#202226')
rect(40, 90, 200, 91, '#2f3238')
rrect(36, 94, 204, 215, 12, '#08090b')
rect(46, 214, 194, 215, '#2a2d33')
GX0, GY0, GX1, GY1 = 46, 99, 194, 210                  # 148 x 111 (4:3)
scene(GX0, GY0, GX1 - GX0, GY1 - GY0)
for y in range(GY0 - 2, GY1 + 2):
    for x in range(GX0 - 2, GX1 + 2):
        if not inside_rr(x, y, GX0, GY0, GX1, GY1, 11):
            px(x, y, '#08090b')
            continue
        c = get(x, y)
        if (y - GY0) % 3 == 2:
            c = mixc(c, (0, 0, 0), 0.30)
        dx = (x - (GX0 + GX1) / 2) / ((GX1 - GX0) / 2)
        dy = (y - (GY0 + GY1) / 2) / ((GY1 - GY0) / 2)
        v = max(0.0, (dx * dx + dy * dy) - 1.0) * 0.5
        px(x, y, mixc(c, (0, 0, 0), round(min(v, 0.4) * 5) / 5))
for k, (L, a) in enumerate(((16, 0.30), (9, 0.20))):
    for i in range(L):
        for w in range(2):
            x, y = GX0 + 9 + k * 5 + i, GY0 + 8 + (L - i)
            if inside_rr(x + w, y, GX0, GY0, GX1, GY1, 11):
                px(x + w, y, mixc(get(x + w, y), (255, 255, 255), a))
# front control panel: power button, knobs, push-button block
rect(30, 221, 210, 255, '#101113')
rect(30, 221, 210, 222, '#2a2c31')
rect(30, 254, 210, 255, '#27292e')
disc(44, 240, 6, '#0a0a0c'); disc(44, 240, 5, '#34363d'); disc(43, 239, 3.5, '#4d5059')
rect(42, 229, 46, 232, '#3ddc97'); rect(42, 229, 43, 230, '#b8ffe0')
rect(56, 236, 82, 244, '#17181b'); rect(57, 237, 81, 243, '#1d1f23')      # blank name plate
for k in range(5):
    cx = 100 + k * 17
    disc(cx, 238, 6.5, '#0a0a0c'); disc(cx, 238, 5.5, '#3a3d44'); disc(cx - 1, 237, 3.5, '#565a63')
    rect(cx, 232, cx + 1, 237, '#0e0f11')
for r in range(2):
    for k in range(4):
        x, y = 176 + k * 9, 228 + r * 12
        rect(x, y, x + 7, y + 8, '#0a0a0c'); rect(x + 1, y + 1, x + 6, y + 7, '#2d3037'); rect(x + 1, y + 1, x + 6, y + 2, '#454953')
for k, c in enumerate(('#3ddc97', '#ff4d4d', '#ffb300')):
    rect(176 + k * 6, 222, 178 + k * 6, 224, c)

# CRT glow on the desk
for y in range(GY + 2, GY + 32):
    for x in range(30, 214):
        d = math.hypot((x - 120) / 92.0, (y - GY - 2) / 22.0)
        if d < 0.55:
            px(x, y, mixc(get(x, y), hx('#5b86d8'), 0.20))
        elif d < 1.0:
            px(x, y, mixc(get(x, y), hx('#5b86d8'), 0.10))

# ============================================================ Jr. on top of the monitor
JX, JY = 150, MY0 - 8 - 37
shadow(JX + 3, JX + 35, MY0 - 8, 1, 0.5)
for rows in JR_LAYERS:
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in JR_PAL:
                px(JX + x, JY + y, hx(JR_PAL[c]))

# ============================================================ the handheld on its stand
OR, ORH, ORS, ORD = '#f3a634', '#ffd786', '#c97a1d', '#8f5410'
PX0, PX1, PY0, PY1 = 270, 334, 130, 254
shadow(250, 354, GY, 5, 0.85)
# stand (purple, printed)
rrect(250, 250, 354, 262, 3, '#4a2a86')
rect(252, 250, 352, 252, '#7a52c4')
rect(252, 259, 352, 261, '#2f1a5a')
rrect(258, 236, 346, 252, 3, '#5a36a0')
rect(260, 236, 344, 237, '#8d68d8')
rect(258, 220, 270, 250, '#4a2a86'); rect(334, 220, 346, 250, '#3b2270')
rect(258, 220, 270, 221, '#7a52c4')
# body
random.seed(11)
rrect(PX0, PY0, PX1, PY1, 9, OR)
for y in range(PY0, PY1):                               # speckled plastic
    for x in range(PX0, PX1):
        if get(x, y) == hx(OR) and random.random() < 0.035:
            px(x, y, random.choice(['#f9bb55', '#e69a2c']))
rect(PX0 + 8, PY0, PX1 - 8, PY0 + 1, ORH)
rect(PX0, PY0 + 8, PX0 + 1, PY1 - 10, '#ffc766')
rect(PX1 - 3, PY0 + 8, PX1, PY1 - 10, ORS)
rect(PX1 - 1, PY0 + 8, PX1, PY1 - 10, ORD)
rect(PX0 + 10, PY1 - 3, PX1 - 10, PY1, ORS)
# screen
rrect(PX0 + 6, PY0 + 10, PX1 - 6, PY0 + 62, 4, '#0a0a0d')
rect(PX0 + 6, PY0 + 10 + 3, PX0 + 7, PY0 + 58, '#1c1d22')
SX0, SY0 = PX0 + 9, PY0 + 14
scene(SX0, SY0, 46, 41, tiny=True)
for y in range(SY0, SY0 + 41):
    if (y - SY0) % 3 == 2:
        for x in range(SX0, SX0 + 46):
            px(x, y, mixc(get(x, y), (0, 0, 0), 0.28))
for i in range(7):
    px(SX0 + 2 + i, SY0 + 1 + i // 2, mixc(get(SX0 + 2 + i, SY0 + 1 + i // 2), (255, 255, 255), 0.3))
# d-pad, face buttons, three small buttons
dx, dy = PX0 + 16, PY0 + 84
rect(dx - 8, dy - 3, dx + 9, dy + 4, ORS); rect(dx - 3, dy - 8, dx + 4, dy + 9, ORS)
rect(dx - 8, dy - 4, dx + 9, dy + 3, '#e08c24'); rect(dx - 3, dy - 9, dx + 4, dy + 8, '#e08c24')
rect(dx - 8, dy - 4, dx + 9, dy - 3, ORH); rect(dx - 3, dy - 9, dx + 4, dy - 8, ORH)
rect(dx - 2, dy - 2, dx + 3, dy + 3, '#c97a1d')
bx, by = PX1 - 17, PY0 + 83
for (ox, oy) in ((0, -8), (-8, 0), (8, 0), (0, 8)):
    disc(bx + ox, by + oy + 1, 4.4, ORD)
    disc(bx + ox, by + oy, 4.2, '#d98a22')
    disc(bx + ox - 0.4, by + oy - 0.5, 3.2, '#f6b04a')
    px(bx + ox - 1, by + oy - 2, ORH)
for k in range(3):
    cx, cy = PX0 + 24 + k * 8, PY0 + 108
    disc(cx, cy + 0.6, 2.3, ORD); disc(cx, cy, 2.0, '#e08c24'); px(cx - 1, cy - 1, ORH)
rect(PX0 - 2, PY0 + 24, PX0, PY0 + 34, '#d98a22')       # power button on the side
rect(PX1, PY0 + 40, PX1 + 2, PY0 + 50, '#c97a1d')

# ============================================================ Analogizer (yellow case with ears)
Y, YH, YS, YD, YO = '#ffc61a', '#ffe680', '#d99a00', '#8a5a00', '#3f2800'
CX0, CX1 = 264, 340
# ears hugging the handheld's top corners
for (x0, x1) in ((CX0, CX0 + 8), (CX1 - 8, CX1)):
    rrect(x0, 106, x1, 150, 3, Y)
    rect(x0, 112, x0 + 1, 148, YH)
    rect(x1 - 1, 112, x1, 148, YS)
    rect(x0, 148, x1, 150, YS)
# front of the case
rrect(CX0, 104, CX1, 134, 4, Y)
rect(CX0 + 3, 104, CX1 - 3, 105, YH)
rect(CX0, 108, CX0 + 1, 130, YH)
rect(CX1 - 2, 108, CX1, 130, YS)
rect(CX0 + 3, 131, CX1 - 3, 134, YS)
rect(CX0 + 4, 133, CX1 - 4, 134, YD)
random.seed(5)
for _ in range(60):                                   # printed-plastic grain
    px(random.randint(CX0 + 4, CX1 - 4), random.randint(108, 130), random.choice([YH, '#f0b800']))
text(CX0 + 14, 115, 'ANALOGIZER', '#ffec9a')
text(CX0 + 14, 114, 'ANALOGIZER', YO)
rect(CX0 + 12, 123, CX1 - 12, 124, YS)
# top face (end face) seen from above
for yy in range(94, 104):
    k = (yy - 94) / 9.0
    inset = int(round(4 * (1 - k)))
    rect(CX0 + inset, yy, CX1 - inset, yy + 1, '#ffd24a' if yy < 98 else Y)
rect(CX0 + 4, 94, CX1 - 4, 95, YH)
# VGA connector (blue D-sub in a metal shell) and USB-A
rrect(274, 96, 304, 104, 1, '#c4cad4')
rect(275, 96, 303, 97, '#eef1f6')
rect(279, 97, 299, 103, '#2f55c9'); rect(280, 98, 298, 102, '#5b8cff')
for x in range(281, 298, 3):
    px(x, 100, '#17317a')
rect(271, 97, 274, 103, '#c9ced8'); rect(304, 97, 307, 103, '#c9ced8')   # thumbscrews
rect(271, 97, 274, 98, '#ffffff'); rect(304, 97, 307, 98, '#ffffff')
rect(314, 96, 330, 104, '#aab2c0')
rect(315, 97, 329, 103, '#1f5bff'); rect(316, 99, 328, 100, '#e8edf4')

# ---------------------------------------------------------------- plugs and cables
rrect(279, 82, 301, 97, 2, '#2c4fb8')
rect(280, 82, 300, 83, '#5b8cff'); rect(280, 83, 300, 84, '#3d66d6')
rect(282, 87, 298, 94, '#264396')
rect(276, 87, 279, 93, '#aeb6c4'); rect(301, 87, 304, 93, '#aeb6c4')
rect(276, 87, 279, 88, '#eef1f6'); rect(301, 87, 304, 88, '#eef1f6')
rect(286, 76, 294, 82, '#171a20'); rect(286, 76, 287, 82, '#2d323c')
rect(317, 84, 327, 96, '#1f5bff'); rect(317, 84, 318, 96, '#6c9bff'); rect(317, 84, 327, 85, '#6c9bff')
rect(319, 76, 325, 84, '#171a20'); rect(319, 76, 320, 84, '#2d323c')
path = bez((322, 76), (322, 50), (424, 52), (420, 130), 120)
path += poly([(420, 130), (420, 262)])
path += bez((420, 262), (420, 276), (414, 282), (404, 282), 40)
cable(path)

# ============================================================ SNAC adapter and the pad
shadow(366, 410, 292, 3, 0.8)
rrect(366, 264, 408, 292, 3, '#c9ccd2')
rect(367, 264, 407, 266, '#eceef2')
rect(367, 288, 407, 292, '#8f95a2')
rect(369, 270, 384, 282, '#9aa0ac')
for k in range(7):
    rect(371 + k * 2, 272, 372 + k * 2, 280, '#6a707c')           # pins
rect(388, 272, 405, 280, '#aeb4c0'); rect(390, 274, 403, 278, '#5c6270')   # USB port
rect(396, 266, 400, 268, '#ffb300')

PXA, PXB, PYA, PYB = 232, 346, 280, 316
shadow(238, 346, PYB + 4, 4, 0.8)
for (yy, col, xs) in ((4, '#7b808c', 0), (0, '#d3d5da', 0)):          # underside, then top
    for (x0, x1) in ((PXA, PXA + 32), (PXB - 32, PXB)):
        rrect(x0, PYA + yy, x1, PYB + yy - 4, 14, col)
    rrect(PXA + 16, PYA + 4 + yy, PXB - 16, PYB - 8 + yy, 3, col)
rect(PXA + 14, PYA, PXB - 14, PYA + 1, '#eceef2')
rrect(PXA + 38, PYA + 8, PXB - 38, PYB - 10, 3, '#a9aebb')         # centre panel
rect(PXA + 40, PYA + 9, PXB - 40, PYA + 10, '#c4c8d2')
rect(PXA + 44, PYB - 18, PXA + 52, PYB - 16, '#666b78'); rect(PXA + 56, PYB - 18, PXA + 64, PYB - 16, '#666b78')
rect(PXA + 44, PYA + 12, PXA + 66, PYA + 14, '#7f8593')
ddx, ddy = PXA + 20, PYA + 17
rect(ddx - 8, ddy - 3, ddx + 9, ddy + 4, '#34373f'); rect(ddx - 3, ddy - 8, ddx + 4, ddy + 9, '#34373f')
rect(ddx - 8, ddy - 3, ddx + 9, ddy - 2, '#585d69'); rect(ddx - 3, ddy - 8, ddx + 4, ddy - 7, '#585d69')
rect(ddx - 2, ddy - 2, ddx + 3, ddy + 3, '#24262c')
fbx, fby = PXB - 21, PYA + 16
for (ox, oy, col, hi) in ((0, -8, '#3f73e0', '#7aa2ff'), (0, 8, '#f0c030', '#ffe27a'),
                          (-8, 0, '#3fae5a', '#86e09c'), (8, 0, '#e0453e', '#ff8a82')):
    disc(fbx + ox, fby + oy, 4.2, '#1a1c22'); disc(fbx + ox, fby + oy, 3.4, col); px(fbx + ox - 1, fby + oy - 2, hi)
cable(bez((PXB - 20, PYA + 1), (PXB - 16, PYA - 16), (362, 268), (368, 278), 40), r=1.3)

out = Image.fromarray(img, 'RGB').resize((W * S, H * S), Image.NEAREST)
out.save(sys.argv[1] if len(sys.argv) > 1 else 'hero.png', optimize=False)
print('OK', out.size)
