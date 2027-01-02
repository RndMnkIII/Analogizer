# Arquitectura, verificación y límites

[English](../06_architecture_and_status.md) · **Español**

## Estructura

```
rtl/analogizer_top.sv               une todo (parámetros EN_*)
rtl/config/                   analogizer.bin por el bridge
rtl/video/analogizer_mode_select    elige nativo / scandoubler / frame buffer
rtl/video/analogizer_framebuffer    PSRAM doble, giro, 4 filas de caché en M10K
rtl/video/analogizer_timing         raster de salida enganchado al juego
rtl/video/analogizer_video_out      RGBS, RGsB, YPbPr, Y/C, scandoubler y DAC
rtl/snac/                     concentrador de mandos, SMS y multitap PSX
rtl/vendor/                   módulos de terceros y de cores anteriores, sin modificar
tools/                        generador y creador de analogizer.bin
sim/                          pruebas con Verilator
```

Dominios de reloj: `clk_74a` (bridge, mandos), `clk` (juego, PSRAM, SNAC), `clk_vo` (DAC). En el perfil CRT
`clk_vo` = `clk`.

Pines del DAC: `bank3 = {R[5:0], HS, VS}`, `bank2 = {B[0], BLANK_n, G[5:0]}`,
`bank1 = {SNAC OUT2, OUT1, reloj, B[5:1]}`.

![Señales del puerto de cartuchos](../img/cartridge-port-es.svg)

## Verificación

```sh
sim/lint.sh            # Verilator lint de los 4 ejemplos
sim/run_video.py       # frame buffer píxel a píxel (ejemplos 03 y 04)
sim/run_sync.sh        # sincronismo 480i / 480p
sim/run_snac.sh        # SNES, SMS, multitap PSX
sim/run_map.sh         # mapeo de botones y perfiles
sim/run_file.sh        # analogizer.bin: líneas, giro y frecuencia
sim/run_top.sh         # módulo completo del ejemplo 03
sim/run_top_hd.sh      # módulo completo del ejemplo 04 (perfil HD)
```

| Comprobado en simulación | Resultado |
|---|---|
| 480i, 480p, VGA × sin giro, CW, CCW (288×216) | 0 píxeles erróneos |
| 720p (320×224), 800x600 (320×240), 1024x768 (320×224) × 3 giros | 0 píxeles erróneos |
| 480i: 6 + 6 + 6 pulsos verticales y 262,5 líneas por campo | correcto |
| Módulo completo: cambio de modos, mando SNES, asignación, apagado de pantalla | correcto |
| SNES, SMS, multitap PSX con modelos de mando | correcto |
| Mapeo: 256 combinaciones de botones en 4 jugadores, 11 tablas; ejes de los sticks; perfil con y sin ajustes propios | correcto |
| `analogizer.bin`: líneas, giro y frecuencia, con los 112 ejemplos del formato | correcto |

**No comprobado:**

- **No se ha compilado con Quartus** ni se conoce el uso de recursos o el cierre de tiempos.
- **Nada se ha probado en hardware** (ni CRT, ni adaptador Y/C, ni mandos).
- `yc_out_legacy` y `ps2_keyboard` (VHDL) se sustituyen por stubs en las simulaciones.
- Sin simulación propia: DB15, NES, PC Engine, PSX 1-2 jugadores, N64, PS/2 y GunCon. Reutilizan lectores de
  tus proyectos, pero la lógica de conexión a los pines es nueva aquí.
- El color de la salida YPbPr e Y/C no se ha medido.
- No hay un core de demostración Quartus completo ni flujo de CI.

Orden recomendado para la primera prueba: ejemplo 01 con `test_pattern.sv` en RGBS → mandos → 480i →
giro → YPbPr → Y/C → SVGA.

## Límites de diseño

- Frame buffer: RGB565, un cuadro de retardo, escalado sin filtro, ocupa las dos PSRAM.
- Con poco `sys_clock_hz` o filas muy anchas no llega el ancho de banda: el generador lo rechaza.
- Sin OSD en la salida analógica y sin 50 Hz (288p/576i).
- El DAC trabaja con 6 bits por canal.
