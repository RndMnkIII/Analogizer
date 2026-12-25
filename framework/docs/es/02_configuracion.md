# Configuración

[English](../02_configuration.md) · **Español**

## El script

```sh
python3 tools/analogizer_gen.py <config.toml> -o <carpeta>     # Python 3.11 o posterior, sin dependencias
```

Genera `analogizer.sv` (envoltorio con tus parámetros), `analogizer_modes.sv` (tabla de tiempos, si hay
frame buffer), `analogizer.qip`, `analogizer.sdc`, `core_top_hook.sv`, `interact_variables.json`,
`data_slot.json` y `REPORT.md` (tiempos, tamaño de imagen, carga de PSRAM y avisos). No edites los
generados: cambia el TOML y regenera. Lee siempre los avisos.

## Referencia del TOML

```toml
[core]
name = "mi_core"
sys_clock_hz = 53_600_000       # clk_sys real de tu PLL
# video_clock_hz = 74_250_000   # solo perfil HD

[game]
width = 320                     # zona activa (16..512)
height = 224
pixel_clock_hz = 6_700_000
refresh_hz = 59.94
aspect = "4:3"                  # del raster tal cual sale de la placa

[video]
modes = ["rgbs", "rgsb", "ypbpr", "yc", "scandoubler", "480i", "480p", "vga"]
rotation = true                 # exige 480i, 480p, vga o hd
overscan_percent = 0            # 0..20: encoge la imagen del frame buffer
# hd = "720p"                   # "800x600" | "1024x768" | "720p", con modes = []
# colorburst = [44, 217, 261]   # solo si quieres ajustar el burst Y/C a mano

[snac]
devices = ["db15", "nes", "snes", "pce", "pce_multitap", "sms",
           "psx", "psx_multitap", "guncon", "n64", "ps2"]
n64_players = 4
n64_stick_dpad = false          # true: el stick de N64 también mueve la cruceta
# code_sms = 22                 # códigos propios, por si chocan con los de tu core
# code_psx_multitap = 23
# code_psx_multitap_analog = 24
# gun_x_org = 82                # origen de la GunCon (calibrado en el juego)
# gun_y_org = 21

[analogizer]
honor_enable = false            # true: el bit "activado" del fichero apaga el puerto
config_address = 0xF7
```

Solo se sintetiza lo que pides: quitar mandos y modos ahorra lógica y memoria.

## Ejemplos incluidos

| Fichero | Caso |
|---|---|
| `01_minimal_rgbs.toml` | RGBS/RGsB y mandos serie. Sin frame buffer. |
| `02_console_yc_scandoubler.toml` | Consola de 53,69 MHz con Y/C y scandoubler. |
| `03_vertical_arcade.toml` | Arcade de monitor vertical: todos los modos CRT, VGA y giro. |
| `04_hd_720p.toml` | Perfil HD con segundo reloj. |

## analogizer.bin

La forma recomendada de crearlo es [Analogizer Toolbox](https://github.com/RndMnkIII/AnalogizerToolbox), desde la propia Pocket.

![Analogizer Toolbox escribe analogizer.bin y el core lo lee al arrancar](../img/toolbox-flow-es.svg)

4 bytes en little endian en `0xF7000000` (slot 10). Es el formato del Analogizer Configurator y de
Analogizer Toolbox.

| Bits | Campo |
|---|---|
| 4:0 | Tipo SNAC |
| 5 | Analogizer activado |
| 9:6 | Asignación: 0 P1→P1, 1 P1→P2, 2 P1-P4 directos, 3 P1/P2 cruzados |
| 13:10 | Vídeo: 0 RGBS, 1 RGsB, 2 YPbPr, 3 Y/C NTSC, 4 Y/C PAL, 5-8 SVGA scandoubler (0/25/50/75 % scanlines), 9 HQ2x |
| 14 | Apagar pantalla de la Pocket |
| 15 | OSD (el framework no lo usa: no dibuja OSD) |
| 18:16 | Región (no la usa el framework) |

Se puede crear sin el Configurator:

```sh
python3 tools/make_analogizer_bin.py --video yc-ntsc --snac snes --assign 2 -o analogizer.bin
```

Con `honor_enable = false` (valor por defecto) el bit 5 no se mira. Si en la Toolbox se desactiva Analogizer,
el fichero queda a cero y el core sale en RGBS sin mando SNAC.

La Toolbox ofrece también la opción JVS, que el framework no soporta.

## Menú del core

| Registro | Opción | Valores |
|---|---|---|
| `F7000004` | Analog format | 0 nativo, 1 480i, 2 480p, 3 SVGA 640x480 (o la resolución HD) |
| `F7000008` | Analog rotate | 0 no, 1 90° CW, 2 90° CCW |
| `F700000C` | SNAC players | 0 según fichero, 1-4 = asignaciones 0-3 |
| `F7000010` | SNAC override | solo si hay SMS o multitap PSX (códigos que el Configurator no conoce) |

El **tipo** de salida (RGBS, YPbPr, Y/C…) sale de `analogizer.bin`; el **formato** (240p, 480i…) del menú:

| Tipo en el fichero | Nativo | 480i | 480p | SVGA | Con giro |
|---|---|---|---|---|---|
| RGBS, RGsB, Y/C | 240p | 480i | — | — | 480i |
| YPbPr | 240p | 480i | 480p | — | 480i o 480p |
| SVGA (5-9) | scandoubler | — | — | frame buffer | frame buffer 640x480 |

Un bitstream que solo tiene VGA (perfil HD, o `modes = ["vga"]`) sale siempre como VGA, sea cual sea el
tipo del fichero.

Una combinación no válida cae al modo nativo (o al scandoubler). Mientras el frame buffer no tiene un
cuadro completo se sigue mostrando la señal nativa.
