# Integración en un core

[English](../01_integration.md) · **Español**

## Requisitos del core

| Señal | Requisito |
|---|---|
| `clk` (`clk_sys`) | Reloj del juego. Es también el reloj del DAC en el perfil CRT, así que conviene ≥ 42 MHz (Y/C y scandoubler lo agradecen; el generador avisa). |
| `ce_pix` | Pulso o nivel cuyo flanco de subida marca cada píxel. Al menos 4 ciclos de `clk` por píxel con scandoubler. |
| `r,g,b` | 8 bits por canal. El DAC del Analogizer usa los 6 altos. |
| `hs`, `vs` | Cualquier polaridad. En 240p nativo salen tal cual: usa HS ≈ 4,7 µs y VS ≈ 3 líneas, a ~15,7 kHz. |
| `hblank`, `vblank` | Activos a nivel alto. |
| PSRAM | Libre si usas 480i/480p/VGA/HD o giro: el frame buffer ocupa las **dos** PSRAM (`cram0` y `cram1`). |
| Puerto de cartucho | Libre. El framework lo gobierna entero. |

Si tu core ya usa una PSRAM, deja en `modes` solo los caminos nativos (`rgbs`, `rgsb`, `ypbpr`, `yc`,
`scandoubler`): no se sintetiza el frame buffer y puedes dejar sin conectar los puertos `cram*`
(pero entonces no quites tus asignaciones de PSRAM en `core_top`).

## Pasos

1. Copia la carpeta del framework dentro de tu proyecto, por ejemplo en `src/fpga/framework/`.
2. Copia un ejemplo de `examples/` y ajústalo (ver [02_configuracion.md](02_configuracion.md)).
3. Genera:
   ```sh
   python3 tools/analogizer_gen.py mi_core.toml -o gen/mi_core
   ```
4. En el `.qsf`:
   ```tcl
   set_global_assignment -name QIP_FILE framework/gen/mi_core/analogizer.qip
   ```
   El `.qip` usa rutas relativas a sí mismo; incluye solo los ficheros que tu configuración necesita y
   el `analogizer.sdc`. Si mueves la carpeta de salida respecto a `rtl/`, vuelve a generar.
5. Pega `gen/mi_core/core_top_hook.sv` en `core_top.sv` y sigue sus notas:
   - Quita de `core_top` las asignaciones de la plantilla a `cart_tran_*`, `cart_pin30_pwroff_reset` y,
     si hay frame buffer, a `cram0_*` / `cram1_*`.
   - Añade `32'hF7xxxxxx: bridge_rd_data <= analogizer_rd_data;` al multiplexor de lectura del bridge.
   - Sustituye `contN_key/joy` por `analogizer_pN_key/joy`.
   - Cambia los nombres `core_*` por las señales de tu juego.
6. APF:
   - `interact.json`: añade a `"variables"` los elementos de `interact_variables.json` (usa los ids
     200-203; cambia los que te choquen).
   - `data.json`: añade a `"data_slots"` los objetos de `data_slots.json`.
   - `core.json`: `"cartridge_adapter": 0` (con `-1` el puerto queda sin alimentación).
   - `core.json`: añade `"analogizer"` como **segundo** elemento de `platform_ids`, por ejemplo
     `["mi_plataforma", "analogizer"]`. El slot lo necesita para leer `Assets/analogizer/common/analogizer.bin`,
     el fichero que escribe [Analogizer Toolbox](https://github.com/RndMnkIII/AnalogizerToolbox) y que comparten los cores.

## Puertos del módulo generado

| Grupo | Puertos | Dominio |
|---|---|---|
| Bridge | `bridge_*`, `bridge_rd_hit`, `bridge_rd_data` | `clk_74a` |
| Vídeo | `ce_pix r g b hs vs hblank vblank` | `clk` |
| Estado | `video_type`, `pocket_blank_screen`, `fb_active` | `clk` |
| Frecuencia | `refresh_std` ([cómo usarla](02_configuracion.md#frecuencia-de-refresco)) | `clk_74a` |
| Mandos | `contN_*` → `pN_key`, `pN_joy` (N = 1..4), `p5_key` | `clk_74a` |
| Teclado/ratón | `kbd_*`, `mouse_*` | `clk` |
| SMS | `sms_th` | reloj de vídeo |
| GunCon | `gun_*` | `clk` |

Formato de `pN_key[15:0]` (el de la Pocket):

| bit | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| botón | ↑ | ↓ | ← | → | A | B | X | Y | L1 | R1 | L2 | R2 | L3 | R3 | Select | Start |

`pN_joy` = `{ry, rx, ly, lx}`, 8 bits sin signo, centro `0x80`.

## Ejemplos de código

- `examples/code/test_pattern.sv`: generador de barras para probar el Analogizer antes de conectar el juego.
  Conéctalo a `ce_pix r g b hs vs hblank vblank` con `examples/01_minimal_rgbs.toml` cambiando
  `pixel_clock_hz` a `6_000_000`.
- `examples/code/keyboard_mouse_usage.sv`: decodificar teclado (set 2) y ratón.

## Pantalla de la Pocket

El framework no toca la salida de la Pocket. Para respetar la opción "apagar pantalla" del fichero:

```systemverilog
wire blank;                                   // .pocket_blank_screen(blank)
assign video_rgb_pocket = blank ? 24'd0 : {core_r, core_g, core_b};
```

Si usas el frame buffer, sincroniza `blank` al reloj de tu salida APF. El giro **solo** afecta a la salida
analógica; el de la Pocket/Dock se hace con `video.json` como siempre.
