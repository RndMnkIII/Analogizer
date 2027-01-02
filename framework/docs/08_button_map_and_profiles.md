# Button map and core profiles

**English** · [Español](es/08_mapeo_y_perfiles.md)

| File in `Assets/analogizer/common/` | Size | Purpose |
|---|---|---|
| `analogizer.bin` | 4 bytes | common settings ([format](02_configuration.md#analogizerbin)) |
| `analogizer_map.bin` | 128 bytes | button map common to all cores |
| `core_<name>.bin` | 256 bytes | profile of one core: button map, settings and name |

All three are optional. Without the last two, the buttons work as always.

## Button map

Only A, B, X, Y, L1, R1, L2 and R2 of the SNAC controllers. The d-pad, Select, Start, L3, R3, the sticks and the Pocket's own
controls do not change. It does not apply to cores with **native** SNAC (the game talks to the controller directly).

The table is 32 words of 32 bits, least significant byte first. Word *n* is for the SNAC controller with code *n* (bits 4:0 of
`analogizer.bin`).

| Bits | 3:0 | 7:4 | 11:8 | 15:12 | 19:16 | 23:20 | 27:24 | 31:28 |
|---|---|---|---|---|---|---|---|---|
| Button the core reads | A | B | X | Y | L1 | R1 | L2 | R2 |

Each field says which button of the controller feeds it: 0 A, 1 B, 2 X, 3 Y, 4 L1, 5 R1, 6 L2, 7 R2, 8 none. One button may
feed several. Values 9-15 are reserved and leave the button as it is.

- Word `00000000`: empty entry, it says nothing about that controller.
- Word `76543210`: no change, on purpose. In a profile it cancels the common map.

## Profile of a core

| Offset | Contents |
|---|---|
| `000`-`07F` | button table, the same as `analogizer_map.bin` |
| `080`-`083` | settings, in the format of `analogizer.bin`. With bit 5 at 0, the core uses `analogizer.bin` |
| `0A0`-`0B7` | name of the profile, for the user: up to 24 ASCII characters, then 0. The core does not read it |
| the rest | reserved, 0 |

Priority:

1. **Settings:** those of the profile as a whole, if it has them; otherwise those of `analogizer.bin`.
2. **Buttons, controller by controller:** the entry of the profile; if it is empty, the common one; if that is empty too, no
   change.

A file shorter than 128 bytes does not count as a table. The order in which the Pocket loads the files does not matter.

A profile cannot turn Analogizer off for one core only: bit 5 at 0 means "no settings of its own".

## In your core

```toml
[snac]
button_map = true        # the default, if there are controllers

[analogizer]
profile = "my_core"      # core_my_core.bin; lower case, digits and _, up to 22
```

Choose a unique name and keep it from one version to the next, or users lose their profile. Add every item of
`data_slots.json` to `data.json`.

The map uses a single 8:1 multiplexer that goes round the 5 possible controllers. Longest delay: 44 cycles of 74.25 MHz
(0.6 µs).

## Making the files without the Toolbox

```sh
python3 tools/make_analogizer_map.py --map snes a=b b=a r2=none -o analogizer_map.bin
python3 tools/make_analogizer_bin.py --video ypbpr --lines 480i --snac n64 -o settings.bin
python3 tools/make_analogizer_map.py --profile "Living room N64" --settings settings.bin --map n64 x=y y=x -o core_my_core.bin
python3 tools/make_analogizer_map.py --show core_my_core.bin
```

In `a=b`, the first is the button the core reads and the second the one pressed on the controller.
