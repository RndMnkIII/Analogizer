#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Creates or shows a controller map (analogizer_map.bin) or the profile of one core (core_<name>.bin).

  python3 tools/make_analogizer_map.py --map snes a=b x=l1 --axes n64 lx -o analogizer_map.bin
  python3 tools/make_analogizer_map.py --profile "World Rally N64" --settings analogizer.bin \\
          --map n64 x=y --axes n64 lx -o core_worldrally.bin
  python3 tools/make_analogizer_map.py --show core_worldrally.bin

In button=source, 'button' is the one the core reads and 'source' the one pressed on the controller.
The map is always one to one: a source cannot be given twice, and a button you skip takes the
source left free if its own one is taken (a=b alone also makes b=a). A controller with no buttons
gets an explicit "no change", which in a profile cancels the common map.
--axes lists the stick axes that also move the d-pad (lx ly rx ry, or none).
--from starts from an existing file. --settings copies a 4-byte file made with make_analogizer_bin.py.
"""
import argparse
import struct
import sys
from pathlib import Path

from make_analogizer_bin import SNAC

BUTTONS = ["a", "b", "x", "y", "l1", "r1", "l2", "r2"]
AXES = ["lx", "ly", "rx", "ry"]
IDENTITY = 0x76543210
SIZE = 256                       # 000 buttons, 080 settings, 0A0 name, 0C0 axes, 0FC version; the rest is 0
VERSION, MAJOR, MINOR = 0xFC, 1, 0
SETTINGS, NAME, NAME_LEN, STICKS = 0x80, 0xA0, 24, 0xC0


def one_to_one(chosen):
    """{button: source} -> the 8 sources. Skipped buttons keep theirs, or get the one left free."""
    taken = {s: d for d, s in chosen.items()}
    out = []
    for d in range(8):
        s = chosen.get(d, d)
        while d not in chosen and s in taken:
            s = taken[s]         # its source went to another button: take the one that button left
        out.append(s)
    return out


def parse(pairs):
    chosen = {}
    for p in pairs:
        dst, _, src = p.lower().partition("=")
        if dst not in BUTTONS or src not in BUTTONS:
            sys.exit(f"ERROR: '{p}' must be button=source, with {', '.join(BUTTONS)}")
        d, s = BUTTONS.index(dst), BUTTONS.index(src)
        if d in chosen:
            sys.exit(f"ERROR: {dst} is given twice")
        if s in chosen.values():
            sys.exit(f"ERROR: {src} of the controller is already used for {BUTTONS[[k for k in chosen if chosen[k] == s][0]]}")
        chosen[d] = s
    return sum(v << 4 * i for i, v in enumerate(one_to_one(chosen)))


def read(path):
    d = Path(path).read_bytes()
    if len(d) < SIZE:
        sys.exit(f"ERROR: {path} has {len(d)} bytes; cores ignore a file shorter than {SIZE}")
    if d[VERSION:VERSION + 2] != b"AM" or d[VERSION + 2] != MAJOR:
        sys.exit(f"ERROR: {path} is not a version {MAJOR} map or profile")
    return d                     # whole, even if it is longer: what is not known is kept


def show(data):
    names = {v: k for k, v in SNAC.items()}
    name = data[NAME:NAME + NAME_LEN].rstrip(bytes(1)).decode("ascii", "replace")
    s, = struct.unpack_from("<I", data, SETTINGS)
    if name or s:
        print(f"profile '{name}', settings: " + (f"0x{s:08X}" if s & 32 else "those of analogizer.bin"))
    for t, w in enumerate(struct.unpack("<32I", data[:128])):
        ax = data[STICKS + t]
        if w == 0 and not ax & 128:
            continue
        f = [w >> 4 * i & 15 for i in range(8)]
        txt = ""
        if w:
            txt = " ".join(f"{BUTTONS[i]}={BUTTONS[v] if v < 8 else 'reserved'}" for i, v in enumerate(f) if v != i) or "no change"
            if sorted(f) != list(range(8)):
                txt += "  (NOT one to one)"
        if ax & 128:
            txt += "  d-pad from: " + (" ".join(x for i, x in enumerate(AXES) if ax >> i & 1) or "no axis")
        print(f"0x{t:02X} {names.get(t, '-'):<20} {txt.strip()}")


def controller(name):
    if name not in SNAC or name == "none":
        sys.exit(f"ERROR: unknown controller '{name}'")
    return SNAC[name]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--map", nargs="+", action="append", default=[], metavar="CONTROLLER [BUTTON=SOURCE]",
                    help=f"controllers: {', '.join(k for k in SNAC if k != 'none')}")
    ap.add_argument("--axes", nargs="+", action="append", default=[], metavar="CONTROLLER AXIS")
    ap.add_argument("--from", dest="base")
    ap.add_argument("--profile", metavar="NAME", help="name of the profile of one core, for the user")
    ap.add_argument("--settings", metavar="FILE", help="analogizer.bin with the settings of this core")
    ap.add_argument("--show", metavar="FILE")
    ap.add_argument("-o", "--out", default="analogizer_map.bin")
    a = ap.parse_args()
    if a.show:
        show(read(a.show))
        return
    data = bytearray(read(a.base)) if a.base else bytearray(SIZE)
    if not a.base:
        data[VERSION:VERSION + 4] = b"AM" + bytes((MAJOR, MINOR))
    for name, *pairs in a.map:
        struct.pack_into("<I", data, 4 * controller(name), parse(pairs))
    for name, *axes in a.axes:
        axes = [] if axes == ["none"] else [x.lower() for x in axes]
        if not set(axes) <= set(AXES):
            sys.exit(f"ERROR: axes are {', '.join(AXES)} or none")
        data[STICKS + controller(name)] = 128 | sum(1 << AXES.index(x) for x in set(axes))
    if a.profile is not None:
        name = a.profile.encode("ascii", "replace")
        if len(name) > NAME_LEN or b"?" in name:
            sys.exit(f"ERROR: the name takes up to {NAME_LEN} ASCII characters")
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
