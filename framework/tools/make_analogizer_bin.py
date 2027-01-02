#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Creates an analogizer.bin (4 bytes, little endian) like Analogizer Configurator does."""
import argparse
import struct

SNAC = {"none": 0, "db15": 1, "nes": 2, "snes": 3, "pce2": 4, "pce6": 5, "pce-multitap": 6,
        "db15-fast": 9, "snes-swap": 11, "ps2-nes": 12, "ps2-snes": 13, "ps2-db15": 14, "ps2": 15,
        "psx": 16, "psx-fast": 17, "psx-analog": 18, "psx-analog-fast": 19, "n64": 21,
        "sms": 22, "psx-multitap": 23, "psx-multitap-analog": 24}
VIDEO = {"rgbs": 0, "rgsb": 1, "ypbpr": 2, "yc-ntsc": 3, "yc-pal": 4, "svga": 5,
         "svga-sl25": 6, "svga-sl50": 7, "svga-sl75": 8, "svga-hq2x": 9}

LINES = {"native": 0, "480i": 1, "480p": 2}
ROTATION = {"none": 0, "cw": 1, "ccw": 2}
REFRESH = {"auto": 0, "original": 1, "standard": 2}


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--video", choices=VIDEO, default="rgbs")
    ap.add_argument("--snac", choices=SNAC, default="none")
    ap.add_argument("--assign", type=int, choices=range(6), default=0,
                    help="SNAC port -> player: 0: 1->P1, 1: 1->P2, 2: 1,2->P1,P2, 3: 1,2->P2,P1, "
                         "4: 1,2->P3,P4, 5: 1-4->P1-P4 (the values of Analogizer Toolbox)")
    ap.add_argument("--blank-pocket", action="store_true")
    ap.add_argument("--lines", choices=LINES, default="native", help="RGBS, RGsB and YPbPr only")
    ap.add_argument("--rotation", choices=ROTATION, default="none", help="needs 480i or 480p")
    ap.add_argument("--refresh", choices=REFRESH, default="auto")
    ap.add_argument("-o", "--out", default="analogizer.bin")
    a = ap.parse_args()
    word = SNAC[a.snac] | 1 << 5 | a.assign << 6 | VIDEO[a.video] << 10 | int(a.blank_pocket) << 14 \
        | LINES[a.lines] << 20 | ROTATION[a.rotation] << 22 | REFRESH[a.refresh] << 24
    with open(a.out, "wb") as f:
        f.write(struct.pack("<I", word))
    print(f"{a.out}: 0x{word:08X}")


if __name__ == "__main__":
    main()
