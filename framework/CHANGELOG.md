# Changelog

**English** · [Español](CHANGELOG.es.md)

## Version numbers: x.y.z

| Part | Goes up with | Example |
|---|---|---|
| **z** | a bug fix | 1.0.0 → 1.0.1 |
| **y** | a minor feature (z returns to 0) | 1.0.1 → 1.1.0 |
| **x** | an evolution of the framework, such as a new way to configure it from `analogizer.bin` (y and z return to 0) | 1.4.2 → 2.0.0 |

The current version is in [`VERSION`](VERSION). Each change to the framework updates `VERSION`, both changelogs and both
READMEs. A core should record the framework version it was built with.

## 2.1.0 - 2027-01-02

### Added

- **Button map** for the SNAC controllers (A, B, X, Y, L1, R1, L2, R2) from `analogizer_map.bin`, common to all cores. One map per controller type, always one to one.
- **Sticks:** which axes move the d-pad, also per controller type. `stick_dpad` in `[snac]` is the default of the core.
  With `stick_analog` at 1 (the game uses the axes as such) none becomes the d-pad.
- **Core profiles:** `core_<name>.bin`, with its own button map, settings and name. Turned on with `profile` in
  `[analogizer]`.
- Both files carry a format version and have room to grow; compatibility rules in `docs/08_button_map_and_profiles.md`.
- `tools/make_analogizer_map.py` and `sim/run_map.sh`.

### Changed

- The generator writes `data_slots.json` (a list) instead of `data_slot.json`.

**Updating a core:** give it a `profile`, generate it again and add slots 11 and 12 to `data.json`. Without those files on
the card, everything works as in 2.0.0. Verified in simulation, not in Quartus or on hardware.

## 2.0.0 - 2027-01-02

Lines, rotation and refresh rate are configured from `analogizer.bin`, with the
[format](https://github.com/RndMnkIII/AnalogizerToolbox/blob/main/docs/analogizer-bin.md) of Analogizer Toolbox 1.2.0.

### Added

- **Lines** (bits 21:20) and **rotation** (23:22), with no options in the core menu. 480p now also works on RGBS and RGsB.
- **Refresh rate** (25:24): `refresh_std` output for the core to choose its clock. The framework does not change the rate by
  itself.
- `make_analogizer_bin.py`: options `--lines`, `--rotation` and `--refresh`.
- `sim/run_file.sh`: the 112 examples published with the format, plus the reserved value 3.

### Changed

- The *Analog format* / *Analog rotate* menu is only generated with `menu = true` in `[analogizer]`. Its value 0 now means
  "as `analogizer.bin` says"; with an older file the result is the same as before.
- VGA 640x480 needs `menu = true`, as it has no code in the file. The generator warns about it.

### Fixed

- Documentation: the bit table described assignments 2 and 3 wrongly.

**Updating a core:** generate it again with `tools/analogizer_gen.py` and remove options 200 and 201 from `interact.json`,
or set `menu = true` to keep them. `refresh_std` is a new port; unconnected, the rate is the original one.
Verified in simulation, not in Quartus or on hardware.

## 1.0.1 - 2026-12-27

### Fixed

- **PSX multitap:** the long read now sends `42h` at the start of each slot block (bytes 3, 11, 19 and 27) instead of `00h`.
  Measurements on an SCPH-1070 ([psx-spx PR 218](https://github.com/psx-spx/psx-spx.github.io/pull/218)) show that with `00h`
  one long reply is followed by garbage. The test bench now checks these bytes. Verified in simulation, not on hardware.

**Updating a core:** generate it again with `tools/analogizer_gen.py`, or replace `rtl/snac/snac_psx_multitap.sv`.

## 1.0.0 - 2026-12-26

First numbered version: the modular framework (TOML description and generator, SNAC readers, video outputs and
`analogizer.bin` configuration), with player assignments 0-5 as Analogizer Toolbox writes them.
