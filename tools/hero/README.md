# Hero image of the guide

`docs/guide/assets/img/hero-analogizer.png` is drawn from scratch, not from a photo: `render.c` models the
scene in 3D (Analogue Pocket on its stand with the Analogizer case, a professional CRT, a SNES-style pad with its
SNAC adapter, cables, cutting mat) and renders it with **one sample per pixel** onto a 480x384 grid, with five-tone
colour ramps per material, hard shadows and no anti-aliasing. `post.py` adds the outlines, the backdrop and the
Analogizer Jr. sprite (`jr_wave.json`, exported from the Toolbox sprite sheet) and scales it x3 without smoothing.

Run `sh tools/hero/build.sh` to rebuild it. The scene uses no third-party brand marks.
