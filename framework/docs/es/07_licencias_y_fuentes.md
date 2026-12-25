# Licencias y fuentes

[English](../07_licenses_and_sources.md) · **Español**

El código nuevo es **GPL-3.0-or-later** (ver `LICENSE`). En `rtl/vendor/`:

| Fichero | Autor | Condiciones |
|---|---|---|
| `serlatch_gc.v`, `pcengine_*.v`, `ps2_mouse.sv`, `guncon_sio.sv`, `analogizer_psx.sv`, `analogizer_n64.sv`, `analogizer_guncon.sv`, `sync_fix.v`, `analogizer_synch.v`, `clock_divider_fract.v` | @RndMnkIII (y MiSTer) | tus repositorios; conserva sus cabeceras |
| `yc_out_legacy.sv` | Mike Simone | GPL-2.0-or-later |
| `scandoubler_2.v`, `hq2x.sv` | T. Harbaum, A. Melnikov, L. Strigeus | GPL |
| `scanlines_analogizer.v`, `vga_out_sw.v` | framework MiSTer | sin licencia en la cabecera |
| `dualshock_controller.v` | K. Degawa y otros | **freeware solo para uso no comercial**, incompatible en rigor con la GPL |
| `ps2_keyboard.vhd`, `debounce.vhd` | Digi-Key (Scott Larson) | "AS IS", sin licencia libre explícita |

Antes de publicar, revisa las dos últimas filas; quitando `psx` y `ps2` de `devices` esos ficheros no se
incluyen.

## Fuentes

- Web de Analogizer: <https://rndmnkiii.github.io/Analogizer/guide/video.html>
- Analogizer Toolbox y core Ikari Warriors Pocket: repositorios de @RndMnkIII
- Codificador Y/C: <https://github.com/MikeS11/MiSTerFPGA_YC_Encoder>
- Adaptador activo: <https://misteraddons.com/products/yc-active-encoder-board>
- Protocolo PSX y multitap (psx-spx): <https://kraptor.github.io/psx-docs/controllersandmemorycards>
