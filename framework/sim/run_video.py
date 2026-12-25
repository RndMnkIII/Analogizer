#!/usr/bin/env python3
# Simulates frame buffer + raster with the timings analogizer_gen.py generates for every
# example that uses a frame buffer.   python3 sim/run_video.py [example.toml ...]
import subprocess, sys
from pathlib import Path

FW = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(FW / "tools"))
import analogizer_gen as g

cfgs = sys.argv[1:] or sorted(str(p) for p in (FW / "examples").glob("*.toml"))
for cfg in cfgs:
    p = g.build(g.load(cfg))
    if not p["en"]["EN_FB"]:
        continue
    name = Path(cfg).stem
    gen = FW / "build" / name
    subprocess.run([sys.executable, str(FW / "tools/analogizer_gen.py"), cfg, "-o", str(gen)],
                   check=True, capture_output=True)
    fpix = float(g.load(cfg)["game"]["pixel_clock_hz"])
    pixdiv = round(p["f_sys"] / fpix)
    htot = max(p["w"] + 40, round(p["f_sys"] / pixdiv / (59.94 * 262)))
    vtot = round(p["f_sys"] / pixdiv / htot / 59.94)
    modes = sum(1 << t["mode"] for t in p["table"].values())
    d = dict(SRC_W=p["w"], SRC_H=p["h"], LAT=p["lat"], H_TOTAL=htot, V_TOTAL=max(vtot, p["h"] + 4),
             PIXDIV=pixdiv, T_SYS=f"{1e9 / p['f_sys']:.4f}", T_VO=f"{1e9 / p['f_vo']:.4f}", MODES=modes)
    args = [f"+define+{k}={v}" for k, v in d.items()]
    if not p["hd"]:
        args.append("+define+SAME_CLOCK")
    obj = gen / "obj_video"
    src = [FW / "sim/tb_video.sv", FW / "sim/psram_model.sv", FW / "rtl/common/analogizer_sync.sv",
           FW / "rtl/video/analogizer_timing.sv", FW / "rtl/video/analogizer_psram.sv",
           FW / "rtl/video/analogizer_framebuffer.sv", gen / "analogizer_modes.sv"]
    r = subprocess.run(["verilator", "--binary", "--timing", "-j", "2", "-O3", "-Wno-fatal", "--top-module",
                        "tb", "-Mdir", str(obj), *args, *map(str, src)], capture_output=True, text=True)
    if r.returncode:
        sys.exit(r.stdout + r.stderr)
    print(f"== {name}: {p['w']}x{p['h']}, sys {p['f_sys'] / 1e6:.2f} MHz, DAC {p['f_vo'] / 1e6:.2f} MHz", flush=True)
    if subprocess.run([str(obj / "Vtb"), f"+dir={gen}"]).returncode:
        sys.exit(1)
