#!/bin/sh
# analogizer_map.bin and core_<name>.bin: button map and profile in the complete module of example 03.
set -e
cd "$(dirname "$0")/.."
d=build/03_vertical_arcade
python3 tools/analogizer_gen.py examples/03_vertical_arcade.toml -o $d >/dev/null 2>&1
python3 tools/make_analogizer_map.py --map snes a=b b=a x=l1 y=l1 r2=none --map n64 x=y y=x l2=r2 r2=l2 -o build/map_common.bin >/dev/null
python3 tools/make_analogizer_bin.py --video ypbpr --lines 480i --snac n64 --assign 5 -o build/prof_cfg.bin >/dev/null
python3 tools/make_analogizer_map.py --profile "Salon N64" --map snes a=y b=x x=b y=a l1=r1 r1=l1 --map psx-analog-fast -o build/map_core.bin >/dev/null
python3 tools/make_analogizer_map.py --from build/map_core.bin --profile "Salon N64" --settings build/prof_cfg.bin -o build/prof.bin
python3 - <<'PY'
import struct
c = bytearray(open("build/map_common.bin", "rb").read())
struct.pack_into("<I", c, 4 * 0x13, 0xFEDCBA98)          # a reserved value in seven fields, none in A
open("build/map_common.hex", "w").write("\n".join(f"{b:02x}" for b in c) + "\n")
open("build/map_core.hex", "w").write("\n".join(f"{b:02x}" for b in open("build/map_core.bin", "rb").read()) + "\n")
open("build/prof.hex", "w").write("\n".join(f"{b:02x}" for b in open("build/prof.bin", "rb").read()) + "\n")
PY
files=$(grep -o '"[^"]*"\]' "$d/analogizer.qip" | tr -d '"]' | grep -v 'vhd$\|sdc$\|yc_out' | sed "s|^|$d/|")
verilator --binary --timing -j 2 -O3 -Wno-fatal -Wno-WIDTH -Wno-BLKANDNBLK -Wno-TIMESCALEMOD -Wno-DECLFILENAME \
  -Wno-PROCASSWIRE -Wno-PINMISSING -DSTUB_YC --top-module tb -Mdir build/obj_map \
  sim/tb_map.sv sim/stubs.sv $files > build/obj_map.log 2>&1 || { cat build/obj_map.log; exit 1; }
build/obj_map/Vtb
