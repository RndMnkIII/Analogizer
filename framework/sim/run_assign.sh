#!/bin/sh
# Player assignment values of analogizer.bin (module of example 03).
set -e
cd "$(dirname "$0")/.."
d=build/03_vertical_arcade
python3 tools/analogizer_gen.py examples/03_vertical_arcade.toml -o $d >/dev/null 2>&1
files=$(grep -o '"[^"]*"\]' "$d/analogizer.qip" | tr -d '"]' | grep -v 'vhd$\|sdc$\|yc_out' | sed "s|^|$d/|")
verilator --binary --timing -j 2 -O3 -Wno-fatal -Wno-WIDTH -Wno-BLKANDNBLK -Wno-TIMESCALEMOD -Wno-DECLFILENAME \
  -Wno-PROCASSWIRE -Wno-PINMISSING -DSTUB_YC --top-module tb -Mdir build/obj_assign \
  sim/tb_assign.sv sim/stubs.sv $files > build/obj_assign.log 2>&1 || { cat build/obj_assign.log; exit 1; }
build/obj_assign/Vtb
