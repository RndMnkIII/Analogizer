#!/bin/sh
# Generates the examples and runs Verilator --lint-only on each configuration.
# ps2_keyboard (VHDL) and yc_out_legacy (array initialization Verilator does not
# accept) are replaced by stubs: only Quartus checks those two.
set -e
cd "$(dirname "$0")/.."
for cfg in examples/*.toml; do
    d=build/$(basename "$cfg" .toml)
    python3 tools/analogizer_gen.py "$cfg" -o "$d" 2>/dev/null >/dev/null
    files=$(grep -o '"[^"]*"\]' "$d/analogizer.qip" | tr -d '"]' | grep -v 'vhd$\|sdc$\|yc_out' | sed "s|^|$d/|")
    echo "lint $cfg"
    verilator --lint-only --timing -Wno-fatal -Wno-WIDTH -Wno-BLKANDNBLK -Wno-TIMESCALEMOD -Wno-DECLFILENAME -Wno-PROCASSWIRE -Wno-PINMISSING -DSTUB_YC \
        --top-module analogizer sim/stubs.sv $files > "$d/lint.log" 2>&1 || { cat "$d/lint.log"; exit 1; }
    # warnings in own code (not third-party)
    grep '^%Warning' "$d/lint.log" | grep -v '/vendor/' || true
done
