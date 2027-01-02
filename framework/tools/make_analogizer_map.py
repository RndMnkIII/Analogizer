#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Creates or shows a button map (analogizer_map.bin) or the profile of one core (core_<name>.bin).

  python3 tools/make_analogizer_map.py --map snes a=b b=a r2=none -o analogizer_map.bin
  python3 tools/make_analogizer_map.py --profile "World Rally N64" --settings analogizer.bin \\
          --map n64 x=y y=x -o core_worldrally.bin
  python3 tools/make_analogizer_map.py --show core_worldrally.bin

In button=source, 'button' is the one the core reads and 'source' the one pressed on the
controller. Buttons not given stay as they are. A controller with no buttons gets an explicit
"no change", which in a profile cancels the common map. --from starts from an existing file.
--settings copies a 4-byte file made with make_analogizer_bin.py into the profile.
"""
import argparse
import struct
import sys
from pathlib import Path

from make_analogizer_bin import SNAC

BUTTONS = ["a", "b", "x", "y", "l1", "r1", "l2", "r2"]
NONE = 8
IDENTITY = 0x76543210
SIZE = 128                       # the map: all of analogizer_map.bin, the start of a profile
PROFILE = 256                    # 000 map, 080 settings, 0A0 name (24 characters); the rest is 0
SETTINGS, NAME, NAME_LEN = 0x80, 0xA0, 24


def parse(pairs):
    f = list(range(8))
    for p in pairs:
        dst, _, src = p.lower().partition("=")
        if dst not in BUTTONS or src not in BUTTONS + ["none"]:
            sys.exit(f"ERROR: '{p}' must be button=source, with {', '.join(BUTTONS)} (source also none)")
        f[BUTTONS.index(dst)] = NONE if src == "none" else BUTTONS.index(src)
    return sum(v << 4 * i for i, v in enumerate(f))


def read(path):
    d = Path(path).read_bytes()
    if len(d) < SIZE:
        sys.exit(f"ERROR: {path} has {len(d)} bytes; cores ignore a file shorter than {SIZE}")
    return d


def show(data):
    words = struct.unpack("<32I", data[:SIZE])
    if len(data) >= PROFILE:
        s, = struct.unpack_from("<I", data, SETTINGS)
        print(f"profile '{data[NAME:NAME + NAME_LEN].rstrip(bytes(1)).decode('ascii', 'replace')}', settings: "
              + (f"0x{s:08X}" if s & 32 else "those of analogizer.bin"))
    names = {v: k for k, v in SNAC.items()}
    for t, w in enumerate(words):
        if w == 0:
            continue
        ch = [f"{BUTTONS[i]}={'none' if v == NONE else BUTTONS[v] if v < 8 else 'reserved'}"
              for i in range(8) if (v := w >> 4 * i & 15) != i]
        print(f"0x{t:02X} {names.get(t, '-'):<20} {' '.join(ch) or 'no change'}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", nargs="+", action="append", default=[], metavar="CONTROLLER [BUTTON=SOURCE]",
                    help=f"controllers: {', '.join(k for k in SNAC if k != 'none')}")
    ap.add_argument("--from", dest="base")
    ap.add_argument("--profile", metavar="NAME", help="make the profile of one core; the name is for the user")
    ap.add_argument("--settings", metavar="FILE", help="analogizer.bin with the settings of this core")
    ap.add_argument("--show", metavar="FILE")
    ap.add_argument("-o", "--out", default="analogizer_map.bin")
    a = ap.parse_args()
    if a.show:
        show(read(a.show))
        return
    data = bytearray(read(a.base)) if a.base else bytearray(SIZE)
    words = list(struct.unpack("<32I", data[:SIZE]))
    if a.settings and a.profile is None and len(data) < PROFILE:
        sys.exit("ERROR: --settings needs --profile")
    for name, *pairs in a.map:
        if name not in SNAC or name == "none":
            sys.exit(f"ERROR: unknown controller '{name}'")
        words[SNAC[name]] = parse(pairs)
    struct.pack_into("<32I", data, 0, *words)
    if a.profile is not None:
        name = a.profile.encode("ascii", "replace")
        if len(name) > NAME_LEN or b"?" in name:
            sys.exit(f"ERROR: the name takes up to {NAME_LEN} ASCII characters")
        data = (data + bytes(PROFILE))[:PROFILE]
        data[NAME:NAME + NAME_LEN] = name.ljust(NAME_LEN, bytes(1))
    if a.settings:
        s = Path(a.settings).read_bytes()
        if len(s) != 4 or not s[0] & 32:
            sys.exit(f"ERROR: {a.settings} is not an analogizer.bin with Analogizer on")
        data[SETTINGS:SETTINGS + 4] = s
    Path(a.out).write_bytes(data)
    print(f"{a.out}: {len(data)} bytes")
    show(data)


if __name__ == "__main__":
    main()
