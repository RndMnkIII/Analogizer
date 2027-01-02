# Configuration

**English** · [Español](es/02_configuracion.md)

## The script

```sh
python3 tools/analogizer_gen.py <config.toml> -o <folder>     # Python 3.11 or later, no dependencies
```

It generates `analogizer.sv` (wrapper with your parameters), `analogizer_modes.sv` (timing table, if there is a
frame buffer), `analogizer.qip`, `analogizer.sdc`, `core_top_hook.sv`, `interact_variables.json`,
`data_slots.json` and `REPORT.md` (timings, picture size, PSRAM load and warnings). Do not edit the generated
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
button_map = true               # button map (see 08_button_map_and_profiles.md)
n64_stick_dpad = false          # true: the N64 stick also drives the d-pad
# code_sms = 22                 # own codes, in case they clash with your core's
# code_psx_multitap = 23
# code_psx_multitap_analog = 24
# gun_x_org = 82                # GunCon origin (calibrate in game)
# gun_y_org = 21

[analogizer]
honor_enable = false            # true: the "enabled" bit of the file turns the port off
config_address = 0xF7
profile = "my_core"             # its own profile: core_my_core.bin
menu = false                    # true: the core menu also offers format and rotation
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
| 9:6 | SNAC port to player assignment, 0-5 ([table](05_snac.md)) |
| 13:10 | Video: 0 RGBS, 1 RGsB, 2 YPbPr, 3 Y/C NTSC, 4 Y/C PAL, 5-8 SVGA scandoubler (0/25/50/75 % scanlines), 9 HQ2x |
| 14 | Blank the Pocket screen |
| 15 | OSD (not used by the framework: it draws no OSD) |
| 18:16 | Region (not used by the framework) |
| 21:20 | Lines: 0 native, 1 480i, 2 480p |
| 23:22 | Rotation: 0 none, 1 90° CW, 2 90° CCW |
| 25:24 | Refresh rate: 0 Auto, 1 original, 2 standard (59.94 Hz) |

The value 3 of the last three reads as 0. A file older than them has them at 0 and works as it always did.
The file is **4 bytes long and must not grow**: some published cores would take another part of it for the settings, or
reject it if its size is different.

It can be created without the Configurator:

```sh
python3 tools/make_analogizer_bin.py --video yc-ntsc --snac snes --assign 2 -o analogizer.bin
python3 tools/make_analogizer_bin.py --video ypbpr --lines 480i --rotation cw -o analogizer.bin
```

With `honor_enable = false` (the default) bit 5 is ignored. If Analogizer is disabled in the Toolbox, the file
is all zeroes and the core outputs RGBS with no SNAC controller.

The Toolbox also offers a JVS option, which the framework does not support.

## Lines and rotation

The user chooses them in Analogizer Toolbox and the core obeys, with no options in its menu:

| Output in the file | Native | 480i | 480p | Rotation |
|---|---|---|---|---|
| RGBS, RGsB, YPbPr | 240p | 480i | 480p (31 kHz) | with 480i or 480p |
| Y/C | 240p | does not apply | does not apply | does not apply |
| Scandoubler (5-9) | 31 kHz | does not apply | does not apply | does not apply |

If the bitstream does not include the requested mode, the output is native with no rotation. 480p is 31 kHz: it can damage
a CRT that only takes 15 kHz.

## Refresh rate

The module works out the rule of the format and outputs `refresh_std` (`clk_74a` domain): at 1, the user wants 59.94 Hz.

| | Native | 480i or 480p |
|---|---|---|
| Auto, RGBS and RGsB | original | standard |
| Auto, YPbPr | standard | standard |
| Auto, Y/C and scandoubler | original | — |
| Original / Standard | as chosen | as chosen |

**The framework does not change the rate:** its output is locked to the game. The core has to change its video or master
clock. Latch `refresh_std` at start-up, once the APF has loaded the slots and with the game in reset, and choose the PLL
setting with it. It is in `clk_74a` because `clk` is the very clock that changes.

If `refresh_hz` is not from 57 to below 62 Hz, `refresh_std` is always 0. If you leave it unconnected, the game runs at its
original rate: say so in the documentation of the core.

## Core menu (optional)

With `menu = true` these options are generated too. It is needed for VGA 640x480, which has no code in the file, and for
480i or rotation with Y/C.

| Register | Option | Values |
|---|---|---|
| `F7000004` | Analog format | 0 as the file, 1 480i, 2 480p, 3 SVGA 640x480 (or the HD resolution) |
| `F7000008` | Analog rotate | 0 as the file, 1 90° CW, 2 90° CCW |
| `F7000010` | SNAC override | only with SMS or PSX multitap (codes the Configurator does not know); independent of `menu` |

If either of the first two is not 0, the menu replaces the file in **both**:

| Type in the file | 480i | 480p | SVGA | Rotated |
|---|---|---|---|---|
| RGBS, RGsB, Y/C | 480i | — | — | 480i |
| YPbPr | 480i | 480p | — | 480i or 480p |
| SVGA (5-9) | — | — | frame buffer | 640x480 frame buffer |

A bitstream that only has VGA (HD profile, or `modes = ["vga"]`) always outputs VGA, whatever the type in the file. In the
HD profile rotation stays in the menu.

An invalid combination falls back to native mode (or to the scandoubler). Until the frame buffer holds a complete frame,
the native signal is still shown.
