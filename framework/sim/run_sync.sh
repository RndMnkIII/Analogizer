#!/bin/sh
# 480i and 480p sync with the table of example 03.
set -e
cd "$(dirname "$0")/.."
python3 tools/analogizer_gen.py examples/03_vertical_arcade.toml -o build/03_vertical_arcade >/dev/null 2>&1
verilator --binary --timing -j 2 -Wno-fatal -Wno-WIDTH --top-module tb -Mdir build/obj_sync sim/tb_sync.sv \
  rtl/video/analogizer_timing.sv build/03_vertical_arcade/analogizer_modes.sv > build/obj_sync.log 2>&1 || { cat build/obj_sync.log; exit 1; }
build/obj_sync/Vtb
