#!/usr/bin/env python3
"""Turn a photo of the Analogizer setup into the pixel-art picture used on the guide's home page.

    python3 photo2pixel.py PHOTO.jpg OUT.png [native_width]

The photo is not part of the repository.  Steps: remove the third-party names and the clutter
(radio on top of the monitor, brand lettering) with a fill / inpainting, flatten the textures,
reduce to the pixel grid, quantise to a small palette, add the CRT scanlines, put Analogizer Jr.
on top of the monitor and scale x3 with nearest-neighbour.
"""
import sys
import cv2
import numpy as np

PHOTO, OUT = sys.argv[1], sys.argv[2]
NW = int(sys.argv[3]) if len(sys.argv) > 3 else 300         # native width in pixels
SC = 3                                                       # output scale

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

src = cv2.imread(PHOTO)
assert src is not None, PHOTO
H, W = src.shape[:2]
img = src.copy()

# ---------------------------------------------------------------- 1. clean the photo (full size)
# 1a. the radio on top of the monitor -> plain wall; the monitor's top surface stays
yy, xx = np.mgrid[0:H, 0:W]
wall_l = np.median(src[100:160, 380:410].reshape(-1, 3), axis=0)
wall_r = np.median(src[180:200, 925:958].reshape(-1, 3), axis=0)
t = np.clip((xx - 405) / 555.0, 0, 1)[..., None]
wall = wall_l * (1 - t) + wall_r * t
vt = np.clip(yy / 170.0, 0, 1)[..., None]
wall = wall * (0.92 + 0.08 * vt)
radio = (xx >= 410) & (yy < 171)
img[radio] = wall[radio].astype(np.uint8)
m = np.zeros((H, W), np.uint8)
for (x0, y0, x1, y1) in ((498, 168, 534, 188), (804, 168, 848, 198)):      # the radio's feet
    m[y0:y1, x0:x1] = 255
# 1b. lettering that belongs to other brands (monitor, handheld, pad, second monitor)
for (x0, y0, x1, y1) in ((460, 210, 545, 248),      # monitor, top left
                         (852, 234, 958, 264),      # monitor, top right
                         (616, 566, 704, 596),      # monitor, under the screen
                         (22, 674, 106, 704),       # handheld bezel
                         (748, 978, 846, 998),      # pad
                         (118, 62, 182, 90)):       # second monitor, behind
    m[y0:y1, x0:x1] = 255
img = cv2.inpaint(img, m, 5, cv2.INPAINT_TELEA)

# ---------------------------------------------------------------- 2. flatten and reduce to the grid
flat = img
for _ in range(2):
    flat = cv2.bilateralFilter(flat, 9, 38, 7)
NH = int(round(NW * H / W))
small = cv2.resize(flat, (NW, NH), interpolation=cv2.INTER_AREA)
# a touch more colour and contrast, like a pixel-art palette would have
hsv = cv2.cvtColor(small, cv2.COLOR_BGR2HSV).astype(np.float32)
hsv[..., 1] = np.clip(hsv[..., 1] * 1.18, 0, 255)
hsv[..., 2] = np.clip((hsv[..., 2] - 128) * 1.10 + 128 + 4, 0, 255)
small = cv2.cvtColor(hsv.astype(np.uint8), cv2.COLOR_HSV2BGR)
blur = cv2.GaussianBlur(small, (0, 0), 0.8)
small = cv2.addWeighted(small, 1.6, blur, -0.6, 0)          # unsharp: keeps small details

# ---------------------------------------------------------------- 3. small palette (k-means in Lab)
K = 64
lab = cv2.cvtColor(small, cv2.COLOR_BGR2LAB).astype(np.float32)
wlab = lab.copy()
wlab[..., 1:] = (wlab[..., 1:] - 128) * 1.45 + 128          # weigh colour more than lightness,
crit = (cv2.TERM_CRITERIA_EPS + cv2.TERM_CRITERIA_MAX_ITER, 50, 0.4)   # so blue and purple stay apart
cv2.setRNGSeed(5)
_, lbl, cen = cv2.kmeans(wlab.reshape(-1, 3), K, None, crit, 3, cv2.KMEANS_PP_CENTERS)
lbl = lbl.reshape(NH, NW)
# remove isolated pixels: a pixel that no neighbour shares takes the most common neighbour colour
for _ in range(2):
    pad = np.pad(lbl, 1, mode='edge')
    nb = np.stack([pad[dy:dy + NH, dx:dx + NW] for dy in range(3) for dx in range(3) if (dy, dx) != (1, 1)])
    same = (nb == lbl[None]).sum(0)
    mode = np.apply_along_axis(lambda v: np.bincount(v).argmax(), 0, nb)
    dL = np.abs(cen[lbl, 0] - cen[mode, 0])                   # only isolated pixels with little contrast:
    lbl = np.where((same == 0) & (dL < 28), mode, lbl)         # thin text and small lights stay
cen_lab = cen.copy()
cen_lab[:, 1:] = (cen_lab[:, 1:] - 128) / 1.45 + 128
q = cen_lab[lbl].astype(np.uint8)
pix = cv2.cvtColor(q, cv2.COLOR_LAB2BGR)

# ---------------------------------------------------------------- 4. CRT scanlines on the glass
sx0, sx1, sy0, sy1 = (int(v * NW / W) for v in (506, 894, 274, 522))
for y in range(sy0, sy1):
    if (y - sy0) % 3 == 2:
        pix[y, sx0:sx1] = (pix[y, sx0:sx1] * 0.84).astype(np.uint8)

# ---------------------------------------------------------------- 5. Analogizer Jr. on the monitor
rgb = cv2.cvtColor(pix, cv2.COLOR_BGR2RGB)
FONT = {
    'A': ('0110', '1001', '1111', '1001', '1001'), 'N': ('1001', '1101', '1011', '1001', '1001'),
    'L': ('1000', '1000', '1000', '1000', '1111'), 'O': ('0110', '1001', '1001', '1001', '0110'),
    'G': ('0111', '1000', '1011', '1001', '0111'), 'I': ('1110', '0100', '0100', '0100', '1110'),
    'Z': ('1111', '0001', '0110', '1000', '1111'), 'E': ('1111', '1000', '1110', '1000', '1111'),
    'R': ('1110', '1001', '1110', '1010', '1001'),
}
# the case lettering is embossed yellow on yellow and the filter erases it: redraw it, with the
# same slight rise to the right as in the photo (the handheld is tilted)
tx, ty = int(86 * NW / W), int(409 * NW / W)
for k, ch in enumerate('ANALOGIZER'):
    for j, row in enumerate(FONT[ch]):
        for i, b in enumerate(row):
            if b == '1':
                x, y = tx + k * 5 + i, ty + j - int(k * 0.35)
                if 0 <= y + 1 < NH and 0 <= x < NW:
                    rgb[y + 1, x] = (255, 226, 120)
                    rgb[y, x] = (196, 134, 0)


def hx(s):
    return tuple(int(s[i:i + 2], 16) for i in (1, 3, 5))


JX = int(700 * NW / W) - 20
JY = int(183 * NW / W) - 37
for k in range(6):                                           # soft contact shadow
    for dx in range(30):
        x, y = JX + 5 + dx, JY + 37 + k // 3
        if 0 <= y < NH and 0 <= x < NW:
            rgb[y, x] = (rgb[y, x] * 0.8).astype(np.uint8)
for rows in JR_LAYERS:
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in JR_PAL and 0 <= JY + y < NH and 0 <= JX + x < NW:
                rgb[JY + y, JX + x] = hx(JR_PAL[c])

# gentle vignette so the eye stays on the equipment
vy, vx = np.mgrid[0:NH, 0:NW]
r = np.sqrt(((vx - NW / 2) / (NW / 2)) ** 2 + ((vy - NH * 0.55) / (NH * 0.62)) ** 2)
v = 1 - np.clip(r - 0.8, 0, 1) * 0.35
rgb = (rgb * (np.round(v * 8) / 8)[..., None]).astype(np.uint8)
out = cv2.resize(cv2.cvtColor(rgb, cv2.COLOR_RGB2BGR), (NW * SC, NH * SC), interpolation=cv2.INTER_NEAREST)
cv2.imwrite(OUT, out)
print('OK', out.shape[1], 'x', out.shape[0], 'native', NW, 'x', NH)
