# Mandos SNAC

[English](../05_snac.md) · **Español**

![Línea del puerto que usa cada familia de mandos](../img/snac-lines-es.svg)

**Desconecta los mandos antes de cambiar de tipo SNAC** y coloca el interruptor A/B antes de enchufar.

| Código | Mando | Jugadores | A/B | `devices` |
|---|---|---|---|---|
| 0x01 / 0x09 | DB15 (normal / rápido) | 2 | A | `db15` |
| 0x02 | NES (con Zapper en P2) | 2 | A | `nes` |
| 0x03 / 0x0B | SNES (0x0B intercambia A,B ↔ X,Y) | 2 | A | `snes` |
| 0x04 / 0x05 | PC Engine 2 / 6 botones | 1 | A | `pce` |
| 0x06 | PC Engine multitap (2 botones) | 5 | A | `pce_multitap` |
| 0x0C / 0x0D | PS/2 + 1 NES / SNES | 1 + teclado y ratón | A | `ps2` + `nes`/`snes` |
| 0x0E | PS/2 + DB15 (Neo Geo) | 2 + teclado y ratón | A | `ps2` + `db15` |
| 0x0F | Solo PS/2 | teclado y ratón | A | `ps2` |
| 0x10-0x13 | PSX digital / rápido / analógico / analógico rápido | 2 | **B** | `psx` |
| 0x15 | N64 | 1-4 | A | `n64` |
| 0x16 | Sega Master System | 1 | A | `sms` |
| 0x17 / 0x18 | PSX multitap digital / analógico | 4 | **B** | `psx_multitap` |
| — | GunCon (se activa al detectar ID 0x63 con un tipo PSX) | 1-2 | **B** | `guncon` + `psx` |

0x16-0x18 son códigos **propios de este framework**: el Configurator y la Toolbox no los conocen. Usa la
opción de menú "SNAC override" o `make_analogizer_bin.py --snac sms|psx-multitap|psx-multitap-analog`.
Comprueba que tu core no use esos códigos para otra cosa (se cambian en el TOML).

"DB9 Neo Geo" se ha tratado como el adaptador serie con latch **DB15** de Analogizer. Si te referías a otro
adaptador, no está soportado.

## Notas por dispositivo

**PC Engine.** Requiere su mazo de cables propio. El multitap solo lee 2 botones. El quinto jugador sale
por `p5_key`.

**Master System.** Arriba y Abajo llegan por `bank1[7:6]`, que comparte dirección con el reloj de píxel y
el azul del DAC. El framework suelta el banco unos 16 ciclos al principio del blanking horizontal, una vez
por línea. Probado solo en simulación: si ves ruido en el borde de la imagen o en el azul, es aquí.
TH sale por `sms_th`.

**PSX.** 1-2 mandos en los dos puertos del adaptador. Sin vibración.

**PSX multitap (SCPH-1070).** Lector nuevo, **solo simulado**. Va en el puerto 1. Para pedir la respuesta
larga hace falta un mando en la **ranura A**. Sondea cada 4 ms alternando petición y lectura.
En la lectura larga envía `42h` al empezar cada uno de los cuatro bloques (bytes 3, 11, 19 y 27).

**GunCon.** Además del SNAC hace falta el cable de sync por el puerto link:
```systemverilog
assign port_tran_so     = gun_sync_low ? 1'b0 : 1'bz;
assign port_tran_so_dir = gun_sync_low;
```
Conecta `gun_game` a 1 en juegos de pistola y usa `gun_aim_x/y`, `gun_fire`, etc. La escala por defecto
está ajustada a 320×224 con píxel de 6,25 MHz (`analogizer_guncon.sv`); para otra resolución hay que
adaptarla y calibrar (`gun_x_org`, `gun_y_org`). Funciona con CRT, no con pantallas planas.

**N64.** Necesita su adaptador. La posición A del interruptor es la que asume la Toolbox, no está en
documentación oficial. **No conectes mandos N64 con un core que no los admita**: otros cores pueden poner
como salida la línea que el mando también conduce. El stick se amplifica ×1,625.

**PS/2.** Teclado: KCLK `pin30`, KDAT `bank0[7]`. Ratón: MCLK `pin31`, MDAT `bank0[5]`. Mientras el ratón
se inicializa se congelan teclado y mando.

## Reparto a jugadores

Bits 9:6 de `analogizer.bin`, que escribe Analogizer Toolbox. El menú del core no repite este ajuste.

| Asignación | Efecto |
|---|---|
| 0 | SNAC 1 → jugador 1 |
| 1 | SNAC 1 → jugador 2 |
| 2 | SNAC 1,2 → jugadores 1,2 |
| 3 | SNAC 1,2 → jugadores 2,1 |
| 4 | SNAC 1,2 → jugadores 3,4 |
| 5 | SNAC 1-4 → jugadores 1-4 |

Los jugadores sin SNAC conservan los mandos de la Pocket/Dock. Un mando analógico seleccionado en modo
digital (y siempre los digitales) usa su stick como cruceta cuando no hay ejes analógicos.
