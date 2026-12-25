#!/bin/sh
# Genera los ejemplos y pasa Verilator --lint-only a cada configuracion.
# ps2_keyboard (VHDL) y yc_out_legacy (inicializacion de array que Verilator no
# admite) se sustituyen por stubs: esos dos solo los comprueba Quartus.
set -e
cd "$(dirname "$0")/.."
for cfg in examples/*.toml; do
    d=build/$(basename "$cfg" .toml)
    python3 tools/anlg_gen.py "$cfg" -o "$d" 2>/dev/null >/dev/null
    files=$(grep -o '"[^"]*"\]' "$d/analogizer.qip" | tr -d '"]' | grep -v 'vhd$\|sdc$\|yc_out' | sed "s|^|$d/|")
    echo "lint $cfg"
    verilator --lint-only --timing -Wno-fatal -Wno-WIDTH -Wno-BLKANDNBLK -Wno-TIMESCALEMOD -Wno-DECLFILENAME -Wno-PROCASSWIRE -Wno-PINMISSING -DSTUB_YC \
        --top-module analogizer sim/stubs.sv $files > "$d/lint.log" 2>&1 || { cat "$d/lint.log"; exit 1; }
    # avisos en el codigo propio (no en el de terceros)
    grep '^%Warning' "$d/lint.log" | grep -v '/vendor/' || true
done
