# Modular Analogizer framework for openFPGA (Analogue Pocket)

[Español](README.md)

Describe your game in a TOML file and the script generates the SystemVerilog module, the `.qip`, the `core_top`
fragment and the APF JSON entries. It needs Python 3.11 or later.

```sh
python3 tools/anlg_gen.py examples/03_arcade_vertical.toml -o gen/my_core
```

**Status:** simulated with Verilator; **not yet built in Quartus or tested on hardware**.

- **SNAC:** DB15, NES, SNES, PC Engine and multitap (5), Master System, PSX (2, or 4 with multitap,
  digital/analog, GunCon), N64 (4), PS/2 keyboard and mouse.
- **Video:** RGBS and RGsB (240p, 480i), YPbPr (240p, 480i, 480p), Y/C NTSC/PAL60, scandoubler, VGA 640x480
  and, as a separate bitstream, 800x600, 1024x768 and 720p.
- **90° rotation** CW/CCW from 480i up.

The detailed documentation is in Spanish: [integration](docs/01_integracion.md), [configuration](docs/02_configuracion.md),
[video signals](docs/03_video.md), [Y/C](docs/04_yc.md), [SNAC](docs/05_snac.md),
[architecture and limits](docs/06_arquitectura_y_estado.md), [licenses](docs/07_licencias_y_fuentes.md).

License: GPL-3.0-or-later. Some files in `rtl/vendor/` have other terms; `dualshock_controller.v` is free for
non-commercial use only.
