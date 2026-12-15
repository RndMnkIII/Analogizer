#!/bin/sh
# Rebuilds docs/guide/assets/img/hero-analogizer.png (pixel art rendered straight to a 480x384 grid, shown x3).
# Needs: gcc, python3 with numpy, opencv-python and pillow.   usage: sh tools/hero/build.sh
set -e
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
gcc -O3 -march=native -ffast-math -fopenmp -o "$work/render" "$here/render.c" -lm
(cd "$work" && ./render out.bin && python3 "$here/post.py" out.bin hero.png 3)
cp "$work/hero_x3.png" "$here/../../docs/guide/assets/img/hero-analogizer.png"
rm -rf "$work"
echo "ok"
