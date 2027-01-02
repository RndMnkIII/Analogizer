# Integration into a core

**English** · [Español](es/01_integracion.md)

## Core requirements

| Signal | Requirement |
|---|---|
| `clk` (`clk_sys`) | Game clock. It is also the DAC clock in the CRT profile, so ≥ 42 MHz is advisable (Y/C and the scandoubler benefit; the generator warns you). |
| `ce_pix` | Pulse or level whose rising edge marks each pixel. At least 4 `clk` cycles per pixel with the scandoubler. |
| `r,g,b` | 8 bits per channel. The Analogizer DAC uses the upper 6. |
| `hs`, `vs` | Any polarity. In native 240p they are output as they are: use HS ≈ 4.7 µs and VS ≈ 3 lines, at ~15.7 kHz. |
| `hblank`, `vblank` | Active high. |
| PSRAM | Free if you use 480i/480p/VGA/HD or rotation: the frame buffer takes **both** PSRAMs (`cram0` and `cram1`). |
| Cartridge port | Free. The framework drives all of it. |

If your core already uses a PSRAM, keep only the native paths in `modes` (`rgbs`, `rgsb`, `ypbpr`, `yc`,
`scandoubler`): the frame buffer is not synthesized and you can leave the `cram*` ports unconnected
(but then do not remove your PSRAM assignments from `core_top`).

## Steps

1. Copy the framework folder into your project, for example to `src/fpga/framework/`.
2. Copy an example from `examples/` and adjust it (see [02_configuration.md](02_configuration.md)).
3. Generate:
   ```sh
   python3 tools/analogizer_gen.py my_core.toml -o gen/my_core
   ```
4. In the `.qsf`:
   ```tcl
   set_global_assignment -name QIP_FILE framework/gen/my_core/analogizer.qip
   ```
   The `.qip` uses paths relative to itself; it includes only the files your configuration needs and
   `analogizer.sdc`. If you move the output folder relative to `rtl/`, generate again.
5. Paste `gen/my_core/core_top_hook.sv` into `core_top.sv` and follow its notes:
   - Remove from `core_top` the template assignments to `cart_tran_*`, `cart_pin30_pwroff_reset` and,
     if there is a frame buffer, to `cram0_*` / `cram1_*`.
   - Add `32'hF7xxxxxx: bridge_rd_data <= analogizer_rd_data;` to the bridge read multiplexer.
   - Replace `contN_key/joy` with `analogizer_pN_key/joy`.
   - Change the `core_*` names to your game's signals.
6. APF:
   - `interact.json`: add the items of `interact_variables.json` to `"variables"` (it uses ids
     200-203; change any that clash).
   - `data.json`: add the objects in `data_slots.json` to `"data_slots"`.
   - `core.json`: `"cartridge_adapter": 0` (with `-1` the port is left unpowered).
   - `core.json`: add `"analogizer"` as the **second** item of `platform_ids`, for example
     `["my_platform", "analogizer"]`. The slot needs it to read `Assets/analogizer/common/analogizer.bin`,
     the file written by [Analogizer Toolbox](https://github.com/RndMnkIII/AnalogizerToolbox) and shared by cores.

## Ports of the generated module

| Group | Ports | Domain |
|---|---|---|
| Bridge | `bridge_*`, `bridge_rd_hit`, `bridge_rd_data` | `clk_74a` |
| Video | `ce_pix r g b hs vs hblank vblank` | `clk` |
| Status | `video_type`, `pocket_blank_screen`, `fb_active` | `clk` |
| Refresh rate | `refresh_std` ([how to use it](02_configuration.md#refresh-rate)) | `clk_74a` |
| Controllers | `contN_*` → `pN_key`, `pN_joy` (N = 1..4), `p5_key` | `clk_74a` |
| Keyboard/mouse | `kbd_*`, `mouse_*` | `clk` |
| SMS | `sms_th` | video clock |
| GunCon | `gun_*` | `clk` |

Format of `pN_key[15:0]` (the Pocket's):

| bit | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| button | ↑ | ↓ | ← | → | A | B | X | Y | L1 | R1 | L2 | R2 | L3 | R3 | Select | Start |

`pN_joy` = `{ry, rx, ly, lx}`, unsigned 8 bits, center `0x80`.

## Code examples

- `examples/code/test_pattern.sv`: bar generator to test the Analogizer before connecting the game.
  Connect it to `ce_pix r g b hs vs hblank vblank` with `examples/01_minimal_rgbs.toml`, changing
  `pixel_clock_hz` to `6_000_000`.
- `examples/code/keyboard_mouse_usage.sv`: decoding the keyboard (set 2) and the mouse.

## Pocket screen

The framework does not touch the Pocket output. To honor the "blank screen" option of the file:

```systemverilog
wire blank;                                   // .pocket_blank_screen(blank)
assign video_rgb_pocket = blank ? 24'd0 : {core_r, core_g, core_b};
```

If you use the frame buffer, synchronize `blank` to the clock of your APF output. Rotation **only** affects the
analog output; Pocket/Dock rotation is done with `video.json` as usual.
