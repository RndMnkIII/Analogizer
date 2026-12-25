#!/bin/sh
# Sincronismo de 480i y 480p con la tabla del ejemplo 03.
set -e
cd "$(dirname "$0")/.."
python3 tools/anlg_gen.py examples/03_arcade_vertical.toml -o build/03_arcade_vertical >/dev/null 2>&1
verilator --binary --timing -j 2 -Wno-fatal -Wno-WIDTH --top-module tb -Mdir build/obj_sync sim/tb_sync.sv \
  rtl/video/anlg_timing.sv build/03_arcade_vertical/analogizer_modes.sv > build/obj_sync.log 2>&1 || { cat build/obj_sync.log; exit 1; }
build/obj_sync/Vtb
