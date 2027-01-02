#!/bin/sh
# analogizer.bin: lines, rotation and refresh rate against the published vectors.
set -e
cd "$(dirname "$0")/.."
mkdir -p build
python3 - <<'PY'
import json
v = json.load(open("sim/data/analogizer-bin-vectors.json"))["vectors"]
with open("build/vectors.txt", "w") as f:
    for x in v:
        o = x["out"] or {"lines": 0, "turn": 0, "rate": "original"}
        f.write(f"{x['bytes'].replace(' ', '')} {o['lines']} {o['turn']} {int(o['rate'] == 'standard')}\n")
PY
verilator --binary --timing -j 2 -Wno-fatal -Wno-WIDTH --top-module tb -Mdir build/obj_file sim/tb_file.sv \
  rtl/config/analogizer_config.sv rtl/config/analogizer_file_video.sv rtl/common/analogizer_sync.sv \
  > build/obj_file.log 2>&1 || { cat build/obj_file.log; exit 1; }
build/obj_file/Vtb
