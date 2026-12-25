#!/bin/sh
# Integration of the generated module (example 04, HD).
set -e
cd "$(dirname "$0")/.."
d=build/04_hd_720p
python3 tools/analogizer_gen.py examples/04_hd_720p.toml -o $d >/dev/null 2>&1
files=$(grep -o '"[^"]*"\]' "$d/analogizer.qip" | tr -d '"]' | grep -v 'vhd$\|sdc$\|yc_out' | sed "s|^|$d/|")
verilator --binary --timing -j 2 -O3 -Wno-fatal -Wno-WIDTH -Wno-BLKANDNBLK -Wno-TIMESCALEMOD -Wno-DECLFILENAME \
  -Wno-PROCASSWIRE -Wno-PINMISSING -DSTUB_YC --top-module tb -Mdir build/obj_hd \
  sim/tb_top_hd.sv sim/psram_model.sv sim/stubs.sv $files > build/obj_hd.log 2>&1 || { cat build/obj_hd.log; exit 1; }
build/obj_hd/Vtb
