# Architecture, verification and limits

**English** · [Español](es/06_arquitectura_y_estado.md)

## Structure

```
rtl/analogizer_top.sv               ties everything together (EN_* parameters)
rtl/config/                   analogizer.bin over the bridge
rtl/video/analogizer_mode_select    picks native / scandoubler / frame buffer
rtl/video/analogizer_framebuffer    dual PSRAM, rotation, 4 cached rows in M10K
rtl/video/analogizer_timing         output raster locked to the game
rtl/video/analogizer_video_out      RGBS, RGsB, YPbPr, Y/C, scandoubler and DAC
rtl/snac/                     controller hub, SMS and PSX multitap
rtl/vendor/                   third-party modules and modules from earlier cores
tools/                        generator, analogizer.bin maker and diagram scripts
sim/                          Verilator tests
```

Clock domains: `clk_74a` (bridge, controllers), `clk` (game, PSRAM, SNAC), `clk_vo` (DAC). In the CRT profile
`clk_vo` = `clk`.

DAC pins: `bank3 = {R[5:0], HS, VS}`, `bank2 = {B[0], BLANK_n, G[5:0]}`,
`bank1 = {SNAC OUT2, OUT1, clock, B[5:1]}`.

![Cartridge port signals](img/cartridge-port-en.svg)

## Verification

```sh
sim/lint.sh            # Verilator lint of the 4 examples
sim/run_video.py       # frame buffer pixel by pixel (examples 03 and 04)
sim/run_sync.sh        # 480i / 480p sync
sim/run_snac.sh        # SNES, SMS, PSX multitap
sim/run_map.sh         # button map and profiles
sim/run_file.sh        # analogizer.bin: lines, rotation and rate
sim/run_top.sh         # complete module of example 03
sim/run_top_hd.sh      # complete module of example 04 (HD profile)
```

| Checked in simulation | Result |
|---|---|
| 480i, 480p, VGA × no rotation, CW, CCW (288×216) | 0 wrong pixels |
| 720p (320×224), 800x600 (320×240), 1024x768 (320×224) × 3 rotations | 0 wrong pixels |
| 480i: 6 + 6 + 6 vertical pulses and 262.5 lines per field | correct |
| Complete module: mode changes, SNES pad, assignment, screen blanking | correct |
| SNES, SMS, PSX multitap with controller models | correct |
| Button map: 256 button combinations on 4 players, 11 tables; stick axes; profile with and without its own settings | correct |
| `analogizer.bin`: lines, rotation and rate, with the 112 examples of the format | correct |

**Not checked:**

- **It has not been built with Quartus**; resource usage and timing closure are unknown.
- **Nothing has been tested on hardware** (no CRT, Y/C adapter or controllers).
- `yc_out_legacy` and `ps2_keyboard` (VHDL) are replaced by stubs in simulation.
- No simulation of their own: DB15, NES, PC Engine, PSX 1-2 players, N64, PS/2 and GunCon. They reuse readers
  from earlier projects, but the logic connecting them to the pins is new here.
- The color of the YPbPr and Y/C outputs has not been measured.
- There is no complete Quartus demo core and no CI workflow.

Recommended order for the first test: example 01 with `test_pattern.sv` in RGBS → controllers → 480i →
rotation → YPbPr → Y/C → SVGA.

## Design limits

- Frame buffer: RGB565, one frame of delay, unfiltered scaling, takes both PSRAMs.
- With a low `sys_clock_hz` or very wide rows there is not enough bandwidth: the generator rejects it.
- No OSD on the analog output and no 50 Hz (288p/576i).
- The DAC works with 6 bits per channel.
