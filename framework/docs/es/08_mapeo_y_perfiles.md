# Mapeo de botones y perfiles por core

[English](../08_button_map_and_profiles.md) · **Español**

| Archivo en `Assets/analogizer/common/` | Tamaño | Para qué |
|---|---|---|
| `analogizer.bin` | 4 bytes | ajustes comunes ([formato](02_configuracion.md#analogizerbin)) |
| `analogizer_map.bin` | 256 bytes | mapas de los mandos comunes a todos los cores |
| `core_<nombre>.bin` | 256 bytes | perfil de un core: mapas, ajustes y nombre |

Los tres son opcionales. Sin los dos últimos, los mandos se comportan como siempre.

## Formato

Los dos archivos de 256 bytes tienen la misma distribución:

| Posición | Contenido |
|---|---|
| `000`-`07F` | botones: 32 palabras de 32 bits, una por tipo de mando |
| `080`-`083` | ajustes, con el formato de `analogizer.bin`. Solo en los perfiles; con el bit 5 a 0, el core usa `analogizer.bin` |
| `0A0`-`0B7` | nombre, para el usuario: hasta 24 caracteres ASCII, el resto a 0. El core no lo lee |
| `0C0`-`0DF` | sticks: 32 bytes, uno por tipo de mando |
| `0FC`-`0FF` | versión del formato: `'A' 'M'`, mayor (1) y menor (0) |
| lo demás | reservado, a 0 |

La entrada *n* es la del mando SNAC de código *n* (los bits 4:0 de `analogizer.bin`): cada tipo de mando tiene su propio mapa.
Una entrada a 0 está vacía y no dice nada de ese mando. Las palabras llevan primero el byte menos significativo.

### Botones

Solo A, B, X, Y, L1, R1, L2 y R2 de los mandos SNAC. La cruceta, Select, Start, L3, R3 y los controles de la Pocket no
cambian. En los cores con SNAC **nativo** (el juego habla directamente con el mando) no se aplica.

| Bits | 3:0 | 7:4 | 11:8 | 15:12 | 19:16 | 23:20 | 27:24 | 31:28 |
|---|---|---|---|---|---|---|---|---|
| Botón que lee el core | A | B | X | Y | L1 | R1 | L2 | R2 |

Cada campo dice qué botón del mando lo alimenta: 0 A, 1 B, 2 X, 3 Y, 4 L1, 5 R1, 6 L2, 7 R2. Los valores 8-15 están
reservados y dejan el botón como está. `76543210` es «sin cambios» dicho a propósito: en un perfil anula el mapa común.

### Sticks

Qué ejes mueven la cruceta, para juegos de control digital. **Mientras el juego usa los ejes como analógicos** (entrada
`stick_analog` a 1), ninguno se convierte en cruceta, diga lo que diga esta entrada. Así un mapa común no estropea un juego
de volante o de palanca analógica.

| Bit | 7 | 3 | 2 | 1 | 0 |
|---|---|---|---|---|---|
| | la entrada se usa | derecho Y | derecho X | izquierdo Y | izquierdo X |

`81` es solo el eje X del izquierdo (el volante de World Rally con el mando de N64), `83` el stick izquierdo entero y `80`
ninguno. Sin entrada decide el core: los dos ejes del izquierdo en los mandos digitales y los de `stick_dpad` en los analógicos.

## Reglas para las herramientas

- **Un mapa es siempre uno a uno.** Un botón del mando no se puede asignar a dos del core: se avisa y no se acepta.
- **Saltar un botón** lo deja como estaba. Si el suyo ya se ha dado a otro, recibe el que queda libre: con solo A = B, B pasa a
  ser A. Se busca así: si el botón *d* está ocupado por *t*, se prueba el de *t*, y así hasta uno libre.
- Ofrecer solo los mandos que admite el core, y los ejes que tiene el mando.
- El archivo se escribe entero, con lo que no se conozca como estuviera, aunque mida más de 256 bytes.
- No ofrecer nada que el core no pueda hacer. Lo que puede cada uno está en
  [`docs/data/cores.json`](../../../docs/data/cores.json), campo `caps`.

## Cómo crece sin romper nada

Una configuración que hoy funciona tiene que seguir funcionando con cualquier core y herramienta futuros.

- **Lo reservado vale 0 y 0 significa «como hasta ahora».** Una opción nueva ocupa bits reservados, y su valor 0 es el
  comportamiento anterior.
- **Versión menor:** solo añade. Los cores no la miran y no hacen caso de lo que no conocen.
- **Versión mayor:** solo si cambia el significado de algo que ya existe. Un core que no la conoce ignora el archivo entero,
  que es mejor que interpretarlo mal. Las herramientas avisan y no lo modifican.
- **Los archivos pueden crecer** hasta 4 KB, el sitio que tiene cada uno en el bridge. Un core lee los primeros 256 bytes.
- Los códigos (mandos, salidas, botones) y el nombre del perfil de un core no se reutilizan ni se cambian nunca.
- `sim/run_map.sh` comprueba que el core de hoy entiende un archivo con versión menor nueva, el doble de largo y con todo lo
  reservado en uso.

## Prioridad

1. **Ajustes:** los del perfil enteros, si los tiene; si no, los de `analogizer.bin`.
2. **Botones y sticks, mando a mando y cada uno por su lado:** la entrada del perfil; si está vacía, la común; si también lo
   está, el comportamiento por defecto.

Un archivo de menos de 256 bytes se ignora, salvo los ajustes. El orden en que la Pocket cargue los archivos da igual. Un
perfil no puede apagar Analogizer solo para ese core: el bit 5 a 0 significa «sin ajustes propios».

## En tu core

```toml
[snac]
button_map = true        # por defecto, si hay mandos
# analog = true         # el juego usa los ejes como tales: nunca pasan a la cruceta
stick_dpad = ["lx"]      # ejes que mueven la cruceta en los mandos analógicos si el usuario no dice nada

[analogizer]
profile = "mi_core"      # core_mi_core.bin; minúsculas, cifras y _, hasta 22
```

Si el juego puede leer los ejes o la cruceta según una opción del menú, conecta esa opción a `stick_analog`.

Elige un nombre único y no lo cambies entre versiones: los usuarios perderían su perfil. Añade a `data.json` todos los
elementos de `data_slots.json`.

El mapeo usa un solo multiplexor 8:1 que recorre los 5 mandos posibles. Retardo máximo: 44 ciclos de 74,25 MHz (0,6 µs).

## Crear los archivos sin Toolbox

```sh
python3 tools/make_analogizer_map.py --map snes a=b x=l1 --axes n64 lx -o analogizer_map.bin
python3 tools/make_analogizer_bin.py --video ypbpr --lines 480i --snac n64 -o ajustes.bin
python3 tools/make_analogizer_map.py --profile "Salon N64" --settings ajustes.bin --map n64 x=y -o core_mi_core.bin
python3 tools/make_analogizer_map.py --show core_mi_core.bin
```

En `a=b`, el primero es el botón que lee el core y el segundo el que se pulsa en el mando.
