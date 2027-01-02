#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Analogizer framework generator.

Usage:  python3 tools/analogizer_gen.py my_core.toml -o output/path

Reads the configuration, checks that it is feasible and writes the SV wrapper
(module 'analogizer'), the timing table, the .qip, the .sdc and the fragments
for core_top.sv, data.json and interact.json.  Standard library only
(Python 3.11 or later).
"""
import argparse
import json
import math
import os
import re
import shutil
import sys
from pathlib import Path

try:
    import tomllib
except ModuleNotFoundError:
    sys.exit("Python 3.11 or later is required (tomllib module).")

FW = Path(__file__).resolve().parent.parent
FSC_NTSC = 315e6 / 88            # 3.579545 MHz
FSC_PAL = 4433618.75

VIDEO_MODES = ["rgbs", "rgsb", "ypbpr", "yc", "scandoubler", "480i", "480p", "vga"]
DEVICES = ["db15", "nes", "snes", "pce", "pce_multitap", "sms", "psx",
           "psx_multitap", "guncon", "n64", "ps2"]
#           pixel clock, htot_min, hsync, DE start, width, vtot, vsync, V start, height, pol, aspect
HD = {
    "800x600": (40.0e6, 1056, 128, 216, 800, 628, 4, 27, 600, True, 4 / 3),
    "1024x768": (65.0e6, 1344, 136, 296, 1024, 806, 6, 35, 768, False, 4 / 3),
    "720p": (74.25e6, 1650, 40, 260, 1280, 750, 5, 25, 720, True, 16 / 9),
}


class ConfigError(Exception):
    pass


def need(cond, msg):
    if not cond:
        raise ConfigError(msg)


def aspect_value(text):
    try:
        a, b = str(text).split(":")
        return float(a) / float(b)
    except (ValueError, ZeroDivisionError):
        raise ConfigError(f"aspect must look like '4:3', not '{text}'")


def load(path):
    with open(path, "rb") as f:
        c = tomllib.load(f)
    known = {"core", "game", "video", "snac", "analogizer"}
    need(set(c) <= known, f"unknown sections: {sorted(set(c) - known)}")
    for s in ("core", "game", "video"):
        need(s in c, f"missing section [{s}]")
    keys = {
        "core": {"name", "sys_clock_hz", "video_clock_hz"},
        "game": {"width", "height", "pixel_clock_hz", "refresh_hz", "aspect", "vertical"},
        "video": {"modes", "hd", "rotation", "overscan_percent", "colorburst"},
        "snac": {"devices", "n64_players", "n64_stick_dpad", "stick_dpad", "analog", "code_sms", "code_psx_multitap",
                 "code_psx_multitap_analog", "gun_x_org", "gun_y_org", "button_map"},
        "analogizer": {"honor_enable", "config_address", "menu", "profile"},
    }
    for s, k in keys.items():
        extra = set(c.get(s, {})) - k
        need(not extra, f"unknown keys in [{s}]: {sorted(extra)}")
    return c


def build(c):
    warn = []
    core, game, video = c["core"], c["game"], c["video"]
    snac, an = c.get("snac", {}), c.get("analogizer", {})

    for k in ("sys_clock_hz",):
        need(k in core, f"missing core.{k}")
    for k in ("width", "height", "pixel_clock_hz", "refresh_hz"):
        need(k in game, f"missing game.{k}")

    modes = video.get("modes", [])
    bad = [m for m in modes if m not in VIDEO_MODES]
    need(not bad, f"unknown video.modes: {bad}. Valid: {VIDEO_MODES}")
    devs = snac.get("devices", [])
    bad = [d for d in devs if d not in DEVICES]
    need(not bad, f"unknown snac.devices: {bad}. Valid: {DEVICES}")

    hd = video.get("hd")
    f_sys = int(core["sys_clock_hz"])
    f_vo = int(core.get("video_clock_hz", f_sys))
    fps = float(game["refresh_hz"])
    fpix = float(game["pixel_clock_hz"])
    w, h = int(game["width"]), int(game["height"])
    aspect = aspect_value(game.get("aspect", "4:3"))
    need(16 <= w <= 512 and 16 <= h <= 512, "game.width/height must be between 16 and 512")

    rot = bool(video.get("rotation", False))
    ovs = float(video.get("overscan_percent", 0))
    need(0 <= ovs <= 20, "overscan_percent must be between 0 and 20")

    if hd:
        need(hd in HD, f"video.hd must be one of {list(HD)}")
        need(not modes, "HD profile: leave video.modes = [] (an HD bitstream cannot also "
                        "give 15/31 kHz modes; generate a second configuration)")
        f_need = HD[hd][0]
        need(abs(f_vo - f_need) / f_need < 0.005,
             f"{hd} needs core.video_clock_hz = {int(f_need)} (second PLL clock)")
        warn.append(f"{hd}: {f_need / 1e6:g} MHz pixel clock through the cartridge port NOT TESTED "
                    "on hardware. Check timing closure and the picture before distributing.")
    else:
        need(modes, "video.modes is empty")
        need(f_vo == f_sys, "In the CRT profile video_clock_hz must equal sys_clock_hz "
                            "(the native path samples the game's ce_pix)")

    en = {
        "EN_NATIVE": any(m in modes for m in ("rgbs", "rgsb", "ypbpr", "yc", "scandoubler")),
        "EN_DOUBLER": "scandoubler" in modes,
        "EN_YPBPR": "ypbpr" in modes,
        "EN_YC": "yc" in modes,
        "EN_480I": "480i" in modes,
        "EN_480P": "480p" in modes,
        "EN_VESA": "vga" in modes or bool(hd),
    }
    en["EN_FB"] = en["EN_480I"] or en["EN_480P"] or en["EN_VESA"]
    en["EN_ROTATE"] = rot
    need(not rot or en["EN_FB"], "rotation = true requires 480i, 480p, vga or hd (there is no rotated 240p "
                                 "and no rotation with the scandoubler)")
    if en["EN_480P"]:
        need(en["EN_YPBPR"], "480p is only offered with ypbpr output")
    if en["EN_DOUBLER"]:
        need(f_vo / fpix >= 4, "scandoubler: video_clock_hz must be >= 4 x pixel_clock_hz")
        if abs(f_vo / fpix - round(f_vo / fpix)) > 0.01:
            warn.append("scandoubler: the video clock is not an integer multiple of the pixel clock; "
                        "columns may be uneven.")
    if en["EN_NATIVE"] and not (15000 < fps * 262 < 16500):
        warn.append(f"refresh_hz = {fps:g}: check that the game's native raster is 15 kHz.")
    if not 59.0 <= fps <= 61.0:
        warn.append(f"The game runs at {fps:g} Hz. NTSC is 59.94 Hz: 480i/480p/Y-C inherit that rate "
                    "and some TVs or capture devices will not accept it.")
    if en["EN_YC"] and f_vo < 28_000_000:
        warn.append("Y/C: below ~28 MHz the color subcarrier is very coarsely sampled.")

    # ------------------------------------------------------------ tiempos
    def cyc(us, f=f_vo):
        return int(round(us * 1e-6 * f))

    lat = math.ceil(75e-9 * f_sys)
    if en["EN_FB"]:
        need(f_sys / fpix >= lat + 3,
             f"PSRAM: each write takes {lat + 3} cycles and there are only {f_sys / fpix:.1f} per pixel. "
             "Raise sys_clock_hz.")

    table = {}
    line15, line31 = 1 / 15734.264e-6 / 1.0, 1 / 31468.53e-6 / 1.0   # us
    scr43 = 4 / 3
    if en["EN_480I"]:
        div = max(2, round(f_vo / 13.07e6))
        fp = f_vo / div
        table["480i"] = dict(mode=0, il=1, vesa=0, ticks=525, div=div, hs_w=cyc(4.7), eq_w=cyc(2.3),
                             broad_w=cyc(27.08), vs_first=0, vs_n=6, hs_pos=0, vs_pos=0,
                             de_x=round(9.26e-6 * fp), de_w=round(52.66e-6 * fp),
                             v_first0=21, v_first1=284, v_n=240, V=480, screen=scr43,
                             line_s=line15 * 1e-6)
    if en["EN_480P"]:
        div = max(1, round(f_vo / 26.13e6))
        fp = f_vo / div
        table["480p"] = dict(mode=1, il=0, vesa=0, ticks=525, div=div, hs_w=cyc(2.35), eq_w=cyc(2.3),
                             broad_w=cyc(line31 - 2.35), vs_first=6, vs_n=6, hs_pos=0, vs_pos=0,
                             de_x=round(4.44e-6 * fp), de_w=round(26.67e-6 * fp),
                             v_first0=42, v_first1=42, v_n=480, V=480, screen=scr43,
                             line_s=1 / (fps * 525))
    if "vga" in modes:
        div = max(1, round(f_vo / 25.175e6))
        fp = f_vo / div
        if abs(fp - 25.175e6) / 25.175e6 > 0.08:
            warn.append(f"VGA 640x480: the pixel clock is {fp / 1e6:.2f} MHz (nominal 25.175); "
                        "the width in pixels changes, the timings are kept.")
        table["vga"] = dict(mode=2, il=0, vesa=1, ticks=525, div=div, hs_w=cyc(3.81), eq_w=cyc(2.3),
                            broad_w=cyc(3.81), vs_first=0, vs_n=2, hs_pos=0, vs_pos=0,
                            de_x=round(5.66e-6 * fp), de_w=round(25.42e-6 * fp),
                            v_first0=35, v_first1=35, v_n=480, V=480, screen=scr43,
                            line_s=1 / (fps * 525))
    if hd:
        pf, htot, hs, dex, dew, vtot, vsn, vfirst, vn, pos, screen = HD[hd]
        real_htot = f_vo / (fps * vtot)
        need(real_htot >= dex + dew + 8,
             f"{hd} at {fps:g} Hz: the line ({real_htot:.0f} px) does not cover the active area. "
             "Lower the resolution.")
        if abs(real_htot - htot) / htot > 0.03:
            warn.append(f"{hd} at {fps:g} Hz: htotal = {real_htot:.0f} (VESA {htot}). "
                        "It is genlocked to the game; the monitor may reject it.")
        table["hd"] = dict(mode=2, il=0, vesa=1, ticks=vtot, div=1, hs_w=hs, eq_w=hs, broad_w=hs,
                           vs_first=0, vs_n=vsn, hs_pos=int(pos), vs_pos=int(pos), de_x=dex, de_w=dew,
                           v_first0=vfirst, v_first1=vfirst, v_n=vn, V=vn, screen=screen,
                           line_s=1 / (fps * vtot))

    # ------------------------------------------------------------ colocacion y ancho de banda
    for name, t in table.items():
        t["place"] = {}
        for r in ([0, 1] if rot else [0]):
            a = 1 / aspect if r else aspect
            sw, sh = (h, w) if r else (w, h)
            H, V = t["de_w"], t["V"]
            if a <= t["screen"]:
                ih, iw = V, H * a / t["screen"]
            else:
                iw, ih = H, V * t["screen"] / a
            iw = int(round(iw * (1 - ovs / 100)))
            ih = int(round(ih * (1 - ovs / 100))) & ~1
            sx, sy = int(round(sw * 65536 / iw)), int(round(sh * 65536 / ih))
            need(sx < 4 * 65536 and sy < 4 * 65536, f"{name}: downscaling exceeds 4x")
            t["place"][r] = dict(img_x=(H - iw) // 2, img_w=iw, img_y=(V - ih) // 2, img_h=ih,
                                 step_x=sx, step_y=sy)
            lines = ih // 2 if t["il"] else ih
            row_s = (sw * (lat + 3) + 8) / f_sys
            avail = t["line_s"] * max(1.0, lines / sh)
            need(row_s <= 0.95 * avail,
                 f"{name}{' rotated' if r else ''}: reading a row of {sw} px takes {row_s * 1e6:.1f} us and "
                 f"there are {avail * 1e6:.1f} us. Raise sys_clock_hz, crop the source or drop that mode.")
            t["place"][r]["load"] = row_s / avail

    cb = video.get("colorburst")
    if cb is None:
        cb = [cyc(0.842), cyc(4.152), cyc(4.994)]
    if en["EN_YC"]:
        need(len(cb) == 3 and cb[0] < 128 and cb[1] < 1024 and cb[2] < 1024,
             "video.colorburst = [start<128, ntsc_end<1024, pal_end<1024]")
    else:
        cb = [0, 0, 0]

    # ------------------------------------------------------------ SNAC
    sen = {f"EN_{d.upper()}": d in devs for d in DEVICES if d != "pce_multitap" and d != "psx_multitap"}
    sen["EN_PCE_MTAP"] = "pce_multitap" in devs
    sen["EN_PSX_MTAP"] = "psx_multitap" in devs
    need("guncon" not in devs or "psx" in devs, "guncon needs psx in snac.devices")
    n64p = int(snac.get("n64_players", 4))
    need(1 <= n64p <= 4, "n64_players must be between 1 and 4")
    codes = [int(snac.get("code_sms", 0x16)), int(snac.get("code_psx_multitap", 0x17)),
             int(snac.get("code_psx_multitap_analog", 0x18))]
    used = {0, 1, 2, 3, 4, 5, 6, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21}
    need(len(set(codes)) == 3 and all(0 < x < 32 and x not in used for x in codes),
         "own SNAC codes must be different, below 32 and unused (not 0-6, 9, 0xB-0x15)")
    if "sms" in devs:
        warn.append("SMS: Up/Down share bank1 with the video clock and the DAC blue. The bank "
                    "is reversed once per line during the front porch: check on your CRT that no "
                    "artifacts appear.")
    if "psx_multitap" in devs:
        warn.append("PSX multitap: new reader, verified in simulation only. Needs a controller in "
                    "slot A.")
    if "ps2" in devs:
        warn.append("PS/2: needs the specific SNAC adapter; keyboard and controller are frozen "
                    "while the mouse is being set up.")
    if "psx" in devs:
        warn.append("dualshock_controller.v (K. Degawa) is freeware for NON-commercial use.")
    if "n64" in devs:
        warn.append("N64: do not connect N64 pads to cores that do not support them.")

    menu = bool(an.get("menu", False))
    need(not menu or en["EN_FB"], "analogizer.menu = true needs 480i, 480p or vga in video.modes")
    if en["EN_VESA"] and not hd and modes != ["vga"] and not menu:
        warn.append("VGA 640x480 has no code in analogizer.bin: set analogizer.menu = true to offer it in the core "
                    "menu, or drop \"vga\" from video.modes to save logic.")
    rate_ok = 57 <= fps < 62
    if rate_ok and abs(fps - 60000 / 1001) > 0.005:
        warn.append(f"the game runs at {fps:g} Hz: connect refresh_std and change the clock to reach 59.94 Hz. "
                    "If you leave it unconnected, say in your documentation that the rate is always the original.")

    axes = snac.get("stick_dpad", [])
    need(isinstance(axes, list) and set(axes) <= {"lx", "ly", "rx", "ry"}, "snac.stick_dpad is a list of lx, ly, rx, ry")
    stick = sum(1 << i for i, x in enumerate(("lx", "ly", "rx", "ry")) if x in axes)
    analog = bool(snac.get("analog", False))
    need(not (analog and axes), "snac.analog = true: the game uses the axes as such, leave stick_dpad out")
    profile = an.get("profile", "")
    need(isinstance(profile, str) and re.fullmatch(r"[a-z0-9_]{0,22}", profile),
         "analogizer.profile: lower case letters, digits and _, 22 at most (the Pocket allows 31 in a file name)")
    if not profile:
        warn.append("no analogizer.profile: this core will not have its own profile, only the common settings.")

    cfg_addr = int(an.get("config_address", 0xF7))
    return dict(
        name=core.get("name", "core"), f_sys=f_sys, f_vo=f_vo, lat=lat, w=w, h=h, en=en, sen=sen,
        devs=devs, modes=modes, hd=hd, rot=rot, table=table, cb=cb, warn=warn, codes=codes, n64p=n64p,
        n64dpad=bool(snac.get("n64_stick_dpad", False)), gunx=int(snac.get("gun_x_org", 82)),
        guny=int(snac.get("gun_y_org", 21)), honor=bool(an.get("honor_enable", False)), cfg_addr=cfg_addr,
        menu=menu, rate_ok=rate_ok, bmap=bool(snac.get("button_map", bool(devs))),
        profile=profile, stick=stick, analog=analog,
        ntsc_inc=round(FSC_NTSC * 2 ** 40 / f_vo), pal_inc=round(FSC_PAL * 2 ** 40 / f_vo),
        line_length=w,
    )


# ==================================================================== output
FIELDS = [("il", 1), ("vesa", 1), ("ticks", 11), ("div", 4), ("hs_w", 13), ("eq_w", 13),
          ("broad_w", 13), ("vs_first", 11), ("vs_n", 11), ("hs_pos", 1), ("vs_pos", 1), ("de_x", 12),
          ("de_w", 12), ("v_first0", 11), ("v_first1", 11), ("v_n", 11)]
PLACE = [("img_x", 12), ("img_w", 12), ("img_y", 11), ("img_h", 11), ("step_x", 18), ("step_y", 18)]
BANNER = "// GENERATED by tools/analogizer_gen.py - do not edit\n"


def gen_modes(p):
    ports = ["    input  wire [1:0]  mode", "    input  wire        rot"]
    ports += [f"    output reg  [{n - 1}:0]  {k}" for k, n in FIELDS + PLACE]
    out = [BANNER, "`default_nettype none\nmodule analogizer_modes (\n", ",\n".join(ports), "\n);\n"]

    def assign(t, r, ind):
        pl = t["place"][r]
        vals = [f"{k} = {n}'d{t[k]};" for k, n in FIELDS] + [f"{k} = {n}'d{pl[k]};" for k, n in PLACE]
        return "".join(f"{ind}{v}\n" for v in vals)

    out.append("    always @* begin\n")
    zero = "".join(f"        {k} = {n}'d0;\n" for k, n in FIELDS + PLACE)
    out.append(zero)
    out.append("        case (mode)\n")
    by_mode = {t["mode"]: (name, t) for name, t in p["table"].items()}
    for m, (name, t) in sorted(by_mode.items()):
        out.append(f"        2'd{m}: begin // {name}\n")
        if 1 in t["place"]:
            out.append("            if (rot) begin\n" + assign(t, 1, " " * 16))
            out.append("            end else begin\n" + assign(t, 0, " " * 16) + "            end\n")
        else:
            out.append(assign(t, 0, " " * 12))
        out.append("        end\n")
    out.append("        default: ;\n        endcase\n    end\nendmodule\n`default_nettype wire\n")
    return "".join(out)


def parameters(p):
    b = lambda v: "1'b1" if v else "1'b0"
    e = p["en"]
    modes_mask = f"3'b{int(e['EN_VESA'])}{int(e['EN_480P'])}{int(e['EN_480I'])}"
    pr = [("CLK_HZ", p["f_sys"]), ("CONFIG_ADDR", f"8'h{p['cfg_addr']:02X}"), ("HONOR_ENABLE", b(p["honor"]))]
    pr += [(k, b(e[k])) for k in ("EN_NATIVE", "EN_DOUBLER", "EN_YPBPR", "EN_YC", "EN_FB", "EN_ROTATE")]
    pr += [("RATE_IN_RANGE", b(p["rate_ok"])), ("EN_MODES", modes_mask), ("SRC_W", p["w"]), ("SRC_H", p["h"]), ("PSRAM_LAT", p["lat"]),
           ("LINE_LENGTH", p["line_length"]), ("NTSC_PHASE_INC", f"40'd{p['ntsc_inc']}"),
           ("PAL_PHASE_INC", f"40'd{p['pal_inc']}"),
           ("COLORBURST_RANGE", "{7'd%d, 10'd%d, 10'd%d}" % tuple(p["cb"]))]
    pr += [(k, b(v)) for k, v in p["sen"].items()]
    pr += [("N64_PADS", p["n64p"]), ("N64_STICK_DPAD", b(p["n64dpad"])), ("STICK_DPAD", f"4'b{p['stick']:04b}"), ("EN_MAP", b(p["bmap"])), ("EN_PROFILE", b(p["profile"])),
           ("CODE_SMS", f"5'h{p['codes'][0]:02X}"), ("CODE_PSXM", f"5'h{p['codes'][1]:02X}"),
           ("CODE_PSXM_A", f"5'h{p['codes'][2]:02X}"), ("GUN_X_ORG", p["gunx"]), ("GUN_Y_ORG", p["guny"])]
    return pr


def ports_of_top():
    """Reads the port list of analogizer_top.sv so that the wrapper cannot drift out of sync."""
    text = (FW / "rtl" / "analogizer_top.sv").read_text()
    body = text[text.index(")(\n") + 3:text.index("\n);\n")]
    decls, names, last = [], [], None
    for raw in body.split("\n"):
        line = raw.split("//")[0].strip().rstrip(",")
        if not line:
            continue
        toks = line.replace(",", " , ").split()
        if toks[0] in ("input", "output", "inout"):
            head = line[:line.rindex("]") + 1] if "]" in line else " ".join(
                t for t in toks if t in ("input", "output", "inout", "wire", "reg", "signed"))
            rest = line[len(head):] if "]" in line else " ".join(
                t for t in toks if t not in ("input", "output", "inout", "wire", "reg", "signed"))
            head = " ".join(head.replace(" reg ", " wire ").split())
            last = head
        else:
            head, rest = last, line
        for n in rest.split(","):
            n = n.strip()
            if n:
                decls.append(f"    {head} {n}")
                names.append(n)
    return decls, names


def gen_wrapper(p):
    decls, names = ports_of_top()
    params = ",\n".join(f"        .{k}({v})" for k, v in parameters(p))
    conns = ",\n".join(f"        .{n}({n})" for n in names)
    return (BANNER + "`default_nettype none\nmodule analogizer (\n" + ",\n".join(decls) + "\n);\n"
            "    analogizer_top #(\n" + params + "\n    ) u_top (\n" + conns + "\n    );\nendmodule\n"
            "`default_nettype wire\n")


def files_for(p):
    e, s = p["en"], p["sen"]
    f = ["rtl/common/analogizer_sync.sv", "rtl/config/analogizer_config.sv",
         "rtl/config/analogizer_file_video.sv", "rtl/analogizer_top.sv",
         "rtl/video/analogizer_mode_select.sv", "rtl/video/analogizer_video_out.sv", "rtl/vendor/sync_fix.v",
         "rtl/snac/analogizer_snac.sv", "rtl/vendor/clock_divider_fract.v"]
    opt = [
        (e["EN_FB"], ["rtl/video/analogizer_timing.sv", "rtl/video/analogizer_psram.sv", "rtl/video/analogizer_framebuffer.sv"]),
        (e["EN_DOUBLER"], ["rtl/vendor/scandoubler_2.v", "rtl/vendor/hq2x.sv", "rtl/vendor/scanlines_analogizer.v"]),
        (e["EN_YPBPR"], ["rtl/vendor/vga_out_sw.v"]),
        (e["EN_YC"], ["rtl/vendor/yc_out_legacy.sv"]),
        (s["EN_DB15"] or s["EN_NES"] or s["EN_SNES"], ["rtl/vendor/serlatch_gc.v"]),
        (s["EN_PCE"], ["rtl/vendor/pcengine_gc.v"]),
        (s["EN_PCE_MTAP"], ["rtl/vendor/pcengine_game_controller_multitap.v"]),
        (s["EN_PSX"], ["rtl/vendor/analogizer_psx.sv", "rtl/vendor/dualshock_controller.v"]),
        (s["EN_GUNCON"], ["rtl/vendor/guncon_sio.sv", "rtl/vendor/analogizer_guncon.sv"]),
        (s["EN_PSX_MTAP"], ["rtl/snac/snac_psx_multitap.sv"]),
        (s["EN_SMS"], ["rtl/snac/snac_sms.sv"]),
        (p["bmap"], ["rtl/snac/analogizer_button_map.sv"]),
        (s["EN_N64"], ["rtl/vendor/analogizer_n64.sv"]),
        (s["EN_PS2"], ["rtl/vendor/debounce.vhd", "rtl/vendor/ps2_keyboard.vhd", "rtl/vendor/ps2_mouse.sv"]),
    ]
    for on, lst in opt:
        if on:
            f += lst
    return f


def gen_qip(p, out):
    rel = os.path.relpath(FW, out).replace(os.sep, "/")
    kind = {".sv": "SYSTEMVERILOG_FILE", ".v": "VERILOG_FILE", ".vhd": "VHDL_FILE"}
    lines = ["# GENERATED by tools/analogizer_gen.py"]
    entry = 'set_global_assignment -name {} [file join $::quartus(qip_path) "{}"]'
    for f in files_for(p):
        lines.append(entry.format(kind[Path(f).suffix], f"{rel}/{f}"))
    for f in ["analogizer.sv"] + (["analogizer_modes.sv"] if p["en"]["EN_FB"] else []):
        lines.append(entry.format("SYSTEMVERILOG_FILE", f))
    lines.append(entry.format("SDC_FILE", "analogizer.sdc"))
    return "\n".join(lines) + "\n"


def lst(name, i, addr, options):
    return {"name": name, "id": i, "type": "list", "enabled": True, "persist": True,
            "address": f"0x{addr:08X}", "defaultval": 0,
            "options": [{"value": v, "name": n} for v, n in options]}


def gen_interact(p):
    base = p["cfg_addr"] << 24
    out = []
    fmts = [(0, "Analogizer.bin")]
    if "480i" in p["table"]:
        fmts.append((1, "480i"))
    if "480p" in p["table"]:
        fmts.append((2, "480p (YPbPr)"))
    if "vga" in p["table"]:
        fmts.append((3, "SVGA 640x480"))
    if p["menu"] and not p["hd"] and len(fmts) > 1:
        out.append(lst("Analog format", 200, base + 4, fmts))
    if p["rot"] and (p["menu"] or p["hd"]):
        out.append(lst("Analog rotate", 201, base + 8, [(0, "Off" if p["hd"] else "Analogizer.bin"), (1, "90 CW"), (2, "90 CCW")]))
    extra = []
    if "sms" in p["devs"]:
        extra.append((p["codes"][0], "SMS (switch A)"))
    if "psx_multitap" in p["devs"]:
        extra += [(p["codes"][1], "PSX multitap"), (p["codes"][2], "PSX multitap ana")]
    if extra:
        out.append(lst("SNAC override", 203, base + 16, [(0, "analogizer.bin")] + extra))
    return json.dumps(out, indent=4) + "\n"


def gen_slot(p):
    def slot(name, i, parameters, filename, offset):
        return {"name": name, "id": i, "required": False, "parameters": parameters, "filename": filename,
                "extensions": ["bin"], "address": f"0x{(p['cfg_addr'] << 24) + offset:08X}", "nonvolatile": False}
    out = [slot("Analogizer config", 10, "0x1000000", "analogizer.bin", 0)]
    if p["bmap"]:
        out.append(slot("Analogizer buttons", 11, "0x1000000", "analogizer_map.bin", 0x1000))
    if p["profile"]:
        out.append(slot("Core profile", 12, "0x1000000", f"core_{p['profile']}.bin", 0x2000))
    return json.dumps(out, indent=4) + "\n"


def gen_hook(p):
    _, names = ports_of_top()
    special = {
        "clk_74a": "clk_74a", "clk": "clk_sys", "clk_vo": "clk_video_out" if p["hd"] else "clk_sys",
        "reset_n": "reset_n", "pll_locked": "pll_core_locked",
        "bridge_endian_little": "bridge_endian_little", "bridge_addr": "bridge_addr",
        "bridge_rd": "bridge_rd", "bridge_wr": "bridge_wr", "bridge_wr_data": "bridge_wr_data",
        "bridge_rd_hit": "analogizer_rd_hit", "bridge_rd_data": "analogizer_rd_data",
        "ce_pix": "core_ce_pix", "r": "core_r", "g": "core_g", "b": "core_b", "hs": "core_hs",
        "vs": "core_vs", "hblank": "core_hblank", "vblank": "core_vblank",
        "stick_analog": "1'b1" if p["analog"] else "1'b0", "gun_game": "1'b0", "gun_cal_btn": "1'b0", "gun_adj_btn": "5'd0",
        "cram0_ce_n": "cram0_ce0_n", "cram1_ce_n": "cram1_ce0_n",
    }
    for i in range(1, 5):
        for k in ("key", "joy"):
            special[f"p{i}_{k}"] = f"analogizer_p{i}_{k}"
    conns = ",\n".join(f"    .{n:<24}({special.get(n, n if n.startswith(('cont', 'cart', 'cram')) else '')})"
                       for n in names)
    words = "\n".join(f"wire [31:0] analogizer_p{i}_key, analogizer_p{i}_joy;" for i in range(1, 5))
    return f"""{BANNER}// Fragment for core_top.sv. Replace clk_sys and the core_* names with your core's.
// 1) Remove from core_top the template assignments to cart_tran_*, cart_pin30_pwroff_reset
//    and cram0_*/cram1_*, and set "cartridge_adapter": 0 in core.json.

wire        analogizer_rd_hit;
wire [31:0] analogizer_rd_data;
{words}

analogizer u_analogizer (
{conns}
);

// PSRAM pins the framework does not drive (asynchronous mode)
assign cram0_clk = 1'b0;  assign cram0_cre = 1'b0;  assign cram0_ce1_n = 1'b1;
assign cram0_ub_n = 1'b0; assign cram0_lb_n = 1'b0;
assign cram1_clk = 1'b0;  assign cram1_cre = 1'b0;  assign cram1_ce1_n = 1'b1;
assign cram1_ub_n = 1'b0; assign cram1_lb_n = 1'b0;

// 2) In the bridge_rd_data multiplexer:
//      32'h{p['cfg_addr']:02X}xxxxxx: bridge_rd_data <= analogizer_rd_data;
// 3) Use analogizer_pN_key / analogizer_pN_joy where you used contN_key / contN_joy
//    (they are in clk_74a, like the originals).
// 4) Pocket screen: rgb = pocket_blank_screen ? 24'd0 : {{core_r, core_g, core_b}};
// 5) GunCon (optional): the gun sync goes out on port_tran_so as open drain:
//      assign port_tran_so     = gun_sync_low ? 1'b0 : 1'bz;
//      assign port_tran_so_dir = gun_sync_low;
// 6) Refresh rate (optional, clk_74a): refresh_std = 1 asks for 59.94 Hz. Latch it once the data slots
//    are loaded, with the game in reset, and choose the PLL setting with it.
"""


def gen_report(p):
    r = [f"# Generation report: {p['name']}", "",
         f"- System clock {p['f_sys'] / 1e6:.6f} MHz, DAC clock {p['f_vo'] / 1e6:.6f} MHz",
         f"- Source {p['w']}x{p['h']}; PSRAM latency {p['lat']} cycles",
         f"- Video: {', '.join(p['modes']) or p['hd']}; rotation: {'yes' if p['rot'] else 'no'}",
         f"- SNAC: {', '.join(p['devs']) or 'none'}"]
    if p["en"]["EN_YC"]:
        r.append(f"- Y/C: PHASE_INC NTSC {p['ntsc_inc']}, PAL {p['pal_inc']}, burst {p['cb']}")
    if p["table"]:
        r += ["", "| Mode | div | active pixels | lines | picture (not rotated) | picture (rotated) | PSRAM load |",
              "|---|---|---|---|---|---|---|"]
        for name, t in p["table"].items():
            a, b = t["place"][0], t["place"].get(1)
            load = max(x["load"] for x in t["place"].values())
            r.append(f"| {name} | {t['div']} | {t['de_w']} | {t['V']} | {a['img_w']}x{a['img_h']} | "
                     + (f"{b['img_w']}x{b['img_h']}" if b else "-") + f" | {load * 100:.0f} % |")
    r += ["", "## Warnings", ""] + ([f"- {w}" for w in p["warn"]] or ["- none"])
    return "\n".join(r) + "\n"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("config")
    ap.add_argument("-o", "--out", required=True)
    a = ap.parse_args()
    try:
        p = build(load(a.config))
    except (ConfigError, tomllib.TOMLDecodeError, OSError) as e:
        sys.exit(f"ERROR: {e}")
    out = Path(a.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    files = {"analogizer.sv": gen_wrapper(p), "analogizer.qip": gen_qip(p, out),
             "core_top_hook.sv": gen_hook(p), "interact_variables.json": gen_interact(p),
             "data_slots.json": gen_slot(p), "REPORT.md": gen_report(p)}
    if p["en"]["EN_FB"]:
        files["analogizer_modes.sv"] = gen_modes(p)
    else:
        (out / "analogizer_modes.sv").unlink(missing_ok=True)
    for name, text in files.items():
        (out / name).write_text(text)
    shutil.copy(FW / "rtl" / "analogizer.sdc", out / "analogizer.sdc")
    for w in p["warn"]:
        print(f"WARNING: {w}", file=sys.stderr)
    print(f"Generated in {out}: {', '.join(sorted(files))}, analogizer.sdc")


if __name__ == "__main__":
    main()
