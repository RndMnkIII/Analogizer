#!/usr/bin/env python3
"""Post pass for render.c: silhouette outlines, backdrop, Jr. sprite, exact nearest-neighbour upscaling.
usage: post.py out.bin native.png 3   (reads anchor.txt written by render.c; writes native_x3.png)"""
import sys, json, os
import numpy as np
import cv2

src = sys.argv[1] if len(sys.argv) > 1 else "out.bin"
dst = sys.argv[2] if len(sys.argv) > 2 else "hero_native.png"
scale = int(sys.argv[3]) if len(sys.argv) > 3 else 1
HERE = os.path.dirname(os.path.abspath(__file__))

raw = open(src, "rb").read()
W, H = np.frombuffer(raw[:8], dtype=np.int32)
o = 8
rgb = np.frombuffer(raw, np.uint8, W * H * 3, o).reshape(H, W, 3).copy(); o += W * H * 3
grp = np.frombuffer(raw, np.uint8, W * H, o).reshape(H, W); o += W * H
mat = np.frombuffer(raw, np.uint8, W * H, o).reshape(H, W); o += W * H
emi = np.frombuffer(raw, np.uint8, W * H, o).reshape(H, W); o += W * H
dep = np.frombuffer(raw, np.float32, W * H, o).reshape(H, W); o += W * H * 4
nor = np.frombuffer(raw, np.float32, W * H * 3, o).reshape(H, W, 3)

hit = grp > 0

# --- backdrop: deep blue-violet gradient with a soft dithered vignette
yy, xx = np.mgrid[0:H, 0:W]
t = yy / (H - 1)
top = np.array([58, 48, 112], float); bot = np.array([24, 20, 58], float)
bg = (top[None, None, :] * (1 - t[..., None]) + bot[None, None, :] * t[..., None])
bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
band = np.floor(t * 6 + (bayer[yy % 4, xx % 4] - 0.5) * 0.9)
bg = (top[None, None, :] * (1 - band[..., None] / 6) + bot[None, None, :] * (band[..., None] / 6))
out = np.where(hit[..., None], rgb, bg.astype(np.uint8)).astype(np.uint8)

# --- outlines: silhouette (against background) and group/depth discontinuities
def shifted(a, dy, dx, fill):
    r = np.full_like(a, fill)
    ys, ye = max(dy, 0), H + min(dy, 0)
    xs, xe = max(dx, 0), W + min(dx, 0)
    r[ys:ye, xs:xe] = a[ys - dy:ye - dy, xs - dx:xe - dx]
    return r

edge_sil = np.zeros((H, W), bool)
edge_in = np.zeros((H, W), bool)
for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
    g2 = shifted(grp, dy, dx, 0)
    d2 = shifted(dep, dy, dx, 9999)
    edge_sil |= hit & (g2 == 0)
    near = hit & (g2 > 0) & ((g2 != grp) | (np.abs(d2 - dep) > 7.0)) & (dep < d2 - 0.0)
    edge_in |= near & (dep < d2)
# crease lines: strong normal change between neighbours of the same object (only for big angles)
crease = np.zeros((H, W), bool)
for dy, dx in ((0, 1), (1, 0)):
    n2 = shifted(nor, dy, dx, 0.0)
    dp = (nor * n2).sum(-1)
    c = hit & (shifted(grp, dy, dx, 0) == grp) & (dp < 0.35) & (np.abs(shifted(dep, dy, dx, 9999) - dep) < 6)
    crease |= c

# the outline colour is a very dark version of the pixel it surrounds
dark = (out.astype(float) * 0.30 + np.array([6, 6, 14]) * 0.7).astype(np.uint8)
ol = edge_in & (grp != 1) & (grp != 2)
out[edge_sil & (grp != 1)] = dark[edge_sil & (grp != 1)]
out[ol] = dark[ol]
# crease only on objects with a flat style (not mat/desk), subtle
cr = crease & (grp >= 3) & (grp != 9)
out[cr] = (out[cr].astype(float) * 0.62).astype(np.uint8)

# --- Jr. (billboard sprite) standing on top of the monitor, with a contact shadow
jr = json.load(open(os.path.join(HERE, "jr_wave.json")))
ax, ay = [float(v) for v in open("anchor.txt").read().split()]
ax, ay = int(round(ax)), int(round(ay))
SW, SH = jr["w"], jr["h"]
FOOT_COL, FOOT_ROW = 20, 34                      # sprite cell that touches the monitor
ox, oy = ax - FOOT_COL, ay - FOOT_ROW
# shadow: darker ellipse on whatever the monitor top is (only on monitor pixels)
for y in range(ay - 4, ay + 5):
    for x in range(ax - 17, ax + 18):
        if 0 <= y < H and 0 <= x < W and grp[y, x] == 3 and ((x - ax) / 17.0) ** 2 + ((y - ay) / 4.0) ** 2 <= 1.0:
            out[y, x] = (out[y, x].astype(float) * 0.55).astype(np.uint8)
pal = {k: tuple(int(v[i:i + 2], 16) for i in (1, 3, 5)) for k, v in jr["pal"].items()}
for rows in jr["layers"]:
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in pal and 0 <= oy + y < H and 0 <= ox + x < W:
                out[oy + y, ox + x] = pal[ch]

from PIL import Image
cv2.imwrite(dst, cv2.cvtColor(out, cv2.COLOR_RGB2BGR))
# 256-colour palette PNG (the picture has ~900 colours, almost all of them in the game screens): same look, ~40 KB
q = Image.fromarray(out).quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
q.resize((W * scale, H * scale), Image.NEAREST).save(dst.replace(".png", f"_x{scale}.png"))
print("saved", dst, out.shape)
