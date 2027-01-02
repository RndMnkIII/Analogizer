# Modular Analogizer framework for openFPGA (Analogue Pocket)

**English** · [Español](README.es.md)

**Version 2.1.0** · [Changelog](CHANGELOG.md)

## At a glance

![Framework, cartridge port and Analogizer adapter](docs/img/overview-en.svg)

More diagrams: [video output](docs/img/video-output-en.svg) · [cartridge port](docs/img/cartridge-port-en.svg) ·
[SNAC lines](docs/img/snac-lines-en.svg)

## Configuration with Analogizer Toolbox

[Analogizer Toolbox](https://github.com/RndMnkIII/AnalogizerToolbox) is the Pocket core where the user picks the video
output and the SNAC controller. It saves `analogizer.bin`, and cores built with this framework read it at start-up.

![Analogizer Toolbox writes analogizer.bin and the core reads it at start-up](docs/img/toolbox-flow-en.svg)

The framework starts from the implementation of the Ikari Warriors core for Pocket. You describe your game in a TOML
file and the script generates the SystemVerilog module, the `.qip`, the `core_top` fragment and the APF JSON entries.
It needs Python 3.11 or later.

```sh
python3 tools/analogizer_gen.py examples/03_vertical_arcade.toml -o gen/my_core
```

**Status:** simulated with Verilator; **not yet built in Quartus or tested on hardware**.
Details in [docs/06](docs/06_architecture_and_status.md).

## What it includes

- **SNAC controllers:** DB15, NES, SNES, PC Engine and multitap (5), Master System, PSX (2, or 4 with multitap,
  digital/analog, GunCon), N64 (4), PS/2 keyboard and mouse.
- **Video:** RGBS, RGsB and YPbPr (240p, 480i, 480p), Y/C NTSC/PAL60, scandoubler, VGA 640x480
  and, as a separate bitstream, 800x600, 1024x768 and 720p.
- **90° rotation** CW/CCW from 480i up.
- **Lines, rotation and refresh rate** from `analogizer.bin`, with no options in the core menu. The core applies the rate.
- **Button map** for the SNAC controllers and **core profiles**.

## Documentation

1. [Integration into a core](docs/01_integration.md)
2. [Configuration: TOML, analogizer.bin and menu](docs/02_configuration.md)
3. [Video signals: progressive, interlaced, serration, NTSC/PAL, modes and rotation](docs/03_video.md)
4. [Y/C output](docs/04_yc.md)
5. [SNAC controllers](docs/05_snac.md)
6. [Architecture, verification and limits](docs/06_architecture_and_status.md)
7. [Licenses and sources](docs/07_licenses_and_sources.md)
8. [Button map and core profiles](docs/08_button_map_and_profiles.md)

License: GPL-3.0-or-later. Some files in `rtl/vendor/` have other terms; `dualshock_controller.v` is free for
non-commercial use only.
