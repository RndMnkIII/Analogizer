#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Framework diagrams (SVG, EN and ES): overview, video, cartridge port and SNAC.

Pin assignment taken from rtl/analogizer_top.sv, rtl/snac/analogizer_snac.sv and rtl/snac/snac_sms.sv.
"""
from html import escape
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "docs/img"
BG, PANEL, LINE, TEXT, MUTED = "#0a0d12", "#121820", "#243040", "#e8edf4", "#8d99ab"
BLUE, AMBER, GREEN, RED = "#2f6bff", "#ffb300", "#3ddc97", "#ff6b6b"
SANS = "'Space Grotesk','Segoe UI',Roboto,Arial,sans-serif"
MONO = "ui-monospace,Menlo,Consolas,monospace"


class Svg:
    def __init__(self, w, h, title, sub):
        self.w, self.h, self.title, self.o = w, h, title, []
        self.txt(30, 46, title, 27, bold=True)
        self.txt(30, 73, sub, 14, MUTED)

    def box(self, x, y, w, h, stroke=LINE, fill=PANEL, r=9):
        self.o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{stroke}" stroke-width="1.5"/>')

    def txt(self, x, y, s, size=13, col=TEXT, bold=False, mono=False, anchor="start"):
        self.o.append(f'<text x="{x}" y="{y}" font-family="{MONO if mono else SANS}" font-size="{size}" fill="{col}" '
                      f'font-weight="{700 if bold else 400}" text-anchor="{anchor}">{escape(s)}</text>')

    def card(self, x, y, w, h, head, lines=(), col=LINE, mono=False):
        self.box(x, y, w, h, col)
        top = y + (h - 18 * len(lines)) / 2 + 5
        self.txt(x + w / 2, top, head, 14, col if col != LINE else TEXT, True, mono, "middle")
        for i, s in enumerate(lines):
            self.txt(x + w / 2, top + 19 + i * 17, s, 12, MUTED, anchor="middle")

    def path(self, pts, col, both=False):
        """Polyline with an arrow head at the end (and at the start if both)."""
        d = "M" + " L".join(f"{x} {y}" for x, y in pts)
        self.o.append(f'<path d="{d}" stroke="{col}" stroke-width="2.5" fill="none"/>')
        ends = [(pts[-2], pts[-1])] + ([(pts[1], pts[0])] if both else [])
        for (ax, ay), (bx, by) in ends:
            n = max(abs(bx - ax), abs(by - ay))
            ux, uy = (bx - ax) / n, (by - ay) / n
            self.o.append(f'<path d="M{bx} {by} L{bx-10*ux-6*uy} {by-10*uy+6*ux} L{bx-10*ux+6*uy} {by-10*uy-6*ux}z" fill="{col}"/>')

    def save(self, name):
        (OUT / name).write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {self.w} {self.h}" width="{self.w}" height="{self.h}" role="img">\n'
            f'<title>{escape(self.title)}</title>\n<rect width="{self.w}" height="{self.h}" fill="{BG}"/>\n'
            + "\n".join(self.o) + "\n</svg>\n", encoding="utf-8")


def overview(L):
    s = Svg(1200, 600, L("Framework, puerto de cartuchos y adaptador", "Framework, cartridge port and adapter"),
            L("Ámbar: vídeo. Verde: mandos. El módulo generado gobierna todo el puerto.",
              "Amber: video. Green: controllers. The generated module drives the whole port."))
    s.card(30, 230, 150, 180, L("Tu juego", "Your game"), ["RGB, HS, VS", "blanking, ce_pix", L("jugadores", "players")])
    s.box(230, 100, 380, 470, BLUE)
    s.txt(420, 126, "framework  ·  analogizer_top", 15, BLUE, True, anchor="middle")
    s.card(255, 145, 330, 62, "analogizer_config", [L("analogizer.bin (+ menú opcional)", "analogizer.bin (+ optional menu)")])
    s.card(255, 240, 330, 130, L("Vídeo", "Video"),
           ["mode_select · timing", L("framebuffer (PSRAM): 480i, 480p, VGA, giro", "framebuffer (PSRAM): 480i, 480p, VGA, rotation"),
            "video_out: RGBS, RGsB, YPbPr, Y/C,", "scandoubler"], AMBER)
    s.card(255, 420, 330, 110, "SNAC  ·  analogizer_snac", ["DB15, NES, SNES, PC Engine, SMS,", "PSX, N64, PS/2, GunCon"], GREEN)
    s.box(670, 100, 200, 470)
    s.txt(770, 126, L("Puerto de cartuchos", "Cartridge port"), 14, TEXT, True, anchor="middle")
    for y, name, what, col in ((240, "bank3", "R[5:0] HS VS", AMBER), (290, "bank2", "B0 BLANK G[5:0]", AMBER),
                               (430, "bank0", "[7:4]  in / out", GREEN), (480, "pin30", "in / out", GREEN),
                               (530, "pin31", "in / out", GREEN)):
        s.box(685, y - 20, 170, 40, col, BG, 6)
        s.txt(697, y - 2, name, 13, col, True, True)
        s.txt(697, y + 13, what, 10.5, MUTED)
    # bank1 compartido: 6 bits de video y 2 de SNAC
    s.box(685, 318, 170, 82, TEXT, BG, 6)
    s.txt(697, 333, "bank1", 13, TEXT, True, True)
    s.txt(847, 333, L("compartido", "shared"), 10.5, MUTED, anchor="end")
    for y, col, what, bits in ((339, AMBER, "CLK B[5:1]", L("6 bits", "6 bits")), (369, GREEN, "OUT1 OUT2", "2 bits")):
        s.box(690, y, 160, 26, col, PANEL, 4)
        s.txt(697, y + 18, what, 11.5, col, True, True)
        s.txt(843, y + 17, bits, 10.5, col, anchor="end")
    # el adaptador agrupa el DAC y el puerto SNAC
    s.box(912, 100, 270, 470, TEXT, "none", 12)
    s.txt(1047, 130, "Analogizer", 18, TEXT, True, anchor="middle")
    s.card(930, 230, 235, 150, L("DAC de vídeo", "Video DAC"),
           ["VGA: CRT / monitor", L("Y/C con adaptador externo", "Y/C with external adapter")], AMBER)
    s.card(930, 420, 235, 130, L("Puerto SNAC", "SNAC port"),
           [L("interruptor A/B", "A/B switch"), L("mandos, pistolas, teclado", "pads, light guns, keyboard")], GREEN)
    s.path([(180, 300), (255, 300)], AMBER)
    s.path([(255, 465), (105, 465), (105, 410)], GREEN)
    s.path([(420, 207), (420, 240)], BLUE)
    s.path([(585, 176), (610, 176), (610, 400), (560, 400), (560, 420)], BLUE)
    for y, src, dst in ((240, 260, 260), (290, 290, 290), (352, 340, 352)):
        s.path([(585, src), (685 if y != 352 else 690, y)], AMBER)
        s.path([(855 if y != 352 else 850, y), (930, dst)], AMBER)
    for y in (430, 480, 530):
        s.path([(585, 475), (685, y)], GREEN, True)
        s.path([(855, y), (930, 485)], GREEN, True)
    s.path([(585, 430), (640, 430), (640, 382), (690, 382)], GREEN)
    s.path([(850, 382), (893, 382), (893, 440), (930, 440)], GREEN)
    return s


def video(L):
    s = Svg(1200, 620, L("Del core al monitor: la salida de vídeo", "From the core to the screen: video output"),
            L("La salida, las líneas y el giro vienen de analogizer.bin, que escribe Analogizer Toolbox.",
              "Output, lines and rotation come from analogizer.bin, written by Analogizer Toolbox."))
    s.card(30, 250, 140, 100, L("Tu core", "Your core"), ["RGB + sync", "240p"])
    s.card(215, 250, 160, 100, "mode_select", [L("elige el camino", "picks the path")], BLUE)
    s.card(425, 110, 260, 90, L("Nativo", "Native"), ["240p, 15 kHz", "RGBS · RGsB · YPbPr · Y/C"], AMBER)
    s.card(425, 255, 260, 90, "Scandoubler", [L("31 kHz, scanlines, HQ2x", "31 kHz, scanlines, HQ2x"), L("sin giro", "no rotation")], AMBER)
    s.card(425, 400, 260, 120, "Frame buffer (PSRAM)",
           ["480i (RGBS, RGsB, YPbPr, Y/C)", "480p (RGBS, RGsB, YPbPr) · VGA", L("giro 90° CW / CCW", "rotate 90° CW / CCW")], AMBER)
    s.card(740, 250, 150, 100, "video_out", [L("codifica", "encodes"), L("6 bits por canal", "6 bits per channel")], BLUE)
    s.card(935, 250, 110, 100, "DAC", ["bank3", "bank2 + bank1"], AMBER)
    for y, a, b in ((105, "RGBS", L("SCART / CRT RGB", "SCART / RGB CRT")), (207, "RGsB · YPbPr", L("interruptor SOG en ON", "SOG switch ON")),
                    (309, "Y/C", L("adaptador Y/C activo", "active Y/C adapter")), (411, "SVGA", L("monitor VGA, 31 kHz", "VGA monitor, 31 kHz"))):
        s.card(1070, y, 110, 62, a, [], GREEN)
        s.txt(1125, y + 79, b, 10.5, MUTED, anchor="middle")
        s.path([(1045, 300), (1055, 300), (1055, y + 31), (1070, y + 31)], AMBER)
    s.path([(170, 300), (215, 300)], AMBER)
    for y in (155, 300, 460):
        s.path([(375, 300), (400, 300), (400, y), (425, y)], AMBER)
        s.path([(685, y), (712, y), (712, 300), (740, 300)], AMBER)
    s.path([(890, 300), (935, 300)], AMBER)
    s.card(425, 545, 260, 55, L("Perfil HD (otro bitstream)", "HD profile (separate bitstream)"), ["800x600 · 1024x768 · 720p"])
    s.path([(555, 520), (555, 545)], MUTED)
    return s


def port(L):
    s = Svg(1200, 620, L("Puerto de cartuchos de la Pocket con Analogizer", "Pocket cartridge port with Analogizer"),
            L("La dirección se cambia por banco entero; pin30 y pin31 van sueltos.",
              "Direction is set per whole bank; pin30 and pin31 are individual."))
    rows = [("cart_tran_bank3", ["R5", "R4", "R3", "R2", "R1", "R0", "HS", "VS"], [AMBER] * 8, L("salida", "output")),
            ("cart_tran_bank2", ["B0", "BLANKn", "G5", "G4", "G3", "G2", "G1", "G0"], [AMBER] * 8, L("salida", "output")),
            ("cart_tran_bank1", ["OUT2", "OUT1", "CLK", "B5", "B4", "B3", "B2", "B1"], [GREEN] * 2 + [AMBER] * 6, L("salida *", "output *")),
            ("cart_tran_bank0", ["IO7", "IO6", "IO5", "IO4"], [GREEN] * 4, L("entrada / salida", "input / output"))]
    for c in range(8):
        s.txt(300 + c * 90, 112, f"[{7-c}]", 12, MUTED, mono=True, anchor="middle")
    for r, (name, sigs, cols, direction) in enumerate(rows):
        y = 125 + r * 78
        s.txt(30, y + 24, name, 15, TEXT, True, True)
        s.txt(30, y + 43, direction, 12, MUTED)
        for i, (sig, col) in enumerate(zip(sigs, cols)):
            s.box(259 + i * 90, y, 82, 54, col)
            s.txt(300 + i * 90, y + 33, sig, 14, col, True, True, "middle")
    for i, name in enumerate(("cart_tran_pin30", "cart_tran_pin31")):
        y = 437 + i * 66
        s.txt(30, y + 29, name, 15, TEXT, True, True)
        s.box(259, y, 172, 46, GREEN)
        s.txt(345, y + 29, L("entrada / salida", "input / output"), 12, GREEN, True, anchor="middle")
    s.box(480, 437, 690, 112, RED)
    s.txt(500, 464, L("* bank1 está compartido", "* bank1 is shared"), 14, RED, True)
    for i, t in enumerate((L("Lleva vídeo (reloj y azul) y dos líneas SNAC en el mismo banco.",
                             "It carries video (clock and blue) and two SNAC lines in one bank."),
                           L("Con Master System, Arriba y Abajo entran por OUT1/OUT2: el banco se suelta",
                             "With Master System, Up and Down come in on OUT1/OUT2: the bank is released"),
                           L("como entrada unos ciclos en cada blanking horizontal (solo simulado).",
                             "as input for a few cycles in each horizontal blanking (simulated only)."))):
        s.txt(500, 489 + i * 21, t)
    s.txt(30, 594, L("Ámbar: vídeo · Verde: SNAC · core.json: \"cartridge_adapter\": 0",
                     "Amber: video · Green: SNAC · core.json: \"cartridge_adapter\": 0"), 13, AMBER)
    return s


def snac(L):
    s = Svg(1200, 620, L("SNAC: qué línea usa cada familia de mandos", "SNAC: which line each controller family uses"),
            L("→ sale de la Pocket · ← entra en la Pocket · ↔ bidireccional (colector abierto)",
              "→ out of the Pocket · ← into the Pocket · ↔ bidirectional (open drain)"))
    heads = [("DB15 · NES · SNES", "A"), ("PC Engine", "A"), ("PSX · GunCon", "B"),
             ("N64", "A"), ("Master System", "A"), (L("PS/2 tecl.+ratón", "PS/2 kbd+mouse"), "A")]
    lines = ["bank1[6] OUT1", "bank1[7] OUT2", "pin30", "pin31", "bank0[4]", "bank0[5]", "bank0[6]", "bank0[7]"]
    O, I, B = "→ ", "← ", "↔ "
    up, down = L("Arriba", "Up"), L("Abajo", "Down")
    m = [[O + "CLK", O + "CLR", O + "ATT1", "", I + up, ""],
         [O + "LAT", O + "SEL", O + "ATT2", "", I + down, ""],
         [O + "CLK2", "", O + "CLK", B + "P1", I + L("Izq.", "Left"), I + "KCLK"],
         [I + "DAT1/D3 ¹", I + "D1", O + "CMD", B + "P2", I + "TL", B + "MCLK"],
         [I + "DAT1", I + "D2", "", B + "P3", "", ""],
         [I + "DAT2", I + "D3", "", "", I + "TR", B + "MDAT"],
         ["", "", I + "ACK", "", I + L("Der.", "Right"), ""],
         [I + "D4 ²", I + "D0", I + "DAT", B + "P4", I + "TH", I + "KDAT"]]
    for c, (h, sw) in enumerate(heads):
        x = 190 + c * 165
        s.box(x, 95, 158, 58, GREEN)
        s.txt(x + 79, 119, h, 13, GREEN, True, anchor="middle")
        s.txt(x + 79, 140, L("interruptor ", "switch ") + sw, 12, AMBER if sw == "B" else MUTED, sw == "B", anchor="middle")
    for r, name in enumerate(lines):
        y = 163 + r * 47
        s.txt(30, y + 26, name, 14, TEXT, True, True)
        for c, cell in enumerate(m[r]):
            x = 190 + c * 165
            s.box(x, y, 158, 40, LINE, PANEL if cell else BG, 6)
            if cell:
                col = {"→": AMBER, "←": BLUE, "↔": GREEN}[cell[0]]
                s.txt(x + 79, y + 26, cell, 13.5, col, True, True, "middle")
    s.txt(30, 564, L("¹ DAT1 alternativo en DB15; D3 de la Zapper en NES.   ² D4 de la Zapper.   N64: una línea por mando (P1-P4).",
                     "¹ Alternative DAT1 on DB15; Zapper D3 on NES.   ² Zapper D4.   N64: one line per pad (P1-P4)."), 12.5, MUTED)
    s.txt(30, 586, L("PS/2 con un mando NES/SNES/DB15: CLK y LAT por OUT1/OUT2, dato por bank0[4], sin CLK2.",
                     "PS/2 with one NES/SNES/DB15 pad: CLK and LAT on OUT1/OUT2, data on bank0[4], no CLK2."), 12.5, MUTED)
    s.txt(30, 608, L("Desconecta los mandos antes de cambiar de tipo SNAC.", "Unplug the controllers before changing the SNAC type."), 12.5, AMBER)
    return s


if __name__ == "__main__":
    for lang in ("en", "es"):
        L = lambda es, en: es if lang == "es" else en
        for name, fn in (("overview", overview), ("video-output", video), ("cartridge-port", port), ("snac-lines", snac)):
            fn(L).save(f"{name}-{lang}.svg")
