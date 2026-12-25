#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Crea un analogizer.bin (4 bytes, little endian) como el del Analogizer Configurator."""
import argparse
import struct

SNAC = {"none": 0, "db15": 1, "nes": 2, "snes": 3, "pce2": 4, "pce6": 5, "pce-multitap": 6,
        "db15-fast": 9, "snes-swap": 11, "ps2-nes": 12, "ps2-snes": 13, "ps2-db15": 14, "ps2": 15,
        "psx": 16, "psx-fast": 17, "psx-analog": 18, "psx-analog-fast": 19, "n64": 21,
        "sms": 22, "psx-multitap": 23, "psx-multitap-analog": 24}
VIDEO = {"rgbs": 0, "rgsb": 1, "ypbpr": 2, "yc-ntsc": 3, "yc-pal": 4, "svga": 5,
         "svga-sl25": 6, "svga-sl50": 7, "svga-sl75": 8, "svga-hq2x": 9}


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--video", choices=VIDEO, default="rgbs")
    ap.add_argument("--snac", choices=SNAC, default="none")
    ap.add_argument("--assign", type=int, choices=range(4), default=0,
                    help="0: P1->P1, 1: P1->P2, 2: P1..P4 directo, 3: P1/P2 cruzados")
    ap.add_argument("--blank-pocket", action="store_true")
    ap.add_argument("-o", "--out", default="analogizer.bin")
    a = ap.parse_args()
    word = SNAC[a.snac] | 1 << 5 | a.assign << 6 | VIDEO[a.video] << 10 | int(a.blank_pocket) << 14
    with open(a.out, "wb") as f:
        f.write(struct.pack("<I", word))
    print(f"{a.out}: 0x{word:08X}")


if __name__ == "__main__":
    main()
