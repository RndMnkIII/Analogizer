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

## 1.0.2 - 2026-12-27

### Fixed

- **PSX multitap:** reverts the 1.0.1 change (`42h` at each slot block). The reader without it was tested on hardware and reads the
  four controllers; 1.0.1 was never tested on hardware and was not needed.

## 1.0.1 - 2026-12-27

### Fixed

- **PSX multitap:** the long read now sends `42h` at the start of each slot block (bytes 3, 11, 19 and 27) instead of `00h`.
  Measurements on an SCPH-1070 ([psx-spx PR 218](https://github.com/psx-spx/psx-spx.github.io/pull/218)) show that with `00h`
  one long reply is followed by garbage. The test bench now checks these bytes. Verified in simulation, not on hardware.

**Updating a core:** generate it again with `tools/analogizer_gen.py`, or replace `rtl/snac/snac_psx_multitap.sv`.

## 1.0.0 - 2026-12-26

First numbered version: the modular framework (TOML description and generator, SNAC readers, video outputs and
`analogizer.bin` configuration), with player assignments 0-5 as Analogizer Toolbox writes them.
