# SNAC controllers

**English** · [Español](es/05_snac.md)

![Port line used by each controller family](img/snac-lines-en.svg)

**Unplug the controllers before changing the SNAC type** and set the A/B switch before plugging them in.

| Code | Controller | Players | A/B | `devices` |
|---|---|---|---|---|
| 0x01 / 0x09 | DB15 (normal / fast) | 2 | A | `db15` |
| 0x02 | NES (with Zapper on P2) | 2 | A | `nes` |
| 0x03 / 0x0B | SNES (0x0B swaps A,B ↔ X,Y) | 2 | A | `snes` |
| 0x04 / 0x05 | PC Engine 2 / 6 buttons | 1 | A | `pce` |
| 0x06 | PC Engine multitap (2 buttons) | 5 | A | `pce_multitap` |
| 0x0C / 0x0D | PS/2 + 1 NES / SNES | 1 + keyboard and mouse | A | `ps2` + `nes`/`snes` |
| 0x0E | PS/2 + DB15 (Neo Geo) | 2 + keyboard and mouse | A | `ps2` + `db15` |
| 0x0F | PS/2 only | keyboard and mouse | A | `ps2` |
| 0x10-0x13 | PSX digital / fast / analog / fast analog | 2 | **B** | `psx` |
| 0x15 | N64 | 1-4 | A | `n64` |
| 0x16 | Sega Master System | 1 | A | `sms` |
| 0x17 / 0x18 | PSX multitap digital / analog | 4 | **B** | `psx_multitap` |
| — | GunCon (enabled when ID 0x63 is detected with a PSX type) | 1-2 | **B** | `guncon` + `psx` |

0x16-0x18 are codes **specific to this framework**: the Configurator and the Toolbox do not know them. Use the
"SNAC override" menu option or `make_analogizer_bin.py --snac sms|psx-multitap|psx-multitap-analog`.
Check that your core does not use those codes for something else (they can be changed in the TOML).

"DB9 Neo Geo" has been taken to be the Analogizer **DB15** latched serial adapter. A different adapter is not
supported.

## Device notes

**PC Engine.** Needs its own wiring harness. The multitap only reads 2 buttons. The fifth player comes out on
`p5_key`.

**Master System.** Up and Down come in on `bank1[7:6]`, which shares its direction with the pixel clock and the
DAC's blue. The framework releases the bank for about 16 cycles at the start of horizontal blanking, once per
line. Tested in simulation only: if you see noise at the picture edge or in blue, this is where it comes from.
TH comes out on `sms_th`.

**PSX.** 1-2 controllers on the two ports of the adapter. No rumble.

**PSX multitap (SCPH-1070).** New reader, **simulated only**. It goes in port 1. A controller is needed in
**slot A** to request the long reply. It polls every 4 ms, alternating request and read.
In the long read it sends `42h` at the start of each of the four slot blocks (bytes 3, 11, 19 and 27).

**GunCon.** Besides SNAC it needs the sync cable on the link port:
```systemverilog
assign port_tran_so     = gun_sync_low ? 1'b0 : 1'bz;
assign port_tran_so_dir = gun_sync_low;
```
Set `gun_game` to 1 in light gun games and use `gun_aim_x/y`, `gun_fire`, etc. The default scale is tuned for
320×224 with a 6.25 MHz pixel (`analogizer_guncon.sv`); another resolution needs adapting and calibrating
(`gun_x_org`, `gun_y_org`). It works with CRTs, not with flat panels.

**N64.** Needs its adapter. Switch position A is the one the Toolbox assumes; it is not in official
documentation. **Do not connect N64 controllers with a core that does not support them**: other cores may drive
as an output the line the controller also drives. The stick is amplified ×1.625.

**PS/2.** Keyboard: KCLK `pin30`, KDAT `bank0[7]`. Mouse: MCLK `pin31`, MDAT `bank0[5]`. While the mouse is
initializing, keyboard and controller are frozen.

## Player assignment

Bits 9:6 of `analogizer.bin`, written by Analogizer Toolbox. The core menu does not repeat this setting.

| Assignment | Effect |
|---|---|
| 0 | SNAC 1 → player 1 |
| 1 | SNAC 1 → player 2 |
| 2 | SNAC 1,2 → players 1,2 |
| 3 | SNAC 1,2 → players 2,1 |
| 4 | SNAC 1,2 → players 3,4 |
| 5 | SNAC 1-4 → players 1-4 |

Players without SNAC keep the Pocket/Dock controllers. An analog controller selected in digital mode (and
digital ones always) use the stick as a d-pad when there are no analog axes.
