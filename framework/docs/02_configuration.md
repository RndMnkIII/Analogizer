# Configuration

**English** · [Español](es/02_configuracion.md)

## The script

```sh
python3 tools/analogizer_gen.py <config.toml> -o <folder>     # Python 3.11 or later, no dependencies
```

It generates `analogizer.sv` (wrapper with your parameters), `analogizer_modes.sv` (timing table, if there is a
frame buffer), `analogizer.qip`, `analogizer.sdc`, `core_top_hook.sv`, `interact_variables.json`,
`data_slot.json` and `REPORT.md` (timings, picture size, PSRAM load and warnings). Do not edit the generated
files: change the TOML and generate again. Always read the warnings.

## TOML reference

```toml
[core]
name = "my_core"
sys_clock_hz = 53_600_000       # actual clk_sys of your PLL
# video_clock_hz = 74_250_000   # HD profile only

[game]
width = 320                     # active area (16..512)
height = 224
pixel_clock_hz = 6_700_000
refresh_hz = 59.94
aspect = "4:3"                  # of the raster as it leaves the board

[video]
modes = ["rgbs", "rgsb", "ypbpr", "yc", "scandoubler", "480i", "480p", "vga"]
rotation = true                 # requires 480i, 480p, vga or hd
overscan_percent = 0            # 0..20: shrinks the frame buffer picture
# hd = "720p"                   # "800x600" | "1024x768" | "720p", with modes = []
# colorburst = [44, 217, 261]   # only to tune the Y/C burst by hand

[snac]
devices = ["db15", "nes", "snes", "pce", "pce_multitap", "sms",
           "psx", "psx_multitap", "guncon", "n64", "ps2"]
n64_players = 4
n64_stick_dpad = false          # true: the N64 stick also drives the d-pad
# code_sms = 22                 # own codes, in case they clash with your core's
# code_psx_multitap = 23
# code_psx_multitap_analog = 24
# gun_x_org = 82                # GunCon origin (calibrate in game)
# gun_y_org = 21

[analogizer]
honor_enable = false            # true: the "enabled" bit of the file turns the port off
config_address = 0xF7
```

Only what you ask for is synthesized: dropping controllers and modes saves logic and memory.

## Included examples

| File | Case |
|---|---|
| `01_minimal_rgbs.toml` | RGBS/RGsB and serial controllers. No frame buffer. |
| `02_console_yc_scandoubler.toml` | 53.69 MHz console with Y/C and scandoubler. |
| `03_vertical_arcade.toml` | Vertical-monitor arcade: all CRT modes, VGA and rotation. |
| `04_hd_720p.toml` | HD profile with a second clock. |

## analogizer.bin

The recommended way to create it is [Analogizer Toolbox](https://github.com/RndMnkIII/AnalogizerToolbox), on the
Pocket itself.

![Analogizer Toolbox writes analogizer.bin and the core reads it at start-up](img/toolbox-flow-en.svg)

4 bytes, little endian, at `0xF7000000` (slot 10). It is the format of Analogizer Configurator and Analogizer
Toolbox.

| Bits | Field |
|---|---|
| 4:0 | SNAC type |
| 5 | Analogizer enabled |
| 9:6 | Assignment: 0 P1→P1, 1 P1→P2, 2 P1-P4 direct, 3 P1/P2 swapped |
| 13:10 | Video: 0 RGBS, 1 RGsB, 2 YPbPr, 3 Y/C NTSC, 4 Y/C PAL, 5-8 SVGA scandoubler (0/25/50/75 % scanlines), 9 HQ2x |
| 14 | Blank the Pocket screen |
| 15 | OSD (not used by the framework: it draws no OSD) |
| 18:16 | Region (not used by the framework) |

It can be created without the Configurator:

```sh
python3 tools/make_analogizer_bin.py --video yc-ntsc --snac snes --assign 2 -o analogizer.bin
```

With `honor_enable = false` (the default) bit 5 is ignored. If Analogizer is disabled in the Toolbox, the file
is all zeroes and the core outputs RGBS with no SNAC controller.

The Toolbox also offers a JVS option, which the framework does not support.

## Core menu

| Register | Option | Values |
|---|---|---|
| `F7000004` | Analog format | 0 native, 1 480i, 2 480p, 3 SVGA 640x480 (or the HD resolution) |
| `F7000008` | Analog rotate | 0 off, 1 90° CW, 2 90° CCW |
| `F700000C` | SNAC players | 0 as in the file, 1-4 = assignments 0-3 |
| `F7000010` | SNAC override | only with SMS or PSX multitap (codes the Configurator does not know) |

The output **type** (RGBS, YPbPr, Y/C…) comes from `analogizer.bin`; the **format** (240p, 480i…) from the menu:

| Type in the file | Native | 480i | 480p | SVGA | Rotated |
|---|---|---|---|---|---|
| RGBS, RGsB, Y/C | 240p | 480i | — | — | 480i |
| YPbPr | 240p | 480i | 480p | — | 480i or 480p |
| SVGA (5-9) | scandoubler | — | — | frame buffer | 640x480 frame buffer |

A bitstream that only has VGA (HD profile, or `modes = ["vga"]`) always outputs VGA, whatever the type in the
file.

An invalid combination falls back to native mode (or to the scandoubler). Until the frame buffer holds a
complete frame, the native signal is still shown.
