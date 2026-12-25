# Licenses and sources

**English** · [Español](es/07_licencias_y_fuentes.md)

The new code is **GPL-3.0-or-later** (see `LICENSE`). In `rtl/vendor/`:

| File | Author | Terms |
|---|---|---|
| `serlatch_gc.v`, `pcengine_*.v`, `ps2_mouse.sv`, `guncon_sio.sv`, `analogizer_psx.sv`, `analogizer_n64.sv`, `analogizer_guncon.sv`, `sync_fix.v`, `analogizer_synch.v`, `clock_divider_fract.v` | @RndMnkIII (and MiSTer) | author's repositories; keep their headers |
| `yc_out_legacy.sv` | Mike Simone | GPL-2.0-or-later |
| `scandoubler_2.v`, `hq2x.sv` | T. Harbaum, A. Melnikov, L. Strigeus | GPL |
| `scanlines_analogizer.v`, `vga_out_sw.v` | MiSTer framework | no license in the header |
| `dualshock_controller.v` | K. Degawa et al. | **freeware for non-commercial use only**, strictly incompatible with the GPL |
| `ps2_keyboard.vhd`, `debounce.vhd` | Digi-Key (Scott Larson) | "AS IS", no explicit free license |

Before publishing, review the last two rows; removing `psx` and `ps2` from `devices` leaves those files out.

## Sources

- Analogizer website: <https://rndmnkiii.github.io/Analogizer/guide/video.html>
- Analogizer Toolbox and Ikari Warriors Pocket core: @RndMnkIII's repositories
- Y/C encoder: <https://github.com/MikeS11/MiSTerFPGA_YC_Encoder>
- Active adapter: <https://misteraddons.com/products/yc-active-encoder-board>
- PSX and multitap protocol (psx-spx): <https://kraptor.github.io/psx-docs/controllersandmemorycards>
