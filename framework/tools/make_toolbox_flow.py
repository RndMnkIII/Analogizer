#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Genera la infografia Toolbox -> analogizer.bin -> core (SVG, ES y EN)."""
from html import escape
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BG, PANEL, LINE, TEXT, MUTED = "#0a0d12", "#121820", "#243040", "#e8edf4", "#8d99ab"
BLUE, AMBER, GREEN = "#2f6bff", "#ffb300", "#3ddc97"
SANS = "'Space Grotesk','Segoe UI',Roboto,Arial,sans-serif"
MONO = "ui-monospace,Menlo,Consolas,monospace"


def draw(t):
    o = []

    def box(x, y, w, h, stroke=LINE, fill=PANEL, r=10):
        o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{stroke}" stroke-width="1.5"/>')

    def txt(x, y, s, size=15, col=TEXT, bold=False, mono=False, anchor="start"):
        o.append(f'<text x="{x}" y="{y}" font-family="{MONO if mono else SANS}" font-size="{size}" fill="{col}" '
                 f'font-weight="{700 if bold else 400}" text-anchor="{anchor}">{escape(s)}</text>')

    def arrow(x, y, label):
        o.append(f'<path d="M{x} {y} h44" stroke="{AMBER}" stroke-width="5" fill="none"/>'
                 f'<path d="M{x+42} {y-11} l16 11 -16 11z" fill="{AMBER}"/>')
        txt(x + 29, y - 20, label, 13, AMBER, True, anchor="middle")

    txt(30, 48, t["title"], 28, bold=True)
    txt(30, 76, t["sub"], 15, MUTED)
    for x, col, head, name, desc in ((30, AMBER, t["h1"], "Analogizer Toolbox", t["d1"]),
                                     (430, BLUE, t["h2"], "analogizer.bin", t["d2"]),
                                     (830, GREEN, t["h3"], t["core"], t["d3"])):
        box(x, 98, 340, 440, col)
        txt(x + 18, 126, head, 13, col, True)
        txt(x + 18, 156, name, 23, bold=True, mono=name.endswith(".bin"))
        txt(x + 18, 180, desc, 13, MUTED)
    arrow(371, 318, "START")
    arrow(771, 318, t["boot"])

    # 1. pestanas de la Toolbox
    for i, (tab, what) in enumerate(t["tabs"]):
        y = 200 + i * 46
        box(48, y, 72, 34, AMBER, BG, 6)
        txt(84, y + 22, tab, 13, AMBER, True, anchor="middle")
        txt(132, y + 22, what, 13)
    box(48, 440, 304, 40, AMBER, AMBER, 8)
    txt(200, 466, t["save"], 15, "#1a1200", True, anchor="middle")
    txt(48, 505, t["alt1"], 12, MUTED)
    txt(48, 522, t["alt2"], 12, MUTED)

    # 2. campos del fichero
    txt(448, 205, "/Assets/analogizer/common/", 13, BLUE, mono=True)
    for i, (bits, what, used) in enumerate(t["fields"]):
        y = 218 + i * 32
        box(448, y, 304, 28, LINE, BG, 5)
        txt(458, y + 19, bits, 13, BLUE if used else MUTED, True, True)
        txt(522, y + 19, what, 13, TEXT if used else MUTED)
    txt(448, 466, t["example"], 12, MUTED)
    txt(448, 490, "0x00000823  →  23 08 00 00", 15, TEXT, True, True)
    txt(448, 518, t["unused"], 12, MUTED)

    # 3. recorrido dentro del core
    for i, (a, b) in enumerate(t["chain"]):
        y = 196 + i * 68
        box(848, y, 304, 50, LINE, BG, 8)
        txt(1000, y + 21, a, 13, GREEN, True, i < 3, "middle")
        txt(1000, y + 40, b, 12, MUTED, anchor="middle")
        if i < 4:
            o.append(f'<path d="M1000 {y+52} v10 m-5 -5 l5 6 5 -6" stroke="{GREEN}" stroke-width="2" fill="none"/>')

    # pasos
    for i, s in enumerate(t["steps"]):
        x = 30 + i * 230
        box(x, 558, 220, 52)
        o.append(f'<circle cx="{x+26}" cy="584" r="13" fill="{AMBER}"/>')
        txt(x + 26, 589, str(i + 1), 14, "#1a1200", True, anchor="middle")
        txt(x + 48, 589, s, 13)

    # que va en cada sitio
    for x, col, head, lines in ((30, BLUE, t["infile"], t["infile_l"]), (610, GREEN, t["inmenu"], t["inmenu_l"])):
        box(x, 628, 560, 124, col)
        txt(x + 18, 655, head, 15, col, True)
        for i, s in enumerate(lines):
            txt(x + 18, 681 + i * 23, s, 13)
    txt(30, 778, t["switches"], 13, AMBER)

    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 796" width="1200" height="796" role="img">\n'
            f'<title>{escape(t["title"])}</title>\n<rect width="1200" height="796" fill="{BG}"/>\n'
            + "\n".join(o) + "\n</svg>\n")


ES = dict(
    title="Analogizer Toolbox → analogizer.bin → tu core",
    sub="Configuras una vez en la Pocket; los cores que usan el fichero leen esos ajustes al arrancar.",
    h1="CONFIGURAS", d1="Core de la categoría Utility, en la propia Pocket", h2="SE GUARDA",
    d2="4 bytes en la tarjeta SD (little endian)", h3="EL CORE LO LEE", core="Core con framework",
    d3="Lo lee al arrancar; nunca lo escribe", boot="arranque", save="START  =  guardar en la SD",
    tabs=[("VIDEO", "RGBS, RGsB, YPbPr, Y/C, SVGA"), ("SNAC", "Tipo de mando"), ("MAP", "Qué puerto es cada jugador"),
          ("REG", "Región"), ("SETUP", "Activar, pantalla, OSD")],
    alt1="AnalogizerConfigurator y Pupdate generan", alt2="el mismo fichero.",
    fields=[("4:0", "Mando SNAC", True), ("5", "Analogizer activado", True), ("9:6", "Asignación de jugadores", True),
            ("13:10", "Salida de vídeo", True), ("14", "Apagar pantalla Pocket", True), ("15", "OSD del core *", False),
            ("18:16", "Región *", False)],
    example="Ejemplo: YPbPr + mando SNES, activado", unused="* El framework no usa estos campos.",
    chain=[("data.json · slot 10", "platform_ids[1] = \"analogizer\""), ("0xF7000000", "APF copia el fichero al core"),
           ("anlg_config", "separa los campos"), ("Vídeo + SNAC", "modo de salida y lector de mando"),
           ("CRT y mandos", "a través del adaptador Analogizer")],
    steps=["Abre la Toolbox", "Elige opciones", "Pulsa START", "Analogue → Quit", "Abre tu core"],
    infile="En analogizer.bin (común a todos esos cores)",
    infile_l=["Tipo de salida: RGBS, RGsB, YPbPr, Y/C o SVGA", "Tipo de mando SNAC y asignación de jugadores",
              "Apagar la pantalla de la Pocket"],
    inmenu="En el menú de la Pocket (propio de cada core)",
    inmenu_l=["Formato: 240p, 480i, 480p o SVGA 640x480", "Giro 90° CW / CCW", "Cambiar la asignación o el mando SNAC"],
    switches="Interruptores del adaptador: SOG en ON solo para RGsB e YPbPr · A/B en B para mandos PlayStation.")

EN = dict(
    title="Analogizer Toolbox → analogizer.bin → your core",
    sub="Set it up once on the Pocket; cores that use the file read those settings when they start.",
    h1="YOU CONFIGURE", d1="A core in the Utility category, on the Pocket", h2="IT IS SAVED",
    d2="4 bytes on the SD card (little endian)", h3="THE CORE READS IT", core="Core with framework",
    d3="Reads it at start-up; never writes it", boot="start-up", save="START  =  save to the SD card",
    tabs=[("VIDEO", "RGBS, RGsB, YPbPr, Y/C, SVGA"), ("SNAC", "Controller type"), ("MAP", "Which port each player gets"),
          ("REG", "Region"), ("SETUP", "Enable, screen, OSD")],
    alt1="AnalogizerConfigurator and Pupdate make", alt2="the same file.",
    fields=[("4:0", "SNAC controller", True), ("5", "Analogizer enabled", True), ("9:6", "Player assignment", True),
            ("13:10", "Video output", True), ("14", "Blank Pocket screen", True), ("15", "Core OSD *", False),
            ("18:16", "Region *", False)],
    example="Example: YPbPr + SNES pad, enabled", unused="* The framework does not use these fields.",
    chain=[("data.json · slot 10", "platform_ids[1] = \"analogizer\""), ("0xF7000000", "APF copies the file to the core"),
           ("anlg_config", "splits the fields"), ("Video + SNAC", "output mode and controller reader"),
           ("CRT and controllers", "through the Analogizer adapter")],
    steps=["Open the Toolbox", "Choose options", "Press START", "Analogue → Quit", "Open your core"],
    infile="In analogizer.bin (shared by all those cores)",
    infile_l=["Output type: RGBS, RGsB, YPbPr, Y/C or SVGA", "SNAC controller type and player assignment",
              "Blank the Pocket screen"],
    inmenu="In the Pocket menu (each core's own)",
    inmenu_l=["Format: 240p, 480i, 480p or SVGA 640x480", "Rotate 90° CW / CCW", "Override player assignment or SNAC type"],
    switches="Adapter switches: SOG ON only for RGsB and YPbPr · A/B on B for PlayStation controllers.")

if __name__ == "__main__":
    for lang, t in (("es", ES), ("en", EN)):
        svg = draw(t)
        for d in (ROOT / "framework/docs/img", ROOT / "docs/guide/assets/img"):
            (d / f"toolbox-flow-{lang}.svg").write_text(svg, encoding="utf-8")
