# Framework modular de Analogizer para openFPGA (Analogue Pocket)

[English](README_en.md)

## De un vistazo

![Framework, puerto de cartuchos y adaptador Analogizer](docs/img/overview-es.svg)

Más diagramas: [salida de vídeo](docs/img/video-output-es.svg) · [puerto de cartuchos](docs/img/cartridge-port-es.svg) ·
[líneas SNAC](docs/img/snac-lines-es.svg)

## Configuración con Analogizer Toolbox

[Analogizer Toolbox](https://github.com/RndMnkIII/AnalogizerToolbox) es el core de la Pocket con el que el usuario elige salida de vídeo y mando SNAC.
Guarda `analogizer.bin`, y los cores hechos con este framework lo leen al arrancar.

![Analogizer Toolbox escribe analogizer.bin y el core lo lee al arrancar](docs/img/toolbox-flow-es.svg)

Parte de la implementación del core Ikari Warriors para Pocket. Describes tu juego en un fichero TOML y el
script genera el módulo SystemVerilog, el `.qip`, el fragmento de `core_top` y los JSON de APF.

```sh
python3 tools/anlg_gen.py examples/03_arcade_vertical.toml -o gen/mi_core
```

**Estado:** simulado con Verilator; **no compilado en Quartus ni probado en hardware**.
Detalle en [docs/06](docs/06_arquitectura_y_estado.md).

## Qué incluye

- **Mandos SNAC:** DB15, NES, SNES, PC Engine y multitap (5), Master System, PSX (2, o 4 con multitap,
  digital/analógico, GunCon), N64 (4), teclado y ratón PS/2.
- **Vídeo:** RGBS y RGsB (240p, 480i), YPbPr (240p, 480i, 480p), Y/C NTSC/PAL60, scandoubler, VGA 640x480
  y, en un bitstream aparte, 800x600, 1024x768 y 720p.
- **Giro** de 90° CW/CCW a partir de 480i.

## Documentación

1. [Integración en un core](docs/01_integracion.md)
2. [Configuración: TOML, analogizer.bin y menú](docs/02_configuracion.md)
3. [Señales de vídeo: progresivo, entrelazado, serrado, NTSC/PAL, modos y giro](docs/03_video.md)
4. [Salida Y/C](docs/04_yc.md)
5. [Mandos SNAC](docs/05_snac.md)
6. [Arquitectura, verificación y límites](docs/06_arquitectura_y_estado.md)
7. [Licencias y fuentes](docs/07_licencias_y_fuentes.md)
