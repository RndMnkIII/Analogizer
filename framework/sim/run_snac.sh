#!/bin/sh
# Test of the SNAC hub.
set -e
cd "$(dirname "$0")/.."
verilator --binary --timing -j 2 -Wno-fatal -Wno-BLKANDNBLK -Wno-WIDTH --top-module tb -Mdir build/obj_snac sim/tb_snac.sv \
  rtl/snac/analogizer_snac.sv rtl/snac/snac_psx_multitap.sv rtl/snac/snac_sms.sv rtl/common/analogizer_sync.sv \
  rtl/vendor/serlatch_gc.v rtl/vendor/clock_divider_fract.v > build/obj_snac.log 2>&1 || { cat build/obj_snac.log; exit 1; }
build/obj_snac/Vtb
