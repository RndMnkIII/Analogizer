# Mapeo de botones y perfiles por core

[English](../08_button_map_and_profiles.md) · **Español**

| Archivo en `Assets/analogizer/common/` | Tamaño | Para qué |
|---|---|---|
| `analogizer.bin` | 4 bytes | ajustes comunes ([formato](02_configuracion.md#analogizerbin)) |
| `analogizer_map.bin` | 128 bytes | mapeo de botones común a todos los cores |
| `core_<nombre>.bin` | 256 bytes | perfil de un core: mapeo, ajustes y nombre |

Los tres son opcionales. Sin los dos últimos, los botones quedan como siempre.

## Mapeo de botones

Solo A, B, X, Y, L1, R1, L2 y R2 de los mandos SNAC. La cruceta, Select, Start, L3, R3, los sticks y los controles de la
Pocket no cambian. En los cores con SNAC **nativo** (el juego habla directamente con el mando) no se aplica.

La tabla son 32 palabras de 32 bits, con el byte menos significativo primero. La palabra *n* es la del mando SNAC de código
*n* (los bits 4:0 de `analogizer.bin`).

| Bits | 3:0 | 7:4 | 11:8 | 15:12 | 19:16 | 23:20 | 27:24 | 31:28 |
|---|---|---|---|---|---|---|---|---|
| Botón que lee el core | A | B | X | Y | L1 | R1 | L2 | R2 |

Cada campo dice qué botón del mando lo alimenta: 0 A, 1 B, 2 X, 3 Y, 4 L1, 5 R1, 6 L2, 7 R2, 8 ninguno. Un mismo botón puede
alimentar a varios. Los valores 9-15 están reservados y dejan el botón como está.

- Palabra `00000000`: entrada vacía, no dice nada de ese mando.
- Palabra `76543210`: sin cambios, dicho a propósito. En un perfil anula el mapeo común.

## Perfil de un core

| Posición | Contenido |
|---|---|
| `000`-`07F` | tabla de botones, igual que `analogizer_map.bin` |
| `080`-`083` | ajustes, con el formato de `analogizer.bin`. Con el bit 5 a 0, el core usa `analogizer.bin` |
| `0A0`-`0B7` | nombre del perfil, para el usuario: hasta 24 caracteres ASCII, el resto a 0. El core no lo lee |
| lo demás | reservado, a 0 |

Prioridad:

1. **Ajustes:** los del perfil enteros, si los tiene; si no, los de `analogizer.bin`.
2. **Botones, mando a mando:** la entrada del perfil; si está vacía, la común; si también lo está, sin cambios.

Un archivo más corto de 128 bytes no cuenta como tabla. El orden en que la Pocket cargue los archivos da igual.

Un perfil no puede apagar Analogizer solo para ese core: el bit 5 a 0 significa «sin ajustes propios».

## En tu core

```toml
[snac]
button_map = true        # por defecto, si hay mandos

[analogizer]
profile = "mi_core"      # core_mi_core.bin; minúsculas, cifras y _, hasta 22
```

Elige un nombre único y no lo cambies entre versiones: los usuarios perderían su perfil. Añade a `data.json` todos los
elementos de `data_slots.json`.

El mapeo usa un solo multiplexor 8:1 que recorre los 5 mandos posibles. Retardo máximo: 44 ciclos de 74,25 MHz (0,6 µs).

## Crear los archivos sin Toolbox

```sh
python3 tools/make_analogizer_map.py --map snes a=b b=a r2=none -o analogizer_map.bin
python3 tools/make_analogizer_bin.py --video ypbpr --lines 480i --snac n64 -o ajustes.bin
python3 tools/make_analogizer_map.py --profile "Salon N64" --settings ajustes.bin --map n64 x=y y=x -o core_mi_core.bin
python3 tools/make_analogizer_map.py --show core_mi_core.bin
```

En `a=b`, el primero es el botón que lee el core y el segundo el que se pulsa en el mando.
