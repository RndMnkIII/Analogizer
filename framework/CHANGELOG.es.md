# Registro de cambios

[English](CHANGELOG.md) · **Español**

## Números de versión: x.y.z

| Parte | Sube con | Ejemplo |
|---|---|---|
| **z** | una corrección de fallos | 1.0.0 → 1.0.1 |
| **y** | una función menor (z vuelve a 0) | 1.0.1 → 1.1.0 |
| **x** | una evolución del framework, como una nueva forma de configurarlo desde `analogizer.bin` (y, z vuelven a 0) | 1.4.2 → 2.0.0 |

La versión actual está en [`VERSION`](VERSION). Cada cambio del framework actualiza `VERSION`, los dos registros y los dos
README. Conviene que cada core anote con qué versión del framework se generó.

## 2.1.0 - 2027-01-02

### Añadido

- **Mapeo de botones** de los mandos SNAC (A, B, X, Y, L1, R1, L2, R2) desde `analogizer_map.bin`, común a todos los cores. Un mapa por tipo de mando, siempre uno a uno.
- **Sticks:** qué ejes mueven la cruceta, también por tipo de mando. `stick_dpad` en `[snac]` da el valor del core.
  Con `stick_analog` a 1 (el juego usa los ejes como tales) ninguno pasa a la cruceta.
- **Perfiles por core:** `core_<nombre>.bin`, con mapeo, ajustes y nombre propios. Se activa con `profile` en `[analogizer]`.
- Los dos archivos llevan versión de formato y sitio para crecer; reglas de compatibilidad en `docs/es/08_mapeo_y_perfiles.md`.
- `tools/make_analogizer_map.py` y `sim/run_map.sh`.

### Cambiado

- El generador escribe `data_slots.json` (una lista) en lugar de `data_slot.json`.

**Para actualizar un core:** ponle `profile`, vuelve a generarlo y añade a `data.json` los slots 11 y 12. Sin esos archivos
en la tarjeta, todo funciona igual que con la 2.0.0. Verificado en simulación, no en Quartus ni en hardware.

## 2.0.0 - 2027-01-02

Las líneas, el giro y la frecuencia de refresco se configuran desde `analogizer.bin`, con el
[formato](https://github.com/RndMnkIII/AnalogizerToolbox/blob/main/docs/analogizer-bin.es.md) de Analogizer Toolbox 1.2.0.

### Añadido

- **Líneas** (bits 21:20) y **giro** (23:22), sin opciones en el menú del core. 480p sale ahora también por RGBS y RGsB.
- **Frecuencia de refresco** (25:24): salida `refresh_std` para que el core elija su reloj. El framework no cambia la
  frecuencia por sí mismo.
- `make_analogizer_bin.py`: opciones `--lines`, `--rotation` y `--refresh`.
- `sim/run_file.sh`: los 112 ejemplos publicados con el formato, más el valor reservado 3.

### Cambiado

- El menú *Analog format* / *Analog rotate* solo se genera con `menu = true` en `[analogizer]`. Su valor 0 es ahora «lo que
  diga `analogizer.bin`»; con un archivo anterior da lo mismo que antes.
- VGA 640x480 necesita `menu = true`, porque no tiene código en el archivo. El generador avisa.

### Corregido

- Documentación: la tabla de bits daba mal las asignaciones 2 y 3.

**Para actualizar un core:** vuelve a generarlo con `tools/analogizer_gen.py` y quita de `interact.json` las opciones 200 y
201, o pon `menu = true` para conservarlas. `refresh_std` es un puerto nuevo; sin conectar, la frecuencia es la original.
Verificado en simulación, no en Quartus ni en hardware.

## 1.0.1 - 2026-12-27

### Corregido

- **Multitap PSX:** la lectura larga envía ahora `42h` al empezar cada bloque de mando (bytes 3, 11, 19 y 27) en lugar de `00h`.
  Las mediciones sobre un SCPH-1070 ([psx-spx PR 218](https://github.com/psx-spx/psx-spx.github.io/pull/218)) indican que con
  `00h` tras una respuesta larga llega basura. El banco de pruebas comprueba ahora esos bytes. Verificado en simulación, no
  en hardware.

**Para actualizar un core:** vuelve a generarlo con `tools/analogizer_gen.py` o sustituye `rtl/snac/snac_psx_multitap.sv`.

## 1.0.0 - 2026-12-26

Primera versión numerada: el framework modular (descripción TOML y generador, lectores SNAC, salidas de vídeo y
configuración desde `analogizer.bin`), con las asignaciones de mandos 0-5 tal como las escribe Analogizer Toolbox.
