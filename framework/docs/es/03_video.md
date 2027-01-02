# Señales de vídeo: lo necesario para entender las opciones

[English](../03_video.md) · **Español**

![Caminos de la salida de vídeo](../img/video-output-es.svg)

## Color y sincronismo

Un CRT dibuja línea a línea, de izquierda a derecha y de arriba abajo. Necesita saber dónde empieza cada
línea (**sincronismo horizontal**, HS) y cada campo (**sincronismo vertical**, VS).

| Salida | Color | Sincronismo | Conector típico |
|---|---|---|---|
| RGBS | R, G, B separados | compuesto (CSYNC) en un cable aparte | SCART, BNC, monitor arcade |
| RGsB | R, G, B separados | dentro del verde (SOG) | monitores profesionales |
| YPbPr | Y (brillo), Pb, Pr (diferencias de color) | dentro de Y | componentes |
| S-Video (Y/C) | Y y crominancia modulada | dentro de Y | miniDIN de 4 pines |
| Compuesto (CVBS) | todo en un cable | dentro de la señal | RCA amarillo |
| VGA/SVGA | R, G, B | HS y VS separados | DE-15 |

Calidad, de mejor a peor en un CRT: RGB ≈ YPbPr > S-Video > compuesto.

En el Analogizer, RGsB y YPbPr sacan el sync por la patilla SYNC del DAC: **interruptor SOG en ON**.
En todos los demás, OFF.

## Progresivo y entrelazado

- **Progresivo (p)**: cada cuadro dibuja todas sus líneas. 240p (262 líneas totales a ~60 Hz) es lo que
  generan casi todas las consolas y arcades clásicos. 480p (525 líneas) duplica la frecuencia de línea.
- **Entrelazado (i)**: un cuadro de 525 líneas se reparte en dos **campos** de 262,5. El primero dibuja las
  líneas impares y el segundo las pares. La **media línea** sobrante es lo que hace que el CRT coloque un
  campo entre las líneas del otro.

480i da 480 líneas visibles a la frecuencia de línea de 15 kHz, pero cada línea se refresca solo 30 veces
por segundo: los detalles de 1 píxel de alto parpadean (*interline twitter*). Es inherente al formato.
240p se ve con líneas de barrido marcadas y sin parpadeo; si no necesitas girar, es lo más fiel al original.

| Formato | Frecuencia de línea | Campos/cuadros | Reloj de píxel de referencia |
|---|---|---|---|
| 240p | ~15,73 kHz | ~60 p | el del juego |
| 480i | 15,734 kHz | 59,94 campos | ~13,5 MHz |
| 480p | 31,47 kHz | 59,94 | 27 MHz |
| VGA 640x480 | 31,47 kHz | 59,94 | 25,175 MHz |
| 800x600@60 | 37,9 kHz | 60 | 40 MHz |
| 1024x768@60 | 48,4 kHz | 60 | 65 MHz |
| 1280x720@60 | 45 kHz | 60 | 74,25 MHz |

Un televisor de 15 kHz **no** sincroniza 480p ni VGA, y un monitor VGA normalmente no acepta 15 kHz.

## Bordes de serración

En sincronismo compuesto, HS y VS viajan juntos. Durante el pulso vertical (largo) el oscilador horizontal
se quedaría sin referencia, así que el pulso se **trocea** (serrado) con flancos a ritmo de línea o de media
línea. En 480i el intervalo vertical completo es, en medias líneas:

```
6 pulsos de igualación (2,3 µs) → 6 pulsos anchos serrados (~27,1 µs) → 6 pulsos de igualación
```

Las igualaciones hacen que los dos campos tengan un intervalo vertical idéntico pese a la media línea de
desfase; sin ellas el entrelazado se "empareja" y las líneas se pisan.

Qué hace el framework:

| Modo | Sincronismo compuesto |
|---|---|
| 240p nativo | `csync = XNOR(hs, vs)`: durante VS quedan los HS invertidos. Serrado sencillo, sin igualaciones (como la mayoría de consolas y placas). Los anchos son los de tu core. |
| 480i | Completo: igualación + serrado a media línea + igualación (generado por el framework). |
| 480p (RGBS, RGsB, YPbPr) | 525 líneas, 6 líneas de VS con serrado a ritmo de línea, sync de dos niveles. |
| VGA/SVGA/720p | HS y VS separados con polaridad VESA; no hay serrado. |

## NTSC y PAL

Son dos cosas distintas que se suelen mezclar:

1. **La norma de barrido**: 525 líneas/59,94 Hz ("NTSC") o 625 líneas/50 Hz ("PAL").
2. **La codificación de color** sobre una subportadora: NTSC (3,579545 MHz, fase fija) o PAL
   (4,43361875 MHz, la fase de V se invierte cada línea para cancelar errores de tono).

**RGB y YPbPr no llevan subportadora de color.** Ahí "NTSC" o "PAL" solo describe el barrido (480i/60 o
576i/50). Un televisor europeo con componentes o RGB suele aceptar 480i/60 sin problema de color; lo que
debes comprobar es que admita 60 Hz y, para 480p, que sea progresivo.

**Y/C y compuesto sí codifican color**, así que importa qué decodifica tu televisor:

| Opción | Barrido | Color | Cuándo |
|---|---|---|---|
| Y/C NTSC | el del juego (~60 Hz) | NTSC 3,58 MHz | TV NTSC, o TV europea multinorma |
| Y/C PAL | el del juego (~60 Hz) | PAL 4,43 MHz (**"PAL60"**) | TV europea que no acepta NTSC pero sí PAL60 |

El framework **no** convierte a 50 Hz: no hay 288p ni 576i. Un televisor PAL que solo admita 50 Hz mostrará
la imagen mal o en blanco y negro.

## YPbPr

No es otra norma, es una matriz sobre RGB (aquí BT.601, la de definición estándar):

```
Y  = 0,299 R + 0,587 G + 0,114 B
Pb = 0,564 (B − Y)        Pr = 0,713 (R − Y)
```

Cableado del Analogizer: **Y por G, Pr por R, Pb por B** (con un cable VGA→3xRCA). El sync va en Y (SOG ON).
480p es solo para televisores que lo admitan; en un TV de tubo estándar usa 480i o 240p.

## Modos del framework

- **Nativo (240p)**: sin memoria ni retardo. No admite giro.
- **Scandoubler**: duplica líneas de la señal 240p (31 kHz) sin frame buffer. No cumple exactamente VGA:
  hereda la frecuencia del juego. Opciones de scanlines y HQ2x. Las 2 últimas columnas de 320 pueden salir
  negras (comportamiento ya documentado en Analogizer Toolbox).
- **Frame buffer (480i, 480p, VGA, HD)**: guarda el cuadro en PSRAM y lo vuelve a leer con otro raster,
  enganchado al juego (mismo ritmo de cuadro, **un cuadro de retardo**). Color RGB565. Escalado por vecino
  más próximo: con factores no enteros hay columnas de anchura desigual.

## Giro de 90°

Para juegos de monitor vertical en una pantalla horizontal. Se escribe el cuadro ya traspuesto en PSRAM:

- **CW**: la fila superior del original pasa a la columna derecha.
- **CCW**: la fila superior del original pasa a la columna izquierda.

Solo de 480i en adelante, nunca en 240p ni con el scandoubler. La imagen girada ocupa la altura completa y
el aspecto se invierte (4:3 → 3:4), con bandas negras laterales. En el ejemplo 03 queda en 387×480 (480i).

## Perfil HD (800x600, 1024x768, 720p)

Es un bitstream aparte con un segundo reloj de PLL y sin caminos de 15 kHz. La frecuencia vertical es la del
juego, así que los totales pueden desviarse del estándar VESA. **Sin probar en hardware**: a 65-74 MHz el
puerto de cartucho (conversores de nivel incluidos) puede no cerrar tiempos o degradar la imagen.
