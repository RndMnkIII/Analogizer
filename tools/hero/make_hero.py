#!/usr/bin/env python3
"""Pixel-art hero image for the Analogizer guide: Pocket + Analogizer on a stand, SNAC
adapter with a SNES-style pad, and a professional CRT monitor.  Original drawing, no third-party
brand marks (the only logo is Analogizer's own).  Native size 400x300, saved scaled x3 (1200x900) with nearest-neighbour.

    python3 make_hero.py OUT.png
"""
import json, math, random, sys
import numpy as np
from PIL import Image

JR_PAL = {
    'k': '#0b0905',
    'a': '#ffc10e',
    'o': '#ff9800',
    'y': '#ffe94a',
    'w': '#ffffff',
    'r': '#ff5a5f',
    'R': '#ff3b30',
    'b': '#2f6bff',
    'p': '#ff7eb6',
    's': '#8fd8ff',
    'g': '#aeb7c9',
    'G': '#5d667a',
    'c': '#38e0e0',
    'm': '#ff55d6',
    'n': '#3bd67f',
}
# 'wave' pose of Analogizer Jr. (body + effect layer), from AnalogizerToolbox/tools/jr/jr_frames.json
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

W, H, S = 400, 300, 3
img = np.zeros((H, W, 3), np.uint8)
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
random.seed(7)


def hx(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def px(x, y, c):
    if 0 <= x < W and 0 <= y < H:
        img[y, x] = c if not isinstance(c, str) else hx(c)


def get(x, y):
    return tuple(int(v) for v in img[y, x])


def rect(x0, y0, x1, y1, c):                     # x1, y1 exclusive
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


def dmix(x, y, a, b, t):                          # ordered dither between a and b
    return b if (BAYER[y % 4][x % 4] + 0.5) / 16 < t else a


def bez(p0, p1, p2, p3, n=120):
    out = []
    for i in range(n + 1):
        t = i / n
        u = 1 - t
        out.append((u ** 3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0] + t ** 3 * p3[0],
                    u ** 3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1] + t ** 3 * p3[1]))
    return out


def poly(pts):                                    # dense polyline through control points
    out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) * 2 + 1
        for i in range(n + 1):
            out.append((x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n))
    return out


def cable(pts, body='#101216', edge='#2d323c', r=1.6):
    for (x, y) in pts:                            # highlight: shifted up-left
        disc(x - 0.8, y - 0.8, r, hx(edge))
    for (x, y) in pts:
        disc(x, y, r, hx(body))


# ------------------------------------------------------------------ background
GY = 236                                           # desk edge
for y in range(GY):
    t = y / GY
    a, b = hx('#0a0d13'), hx('#101827')
    for x in range(W):
        img[y, x] = dmix(x, y, a, b, t ** 1.4)
# faint wall dots, like a perforated panel
for y in range(8, GY - 4, 12):
    for x in range(6 + (y // 12 % 2) * 6, W - 4, 12):
        px(x, y, '#141d2c')

# screen glow on the wall around the monitor (drawn before the monitor)
SCX, SCY = 116, 138
for y in range(0, GY):
    for x in range(0, 250):
        d = math.hypot((x - SCX) / 1.25, (y - SCY))
        t = max(0.0, 1 - d / 128) ** 1.5 * 0.85
        t = round(t * 8) / 8
        if t > 0:
            px(x, y, dmix(x, y, get(x, y), hx('#16295c'), t))

# ------------------------------------------------------------------ desk
rect(0, GY, W, H, '#1c2432')
for y in range(GY + 2, H):
    for x in range(W):
        if (y - GY) % 24 in (0, 1):
            px(x, y, '#141a26')                    # plank seam
rect(0, GY, W, GY + 1, '#5a6d92')
rect(0, GY + 1, W, GY + 2, '#364560')
random.seed(3)
for _ in range(190):                               # wood grain dashes
    y = random.randint(GY + 3, H - 1)
    x = random.randint(0, W - 12)
    if (y - GY) % 24 in (0, 1):
        continue
    L = random.randint(4, 12)
    c = random.choice(['#222c3c', '#19212e', '#263246'])
    for i in range(L):
        px(x + i, y, c)

# ------------------------------------------------------------------ cables behind the monitor
VGA_PLUG = (293, 112)
cable([(294, 112), (294, 104)] + bez((294, 104), (294, 66), (222, 60), (206, 150), 200)[1:] + poly([(206, 150), (196, 160)]))


def shadow(x0, x1, y, h=3, strength=0.55):
    for yy in range(y, y + h):
        for x in range(x0, x1):
            t = strength * (1 - (yy - y) / h)
            c = get(x, yy)
            px(x, yy, dmix(x, yy, c, (6, 8, 12), t))


# ------------------------------------------------------------------ CRT monitor
MX0, MX1, MY0, MY1 = 28, 204, 72, 236
shadow(24, 214, MY1, 5, 0.8)
rect(34, MY0 - 7, MX1 - 6, MY0, '#454c5a')         # top face
rect(34, MY0 - 7, MX1 - 6, MY0 - 6, '#5f6879')
for x in range(60, 172, 5):                         # vent slots
    rect(x, MY0 - 5, x + 3, MY0 - 3, '#2a2f39')
rrect(MX0, MY0, MX1, MY1 - 4, 4, '#2b303a')
rect(MX0, MY0, MX1, MY0 + 1, '#566075')             # top edge light
rect(MX0, MY0 + 1, MX1, MY0 + 2, '#3e4553')
rect(MX0, MY0 + 2, MX0 + 1, MY1 - 6, '#3e4553')
rect(MX1 - 2, MY0 + 3, MX1, MY1 - 6, '#1c1f26')     # right shadow side
rect(MX0 + 3, MY1 - 6, MX1 - 2, MY1 - 4, '#1c1f26')
rect(38, MY1 - 4, 66, MY1, '#14161b')               # feet
rect(166, MY1 - 4, 194, MY1, '#14161b')

# screen recess and glass
rrect(40, 82, 192, 198, 11, '#07080b')
rect(46, 197, 186, 199, '#3a404c')                  # lower lip of the recess
rrect(40, 82, 192, 198, 11, '#07080b')
GX0, GY0, GX1, GY1 = 46, 87, 186, 192               # 140 x 105 (4:3)
bars = ['#c4c4c4', '#c4c400', '#00c4c4', '#00c400', '#c400c4', '#c40000', '#0000c4']
rev = ['#0000c4', '#0b0b0b', '#c400c4', '#0b0b0b', '#00c4c4', '#0b0b0b', '#c4c4c4']
for y in range(GY0, GY1):
    for x in range(GX0, GX1):
        i = min((x - GX0) // 20, 6)
        t = y - GY0
        if t < 66:
            c = bars[i]
        elif t < 76:
            c = rev[i]
        else:
            u = x - GX0
            if u < 20:
                c = '#0a1a4a'
            elif u < 60:
                c = '#e8e8e8'
            elif u < 80:
                c = '#3a0a6a'
            elif u < 100:
                c = '#0b0b0b'
            elif u < 112:
                c = ['#0b0b0b', '#050505', '#161616'][(u - 100) // 4]
            else:
                c = '#0b0b0b'
        px(x, y, c)
# glass: round the corners, scanlines, vignette, highlight
for y in range(GY0 - 1, GY1 + 1):
    for x in range(GX0 - 1, GX1 + 1):
        if not inside_rr(x, y, GX0, GY0, GX1, GY1, 9):
            px(x, y, '#07080b')
            continue
        c = get(x, y)
        if (y - GY0) % 3 == 2:                      # scanline gap
            c = mixc(c, (0, 0, 0), 0.32)
        dx = (x - (GX0 + GX1) / 2) / ((GX1 - GX0) / 2)
        dy = (y - (GY0 + GY1) / 2) / ((GY1 - GY0) / 2)
        v = max(0.0, (dx * dx + dy * dy) - 1.0) * 0.5
        c = mixc(c, (0, 0, 0), round(min(v, 0.4) * 5) / 5)
        px(x, y, c)
# curved-glass reflection
for k, (L, a) in enumerate(((16, 0.30), (9, 0.20))):   # two diagonal glints, top-left
    for i in range(L):
        for w in range(2):
            x, y = GX0 + 8 + k * 5 + i - 0, GY0 + 7 + (L - i) + k * 0
            if inside_rr(x + w, y, GX0, GY0, GX1, GY1, 9):
                px(x + w, y, mixc(get(x + w, y), (255, 255, 255), a))
for i in range(10):                                 # soft rim light on the left edge
    px(GX0 + 1, GY0 + 16 + i, mixc(get(GX0 + 1, GY0 + 16 + i), (255, 255, 255), 0.18))

# control strip
rect(36, 205, 196, 231, '#343a46')
rect(36, 205, 196, 206, '#1a1d24')
rect(36, 230, 196, 231, '#4a5262')
for r in range(2):                                  # small buttons
    for k in range(6):
        x, y = 44 + k * 11, 210 + r * 9
        rect(x, y, x + 8, y + 5, '#12141a')
        rect(x + 1, y, x + 7, y + 4, '#8b93a3' if (k + r) % 3 else '#a3acbc')
        rect(x + 1, y, x + 7, y + 1, '#c9d0dc')
rect(118, 211, 121, 214, '#3ddc97')                 # LEDs
rect(118, 211, 119, 212, '#a8ffd6')
rect(126, 211, 129, 214, '#ff4d4d')
rect(118, 219, 140, 226, '#1f232b')                 # blank name plate
rect(119, 220, 139, 225, '#272c35')
for cx in (160, 182):                               # knobs
    disc(cx, 218, 7, '#14161b')
    disc(cx, 218, 6, '#596172')
    disc(cx - 1, 217, 4.5, '#7b869a')
    rect(cx, 212, cx + 1, 217, '#1a1d24')

# ------------------------------------------------------------------ CRT glow on the desk
for y in range(GY + 2, GY + 30):
    for x in range(34, 200):
        d = math.hypot((x - 116) / 82.0, (y - GY - 2) / 20.0)
        if d < 0.55:
            px(x, y, mixc(get(x, y), hx('#5b86d8'), 0.20))
        elif d < 1.0:
            px(x, y, mixc(get(x, y), hx('#5b86d8'), 0.10))

# ------------------------------------------------------------------ Jr. sitting on the monitor
JX, JY = 140, MY0 - 7 - 37
shadow(JX + 3, JX + 33, MY0 - 7, 1, 0.5)
for rows in JR_LAYERS:
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in JR_PAL:
                px(JX + x, JY + y, hx(JR_PAL[c]))

# ------------------------------------------------------------------ Pocket on its stand
PX0, PX1, PY0, PY1 = 250, 364, 156, 222
shadow(244, 376, 236, 5, 0.8)
rrect(244, 226, 372, 236, 3, '#2d323d')              # stand base
rect(246, 226, 370, 228, '#4a5262')
rect(246, 233, 370, 235, '#1c1f26')
rrect(256, 216, 358, 228, 2, '#3a4150')              # cradle lip
rect(256, 216, 358, 217, '#5c6578')
# body
rrect(PX0, PY0, PX1, PY1, 7, '#d6d9e0')
rect(PX0 + 6, PY0, PX1 - 6, PY0 + 1, '#f4f5f8')
rect(PX0 + 6, PY0 + 1, PX1 - 6, PY0 + 2, '#e6e8ee')
rect(PX0, PY0 + 6, PX0 + 1, PY1 - 6, '#eceef3')
rect(PX1 - 2, PY0 + 6, PX1, PY1 - 6, '#a9afbb')
rect(PX0 + 6, PY1 - 2, PX1 - 6, PY1, '#a9afbb')
rect(PX0 + 6, PY1 - 1, PX1 - 6, PY1, '#8b92a0')
# screen
rrect(278, 164, 334, 215, 4, '#0b0c10')
rect(281, 168, 331, 211, '#0b1730')
rect(281, 168, 331, 175, '#2f6bff')                  # Toolbox-like menu
rect(283, 170, 287, 173, '#ffffff')
rect(289, 171, 311, 172, '#cfe0ff')
for k, L in enumerate([34, 24, 40, 28, 36]):
    y = 179 + k * 6
    if k == 1:
        rect(282, y - 2, 330, y + 4, '#3a2a00')
        rect(282, y - 2, 284, y + 4, '#ffb300')
    rect(286, y, 286 + L, y + 2, '#ffb300' if k == 1 else '#8fa6d0')
rect(281, 168, 283, 211, '#10224a')
for i in range(6):                                  # glass glint
    px(283 + i, 168 + 12 - i * 2 if False else 169 + i // 2, (255, 255, 255))
rect(281, 205, 331, 211, '#0a1226')
rect(285, 207, 321, 208, '#34507f')
# d-pad
rect(256, 184, 273, 189, '#3b3f4a')
rect(262, 178, 267, 195, '#3b3f4a')
rect(256, 184, 273, 185, '#5a606d')
rect(262, 178, 267, 179, '#5a606d')
rect(263, 185, 266, 188, '#2a2d35')
# buttons
for (cx, cy) in ((348, 178), (339, 187), (357, 187), (348, 196)):
    disc(cx, cy, 4.2, '#8b92a0')
    disc(cx - 0.4, cy - 0.5, 3.4, '#c3c8d2')
    px(cx - 1, cy - 2, '#f3f4f7')
# select / start, LED
for x in (300, 310):
    rect(x, 218, x + 6, 220, '#8b92a0')
rect(256, 160, 259, 162, '#3ddc97')
rect(256, 160, 257, 161, '#a8ffd6')

# ------------------------------------------------------------------ Analogizer cartridge
ax0, ax1 = 276, 330
rrect(ax0 - 1, 128, ax1 + 1, 160, 2, '#0e0f12')
for y in range(129, 158):                            # front face, with the grain of the printed case
    for x in range(ax0, ax1):
        c = hx('#1b1d22')
        if (x + y * 3) % 7 == 0:
            c = hx('#22252c')
        elif (x * 5 + y) % 11 == 0:
            c = hx('#15171b')
        px(x, y, c)
rect(ax0, 129, ax0 + 2, 158, '#2c3038')              # left light edge
rect(ax1 - 3, 129, ax1, 158, '#121317')              # right shade
rect(ax0 + 6, 150, ax1 - 6, 151, '#101114')          # case seam
rect(ax0 - 2, 156, ax1 + 2, 159, '#07080a')          # slot opening
# top face (end face with the connectors, seen from above)
for y in range(118, 129):
    k = (y - 118) / 10.0
    inset = int(round(3 * (1 - k)))
    for x in range(ax0 + inset, ax1 - inset):
        c = hx('#2a2d34')
        if (x + y * 3) % 6 == 0:
            c = hx('#31353d')
        px(x, y, c)
rect(ax0 + 3, 118, ax1 - 3, 119, '#3b4049')
# VGA connector: metal shell, blue D-sub opening, two screws
rrect(281, 120, 307, 127, 1, '#c4cad4')
rect(282, 120, 306, 121, '#eef1f6')
rect(285, 121, 303, 126, '#2f55c9')
rect(286, 122, 302, 125, '#5b8cff')
for x in range(287, 302, 3):
    px(x, 123, '#17317a')
px(283, 123, '#6b7280'); px(305, 123, '#6b7280')
# USB-A (SNAC) connector
rect(311, 120, 325, 127, '#aab2c0')
rect(312, 121, 324, 126, '#1f5bff')
rect(313, 122, 323, 123, '#e8edf4')

# Analogizer mark (the rounded-apex "A" with the diagonal cut), pixelated, on the case front
from PIL import Image as _I, ImageDraw as _D
_poly = [(0, 883), (437, 278), (470, 238), (520, 211), (568, 205), (620, 211), (668, 238), (703, 280),
         (1059, 785), (1061, 883), (332, 883), (459, 710), (742, 708), (566, 437), (260, 883)]
_K = 8
_m = _I.new('L', (1062 * _K // 40, 700 * _K // 40), 0)         # ~ 212 x 140 supersampled mask
_sc = _K / 40
_D.Draw(_m).polygon([(x * _sc, (y - 205) * _sc) for x, y in _poly], fill=255)
LW, LH = 26, 17
_m = _m.resize((LW, LH), _I.BOX)
LX, LY = 290, 132
for yy in range(LH):
    for xx in range(LW):
        if _m.getpixel((xx, yy)) > 110:
            px(LX + xx, LY + yy, '#559fe3')
            if yy and _m.getpixel((xx, yy - 1)) <= 110:
                px(LX + xx, LY + yy, '#8cc4f5')                # light top edge

# ------------------------------------------------------------------ plugs and cables
# VGA plug (blue shell) standing on the connector
rrect(284, 108, 304, 120, 2, '#2c4fb8')
rect(285, 108, 303, 109, '#5b8cff')
rect(285, 109, 303, 110, '#3d66d6')
rect(286, 112, 302, 118, '#264396')
rect(281, 112, 284, 117, '#aeb6c4')                   # thumbscrews
rect(304, 112, 307, 117, '#aeb6c4')
rect(281, 112, 284, 113, '#eef1f6'); rect(304, 112, 307, 113, '#eef1f6')
rect(290, 104, 298, 109, '#171a20')                   # strain relief
rect(290, 104, 291, 109, '#2d323c')

# SNAC plug: USB-A plug body and cable looping to the right, down to the adapter
rect(313, 108, 323, 120, '#1f5bff')
rect(313, 108, 314, 120, '#6c9bff')
rect(313, 108, 323, 109, '#6c9bff')
rect(315, 100, 321, 108, '#171a20')
rect(315, 100, 316, 108, '#2d323c')
path = bez((318, 100), (318, 84), (392, 84), (390, 130), 80)
path += poly([(390, 130), (390, 236)])
path += bez((390, 236), (390, 256), (386, 262), (374, 262), 40)
cable(path)

# ------------------------------------------------------------------ SNAC adapter (USB-A to SNES port) + pad
shadow(344, 380, 266, 3, 0.8)
rrect(346, 250, 378, 268, 3, '#272b34')
rect(347, 250, 377, 251, '#4a5262')
rect(347, 251, 348, 267, '#3a4150')
rect(366, 255, 375, 261, '#07080b')                  # SNES-style connector window
for k in range(7):
    rect(367 + k, 256, 368 + k, 260, '#e0c060' if k % 2 == 0 else '#6a5a20')
rect(350, 255, 354, 258, '#ffb300')                  # LED
rect(350, 255, 351, 256, '#ffe08a')

# pad (SNES-style, generic)
CX0, CX1, CY0, CY1 = 232, 336, 252, 284
shadow(236, 336, CY1, 4, 0.75)
body = hx('#d3d5db')
for (x0, x1) in ((CX0, CX0 + 30), (CX1 - 30, CX1)):  # lobes
    rrect(x0, CY0, x1, CY1, 14, '#d3d5db')
rrect(CX0 + 14, CY0 + 3, CX1 - 14, CY1 - 3, 3, '#d3d5db')
for y in range(CY0, CY1):                            # shaded underside
    for x in range(CX0, CX1):
        if get(x, y) == body and y >= CY1 - 4:
            px(x, y, '#9aa0ac')
for x in range(CX0 + 8, CX1 - 8):
    px(x, CY0, '#eceef2')
rrect(CX0 + 38, CY0 + 8, CX1 - 38, CY1 - 7, 3, '#aeb3be')   # centre panel
rect(CX0 + 40, CY0 + 9, CX1 - 40, CY0 + 10, '#c5c9d1')
rect(CX0 + 44, CY1 - 14, CX0 + 51, CY1 - 12, '#5d6370')     # select / start
rect(CX0 + 55, CY1 - 14, CX0 + 62, CY1 - 12, '#5d6370')
rect(CX0 + 44, CY0 + 12, CX0 + 62, CY0 + 14, '#8a909c')
# d-pad
dx, dy = CX0 + 19, CY0 + 16
rect(dx - 8, dy - 3, dx + 9, dy + 4, '#3a3e48')
rect(dx - 3, dy - 8, dx + 4, dy + 9, '#3a3e48')
rect(dx - 8, dy - 3, dx + 9, dy - 2, '#5b616e')
rect(dx - 3, dy - 8, dx + 4, dy - 7, '#5b616e')
rect(dx - 2, dy - 2, dx + 3, dy + 3, '#2a2d35')
# face buttons
bx, by = CX1 - 20, CY0 + 16
for (ox, oy, col, hi) in ((0, -8, '#3f73e0', '#7aa2ff'), (0, 8, '#f0c030', '#ffe27a'),
                          (-8, 0, '#3fae5a', '#86e09c'), (8, 0, '#e0453e', '#ff8a82')):
    disc(bx + ox, by + oy, 4.2, '#1a1c22')
    disc(bx + ox, by + oy, 3.4, col)
    px(bx + ox - 1, by + oy - 2, hi)
# pad cable up to the adapter
cable(bez((CX1 - 18, CY0 + 1), (CX1 - 14, CY0 - 14), (344, 250), (348, 258), 40), r=1.3)

# ------------------------------------------------------------------ final: slight blue grading & save
out = Image.fromarray(img, 'RGB').resize((W * S, H * S), Image.NEAREST)
out.save(sys.argv[1] if len(sys.argv) > 1 else 'hero.png', optimize=False)
print('OK', out.size)
