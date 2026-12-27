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

## 1.0.2 - 2026-12-27

### Corregido

- **Multitap PSX:** deshace el cambio de la 1.0.1 (`42h` en cada bloque). El lector sin él se ha probado en hardware y lee los
  cuatro mandos; la 1.0.1 no llegó a probarse en hardware y no hacía falta.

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
