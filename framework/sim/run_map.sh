#!/bin/sh
# analogizer_map.bin and core_<name>.bin: buttons, sticks and profile, in the complete module of example 03.
set -e
cd "$(dirname "$0")/.."
d=build/03_vertical_arcade
python3 tools/analogizer_gen.py examples/03_vertical_arcade.toml -o $d >/dev/null 2>&1
m="python3 tools/make_analogizer_map.py"
$m --map snes a=b x=l1 r2=y --map n64 x=y l2=r2 --axes n64 lx --axes psx-fast none -o build/map_common.bin >/dev/null
python3 tools/make_analogizer_bin.py --video ypbpr --lines 480i --snac n64 --assign 5 -o build/prof_cfg.bin >/dev/null
$m --profile "Salon N64" --map snes a=y b=x x=b y=a l1=r1 --map psx-analog-fast --axes psx-analog-fast rx ry -o build/map_core.bin >/dev/null
$m --from build/map_core.bin --settings build/prof_cfg.bin -o build/prof.bin
python3 - <<'PY'
import itertools, struct, sys
sys.path.insert(0, "tools")
from make_analogizer_map import one_to_one
# the rule for skipped buttons gives a one-to-one map whatever is chosen, and respects what is chosen
n = 0
for k in range(4):
    for dst in itertools.combinations(range(8), k):
        for src in itertools.permutations(range(8), k):
            c = dict(zip(dst, src)); o = one_to_one(c); n += 1
            assert sorted(o) == list(range(8)) and all(o[d] == s for d, s in c.items()), (c, o)
print(f"  ok  one to one: {n} ways of choosing up to 3 buttons")
c = bytearray(open("build/map_common.bin", "rb").read())
struct.pack_into("<I", c, 4 * 0x13, 0xFEDCBA98)          # reserved values
open("build/map_common.hex", "w").write("\n".join(f"{b:02x}" for b in c) + "\n")
# files of the future: another major version; and a newer minor one, longer and with every reserved byte in use
orig = open("build/map_common.bin", "rb").read()
b = bytearray(orig); b[0xFE] = 2
open("build/map_major2.bin", "wb").write(b)
def future(src):
    b = bytearray(src) + bytes([0xA5] * 256)
    b[0xFF] = 9
    for i in [*range(0x84, 0xA0), *range(0xB8, 0xC0), *range(0xE0, 0xFC)]:
        b[i] = 0xFF
    return b
open("build/map_future.bin", "wb").write(future(orig))
open("build/prof_future.bin", "wb").write(future(bytes(128) + bytes(124) + orig[0xFC:]))
for f in ("map_core", "prof", "map_major2", "map_future", "prof_future"):
    open(f"build/{f}.hex", "w").write("\n".join(f"{b:02x}" for b in open(f"build/{f}.bin", "rb").read()) + "\n")
PY
if $m --map snes a=b x=b -o build/no.bin 2>build/no.txt; then echo "a repeated button must be refused"; exit 1; fi
echo "  ok  refused: $(cat build/no.txt)"
files=$(grep -o '"[^"]*"\]' "$d/analogizer.qip" | tr -d '"]' | grep -v 'vhd$\|sdc$\|yc_out' | sed "s|^|$d/|")
verilator --binary --timing -j 2 -O3 -Wno-fatal -Wno-WIDTH -Wno-BLKANDNBLK -Wno-TIMESCALEMOD -Wno-DECLFILENAME \
  -Wno-PROCASSWIRE -Wno-PINMISSING -DSTUB_YC --top-module tb -Mdir build/obj_map \
  sim/tb_map.sv sim/stubs.sv $files > build/obj_map.log 2>&1 || { cat build/obj_map.log; exit 1; }
build/obj_map/Vtb
