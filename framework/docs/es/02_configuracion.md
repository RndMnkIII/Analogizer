# Configuración

[English](../02_configuration.md) · **Español**

## El script

```sh
python3 tools/analogizer_gen.py <config.toml> -o <carpeta>     # Python 3.11 o posterior, sin dependencias
```

Genera `analogizer.sv` (envoltorio con tus parámetros), `analogizer_modes.sv` (tabla de tiempos, si hay
frame buffer), `analogizer.qip`, `analogizer.sdc`, `core_top_hook.sv`, `interact_variables.json`,
`data_slots.json` y `REPORT.md` (tiempos, tamaño de imagen, carga de PSRAM y avisos). No edites los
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
button_map = true               # mapeo de botones (ver 08_mapeo_y_perfiles.md)
n64_stick_dpad = false          # true: el stick de N64 también mueve la cruceta
# code_sms = 22                 # códigos propios, por si chocan con los de tu core
# code_psx_multitap = 23
# code_psx_multitap_analog = 24
# gun_x_org = 82                # origen de la GunCon (calibrado en el juego)
# gun_y_org = 21

[analogizer]
honor_enable = false            # true: el bit "activado" del fichero apaga el puerto
config_address = 0xF7
profile = "mi_core"             # perfil propio: core_mi_core.bin
menu = false                    # true: el menú del core también ofrece formato y giro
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
| 9:6 | Asignación de puertos SNAC a jugadores, 0-5 ([tabla](05_snac.md)) |
| 13:10 | Vídeo: 0 RGBS, 1 RGsB, 2 YPbPr, 3 Y/C NTSC, 4 Y/C PAL, 5-8 SVGA scandoubler (0/25/50/75 % scanlines), 9 HQ2x |
| 14 | Apagar pantalla de la Pocket |
| 15 | OSD (el framework no lo usa: no dibuja OSD) |
| 18:16 | Región (no la usa el framework) |
| 21:20 | Líneas: 0 nativas, 1 480i, 2 480p |
| 23:22 | Giro: 0 ninguno, 1 90° CW, 2 90° CCW |
| 25:24 | Frecuencia de refresco: 0 Auto, 1 original, 2 estándar (59,94 Hz) |

El valor 3 de los tres últimos se lee como 0. Un archivo anterior a ellos los tiene a 0 y funciona igual que siempre.
El archivo mide **4 bytes y no debe crecer**: hay cores publicados que tomarían otra parte del archivo por la
configuración, o que lo rechazan si mide otra cosa.

Se puede crear sin el Configurator:

```sh
python3 tools/make_analogizer_bin.py --video yc-ntsc --snac snes --assign 2 -o analogizer.bin
python3 tools/make_analogizer_bin.py --video ypbpr --lines 480i --rotation cw -o analogizer.bin
```

Con `honor_enable = false` (valor por defecto) el bit 5 no se mira. Si en la Toolbox se desactiva Analogizer,
el fichero queda a cero y el core sale en RGBS sin mando SNAC.

La Toolbox ofrece también la opción JVS, que el framework no soporta.

## Líneas y giro

Los elige el usuario en Analogizer Toolbox y el core los obedece, sin opciones en su menú:

| Salida en el fichero | Nativas | 480i | 480p | Giro |
|---|---|---|---|---|
| RGBS, RGsB, YPbPr | 240p | 480i | 480p (31 kHz) | con 480i o 480p |
| Y/C | 240p | no se aplica | no se aplica | no se aplica |
| Scandoubler (5-9) | 31 kHz | no se aplica | no se aplica | no se aplica |

Si el bitstream no incluye el modo pedido, sale el nativo sin giro. 480p son 31 kHz: puede dañar un CRT que solo
admita 15 kHz.

## Frecuencia de refresco

El módulo resuelve la regla del formato y saca `refresh_std` (dominio `clk_74a`): a 1, el usuario quiere 59,94 Hz.

| | Nativas | 480i o 480p |
|---|---|---|
| Auto, RGBS y RGsB | original | estándar |
| Auto, YPbPr | estándar | estándar |
| Auto, Y/C y scandoubler | original | — |
| Original / Estándar | lo que diga | lo que diga |

**El framework no cambia la frecuencia:** su salida va enganchada al juego. Es el core quien debe cambiar el reloj de
vídeo o el máster. Captura `refresh_std` al arrancar, cuando la APF termine de cargar los slots y con el juego en reset, y
elige con ella el ajuste del PLL. Está en `clk_74a` porque `clk` es justo el reloj que cambia.

Si `refresh_hz` no está entre 57 y menos de 62 Hz, `refresh_std` vale siempre 0. Si no la conectas, el juego va a su
frecuencia original: dilo en la documentación del core.

## Menú del core (opcional)

Con `menu = true` se generan además estas opciones. Hace falta para VGA 640x480, que no tiene código en el fichero, y para
480i o giro con Y/C.

| Registro | Opción | Valores |
|---|---|---|
| `F7000004` | Analog format | 0 lo del fichero, 1 480i, 2 480p, 3 SVGA 640x480 (o la resolución HD) |
| `F7000008` | Analog rotate | 0 lo del fichero, 1 90° CW, 2 90° CCW |
| `F7000010` | SNAC override | solo si hay SMS o multitap PSX (códigos que el Configurator no conoce); no depende de `menu` |

Si una de las dos primeras no es 0, el menú sustituye al fichero en **las dos**:

| Tipo en el fichero | 480i | 480p | SVGA | Con giro |
|---|---|---|---|---|
| RGBS, RGsB, Y/C | 480i | — | — | 480i |
| YPbPr | 480i | 480p | — | 480i o 480p |
| SVGA (5-9) | — | — | frame buffer | frame buffer 640x480 |

Un bitstream que solo tiene VGA (perfil HD, o `modes = ["vga"]`) sale siempre como VGA, sea cual sea el tipo del fichero.
En el perfil HD el giro sigue en el menú.

Una combinación no válida cae al modo nativo (o al scandoubler). Mientras el frame buffer no tiene un cuadro completo se
sigue mostrando la señal nativa.
