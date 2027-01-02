# Button map and core profiles

**English** · [Español](es/08_mapeo_y_perfiles.md)

| File in `Assets/analogizer/common/` | Size | Purpose |
|---|---|---|
| `analogizer.bin` | 4 bytes | common settings ([format](02_configuration.md#analogizerbin)) |
| `analogizer_map.bin` | 256 bytes | controller maps common to all cores |
| `core_<name>.bin` | 256 bytes | profile of one core: controller maps, settings and name |

All three are optional. Without the last two, the controllers behave as always.

## Format

The two 256-byte files have the same layout:

| Offset | Contents |
|---|---|
| `000`-`07F` | buttons: 32 words of 32 bits, one per controller type |
| `080`-`083` | settings, in the format of `analogizer.bin`. Profiles only; with bit 5 at 0, the core uses `analogizer.bin` |
| `0A0`-`0B7` | name, for the user: up to 24 ASCII characters, then 0. The core does not read it |
| `0C0`-`0DF` | sticks: 32 bytes, one per controller type |
| `0FC`-`0FF` | format version: `'A' 'M'`, major (1) and minor (0) |
| the rest | reserved, 0 |

Entry *n* is for the SNAC controller with code *n* (bits 4:0 of `analogizer.bin`): each controller type has its own map. An
entry at 0 is empty and says nothing about that controller. Words have the least significant byte first.

### Buttons

Only A, B, X, Y, L1, R1, L2 and R2 of the SNAC controllers. The d-pad, Select, Start, L3, R3 and the Pocket's own controls do
not change. It does not apply to cores with **native** SNAC (the game talks to the controller directly).

| Bits | 3:0 | 7:4 | 11:8 | 15:12 | 19:16 | 23:20 | 27:24 | 31:28 |
|---|---|---|---|---|---|---|---|---|
| Button the core reads | A | B | X | Y | L1 | R1 | L2 | R2 |

Each field says which button of the controller feeds it: 0 A, 1 B, 2 X, 3 Y, 4 L1, 5 R1, 6 L2, 7 R2. Values 8-15 are reserved
and leave the button as it is. `76543210` is "no change" on purpose: in a profile it cancels the common map.

### Sticks

Which axes move the d-pad, for games with digital controls. **While the game uses the axes as analog** (input `stick_analog`
at 1) none of them turns into the d-pad, whatever this entry says. A common map therefore cannot spoil a game with a
steering wheel or an analog lever.

| Bit | 7 | 3 | 2 | 1 | 0 |
|---|---|---|---|---|---|
| | the entry is used | right Y | right X | left Y | left X |

`81` is only the X axis of the left stick (the steering wheel of World Rally with the N64 controller), `83` the whole left
stick and `80` none. Without an entry the core decides: both axes of the left stick on digital controllers, and those in
`stick_dpad` on analog ones.

## Rules for tools

- **A map is always one to one.** A button of the controller cannot be given to two of the core: say so and refuse it.
- **Skipping a button** leaves it as it was. If its own one was given to another, it gets the one left free: with A = B alone, B
  becomes A. To find it: if button *d* is taken by *t*, try the one of *t*, and so on until a free one.
- Offer only the controllers the core supports, and the axes the controller has.
- Write the whole file, keeping what you do not know as it was, even if it is longer than 256 bytes.
- Offer nothing the core cannot do. What each one can do is in [`docs/data/cores.json`](../../docs/data/cores.json), field
  `caps`.

## How it grows without breaking anything

A configuration that works today must keep working with any future core and tool.

- **What is reserved is 0, and 0 means "as it was".** A new option takes reserved bits, and its value 0 is the old behavior.
- **Minor version:** it only adds. Cores do not check it and leave alone what they do not know.
- **Major version:** only if the meaning of something that exists changes. A core that does not know it ignores the whole file,
  which is better than reading it wrong. Tools say so and do not modify it.
- **Files may grow** up to 4 KB, the room each one has on the bridge. A core reads the first 256 bytes.
- Codes (controllers, outputs, buttons) and the profile name of a core are never reused or changed.
- `sim/run_map.sh` checks that the core of today understands a file with a newer minor version, twice as long and with
  everything reserved in use.

## Priority

1. **Settings:** those of the profile as a whole, if it has them; otherwise those of `analogizer.bin`.
2. **Buttons and sticks, controller by controller and each on its own:** the entry of the profile; if it is empty, the common
   one; if that is empty too, the default behavior.

A file shorter than 256 bytes is ignored, except for its settings. The order in which the Pocket loads the files does not
matter. A profile cannot turn Analogizer off for one core only: bit 5 at 0 means "no settings of its own".

## In your core

```toml
[snac]
button_map = true        # the default, if there are controllers
# analog = true         # the game uses the axes as such: they never become the d-pad
stick_dpad = ["lx"]      # axes that move the d-pad on analog controllers if the user says nothing

[analogizer]
profile = "my_core"      # core_my_core.bin; lower case, digits and _, up to 22
```

If the game can read the axes or the d-pad depending on a menu option, connect that option to `stick_analog`.

Choose a unique name and keep it from one version to the next, or users lose their profile. Add every item of
`data_slots.json` to `data.json`.

The map uses a single 8:1 multiplexer that goes round the 5 possible controllers. Longest delay: 44 cycles of 74.25 MHz
(0.6 µs).

## Making the files without the Toolbox

```sh
python3 tools/make_analogizer_map.py --map snes a=b x=l1 --axes n64 lx -o analogizer_map.bin
python3 tools/make_analogizer_bin.py --video ypbpr --lines 480i --snac n64 -o settings.bin
python3 tools/make_analogizer_map.py --profile "Living room N64" --settings settings.bin --map n64 x=y -o core_my_core.bin
python3 tools/make_analogizer_map.py --show core_my_core.bin
```

In `a=b`, the first is the button the core reads and the second the one pressed on the controller.
