// SPDX-License-Identifier: GPL-3.0-or-later
// Generador de raster de salida enganchado (genlock) al cuadro del juego.
// Derivado del generador de ikari_rotate.sv (core Ikari Warriors, @RndMnkIII),
// con los tiempos sacados a la tabla que genera tools/anlg_gen.py.
//
// Cada cuadro del juego produce un campo (480i) o un cuadro (480p / VESA).
// La duracion del cuadro del juego se mide en ciclos de clk y se reparte entre
// las lineas (o medias lineas) de salida con un acumulador, asi la salida no
// deriva aunque la relacion de relojes no sea exacta.
`default_nettype none
module anlg_timing (
    input  wire        clk,                 // reloj de salida (DAC)
    input  wire        frame_start,         // un pulso al empezar el blanking del juego

    input  wire        il,                  // entrelazado
    input  wire        vesa,                // 1: HS/VS separados (VESA), 0: sync compuesto serrado
    input  wire [10:0] ticks,               // lineas por cuadro, o medias lineas por campo (525)
    input  wire [3:0]  div,                 // ciclos de clk por pixel
    input  wire [12:0] hs_w, eq_w, broad_w, // anchos de pulso en ciclos
    input  wire [10:0] vs_first, vs_n,      // vertical sync en modos progresivos (lineas)
    input  wire        hs_pos, vs_pos,      // polaridad VESA
    input  wire [11:0] de_x, de_w,          // pixeles
    input  wire [10:0] v_first0, v_first1,  // primera linea activa de cada campo
    input  wire [10:0] v_n,                 // lineas activas por campo o cuadro

    output reg         field = 1'b0,
    output reg         line_start = 1'b0,
    output reg  [10:0] al = 11'd0,          // linea activa (0..v_n-1), valida si v_active
    output wire        v_active,
    output wire        v_pre,               // dos lineas antes de la zona activa
    output wire        de,
    output reg  [11:0] px = 12'd0,          // pixel desde el inicio de linea
    output wire        px_end,              // ultimo ciclo del pixel
    output reg         hs = 1'b0,
    output reg         vs = 1'b0,
    output reg         cs = 1'b1            // bajo = sync
);
    reg [21:0] fcnt = 22'd0, flen = 22'd900000, nco = 22'd0;
    reg [10:0] tick = 11'd0;
    reg [11:0] hf = 12'd0;                  // il: media linea 0..1049; si no, linea
    reg [14:0] tcnt = 15'd0;                // ciclos dentro del tick
    reg [14:0] cnt = 15'd0;                 // ciclos dentro de la linea
    reg [10:0] vline = 11'd0;
    reg [3:0]  sub = 4'd0;

    wire step = !frame_start && nco + {11'd0, ticks} >= flen && tick != ticks - 11'd1;

    wire [10:0] v_first = (il && field) ? v_first1 : v_first0;
    assign v_active = vline >= v_first && vline < v_first + v_n;
    assign v_pre    = vline == v_first - 11'd2;
    assign de       = v_active && px >= de_x && px < de_x + de_w;
    assign px_end   = sub == div - 4'd1;

    always @(posedge clk) begin
        line_start <= 1'b0;
        fcnt <= frame_start ? 22'd0 : fcnt + 22'd1;
        if (frame_start) flen <= fcnt + 22'd1;
        nco  <= frame_start ? 22'd0 : (nco + {11'd0, ticks} >= flen) ? nco + {11'd0, ticks} - flen
                                                                   : nco + {11'd0, ticks};
        cnt  <= cnt + 15'd1;
        tcnt <= tcnt + 15'd1;
        if (px_end) begin sub <= 4'd0; px <= px + 12'd1; end else sub <= sub + 4'd1;

        if (frame_start) begin
            tick <= 11'd0; tcnt <= 15'd0;
            if (il && !field) begin                 // segundo campo: empieza a media linea
                field <= 1'b1; hf <= 12'd525;
            end else begin
                field <= 1'b0; hf <= 12'd0; vline <= 11'd0;
                cnt <= 15'd0; sub <= 4'd0; px <= 12'd0; line_start <= 1'b1;
            end
        end else if (step) begin
            tick <= tick + 11'd1; tcnt <= 15'd0; hf <= hf + 12'd1;
            if (!il || hf[0]) begin                 // empieza una linea
                cnt <= 15'd0; sub <= 4'd0; px <= 12'd0; line_start <= 1'b1;
                vline <= il ? 11'((hf + 12'd1) >> 1) : 11'(hf + 12'd1);
            end
        end
        al <= vline - v_first;
    end

    wire [11:0] hfield  = hf >= 12'd525 ? hf - 12'd525 : hf;
    wire        i_broad = hfield >= 12'd6 && hfield < 12'd12;
    wire        p_vsync = hf >= {1'b0, vs_first} && hf < {1'b0, vs_first} + {1'b0, vs_n};
    wire        i_low   = hfield < 12'd18 ? tcnt < {2'd0, i_broad ? broad_w : eq_w}
                                          : !hf[0] && cnt < {2'd0, hs_w};
    wire        p_low   = cnt < {2'd0, p_vsync ? broad_w : hs_w};

    always @(posedge clk) begin
        cs <= ~(il ? i_low : p_low);
        if (vesa) begin
            hs <= (cnt < {2'd0, hs_w}) ^ ~hs_pos;
            vs <= p_vsync ^ ~vs_pos;
        end else if (il) begin
            hs <= !hf[0] && cnt < {2'd0, hs_w};
            vs <= i_broad;
        end else begin
            hs <= cnt < {2'd0, hs_w};
            vs <= p_vsync;
        end
    end
endmodule
`default_nettype wire
