// SPDX-License-Identifier: GPL-3.0-or-later
// Frame buffer + escalado + giro de 90 grados para la salida Analogizer.
// Basado en ikari_rotate.sv (@RndMnkIII), generalizado a cualquier tamano de
// origen (hasta 512x512), RGB565 y los modos de la tabla generada.
//
// Dos PSRAM: en una se escribe el cuadro actual mientras se lee el anterior
// (retardo de un cuadro). Se intercambian al empezar el blanking del juego.
//
// Dos dominios:
//   clk      reloj del sistema: escritura, lectura de PSRAM
//   clk_vo   reloj de salida (DAC): raster y lectura de los buffers de linea
`default_nettype none
module anlg_framebuffer #(
    parameter integer SRC_W = 320,
    parameter integer SRC_H = 240,
    parameter integer PSRAM_LAT = 4
)(
    input  wire        clk,
    input  wire        clk_vo,
    input  wire        enable,            // clk
    input  wire [1:0]  mode,              // clk: modo pedido (solo para detectar cambios)
    input  wire [1:0]  rot,               // clk: 0 no, 1 CW, 2 CCW

    input  wire        ce_pix,            // clk
    input  wire [23:0] rgb,
    input  wire        hb,
    input  wire        vb,

    // tabla del modo activo (casi estatica)
    input  wire        il, vesa,
    input  wire [10:0] ticks,
    input  wire [3:0]  div,
    input  wire [12:0] hs_w, eq_w, broad_w,
    input  wire [10:0] vs_first, vs_n,
    input  wire        hs_pos, vs_pos,
    input  wire [11:0] de_x, de_w,
    input  wire [10:0] v_first0, v_first1, v_n,
    input  wire [11:0] img_x, img_w,      // pixeles dentro de la zona activa
    input  wire [10:0] img_y, img_h,      // lineas de cuadro completo
    input  wire [17:0] step_x, step_y,    // 2.16: pixeles de origen por pixel de salida

    output reg         out_active = 1'b0, // clk_vo: la salida ya es valida
    output reg  [23:0] out_rgb = 24'd0,   // clk_vo
    output reg         out_hs = 1'b0,
    output reg         out_vs = 1'b0,
    output reg         out_cs = 1'b1,
    output reg         out_de = 1'b0,

    output wire [21:16] cram0_a,
    inout  wire [15:0]  cram0_dq,
    output wire         cram0_adv_n, cram0_ce_n, cram0_oe_n, cram0_we_n,
    output wire [21:16] cram1_a,
    inout  wire [15:0]  cram1_dq,
    output wire         cram1_adv_n, cram1_ce_n, cram1_oe_n, cram1_we_n
);
    // =========================================== escritura (clk)
    reg        hb_q = 1'b1, vb_q = 1'b1, line_had = 1'b0;
    reg [9:0]  x = 10'd0, y = 10'd0;
    reg        wbank = 1'b0, wr_start = 1'b0, frame_tgl = 1'b0;
    reg [17:0] wr_addr;
    reg [15:0] wr_data;
    reg [1:0]  rot_q = 2'd0, mode_q = 2'd0, frames = 2'd0;
    reg        ready = 1'b0;

    wire pix = ce_pix && !hb && !vb;
    wire vb_rise = vb & ~vb_q;
    wire changed = rot != rot_q || mode != mode_q || !enable;

    always @(posedge clk) begin
        wr_start <= 1'b0;
        vb_q <= vb;
        if (ce_pix) begin
            hb_q <= hb;
            if (hb & ~hb_q) begin
                x <= 10'd0;
                if (line_had) y <= y + 10'd1;
                line_had <= 1'b0;
            end
        end
        if (vb) y <= 10'd0;
        if (pix) begin
            x <= x + 10'd1;
            line_had <= 1'b1;
            case (rot_q)
                2'd1:    wr_addr <= {x[8:0], 9'(SRC_H - 1) - y[8:0]};
                2'd2:    wr_addr <= {9'(SRC_W - 1) - x[8:0], y[8:0]};
                default: wr_addr <= {y[8:0], x[8:0]};
            endcase
            wr_data  <= {rgb[23:19], rgb[15:10], rgb[7:3]};
            wr_start <= enable && x < 10'(SRC_W) && y < 10'(SRC_H);
        end
        if (vb_rise) begin
            wbank <= ~wbank;
            frame_tgl <= ~frame_tgl;
            rot_q <= rot; mode_q <= mode;
            if (changed) frames <= 2'd0;
            else if (frames != 2'd2) frames <= frames + 2'd1;
            ready <= !changed && frames != 2'd0;
        end
        if (!enable) ready <= 1'b0;
    end

    // =========================================== raster (clk_vo)
    wire ftgl_vo, ready_vo;
    wire [1:0] rot_vo;
    anlg_sync #(.WIDTH(1)) s_f (.clk(clk_vo), .i(frame_tgl), .o(ftgl_vo));
    anlg_sync #(.WIDTH(1)) s_r (.clk(clk_vo), .i(ready), .o(ready_vo));
    anlg_sync #(.WIDTH(2)) s_o (.clk(clk_vo), .i(rot_q), .o(rot_vo));
    reg ftgl_q = 1'b0;
    always @(posedge clk_vo) ftgl_q <= ftgl_vo;
    wire frame_start = ftgl_vo ^ ftgl_q;

    wire field, line_start, v_active, v_pre, de, px_end, hs, vs, cs;
    wire [10:0] al;
    wire [11:0] px;
    anlg_timing u_t (
        .clk(clk_vo), .frame_start(frame_start),
        .il(il), .vesa(vesa), .ticks(ticks), .div(div), .hs_w(hs_w), .eq_w(eq_w), .broad_w(broad_w),
        .vs_first(vs_first), .vs_n(vs_n), .hs_pos(hs_pos), .vs_pos(vs_pos),
        .de_x(de_x), .de_w(de_w), .v_first0(v_first0), .v_first1(v_first1), .v_n(v_n),
        .field(field), .line_start(line_start), .al(al), .v_active(v_active), .v_pre(v_pre),
        .de(de), .px(px), .px_end(px_end), .hs(hs), .vs(vs), .cs(cs)
    );

    // ------------------------------------- filas necesarias
    // Posiciones en coordenadas de campo: en 480i cada campo usa la mitad de lineas.
    // El raster (clk_vo) y el lector (clk) recorren la MISMA secuencia DDA de
    // filas; 'n' numera las filas distintas. Hay 4 buffers de fila: el lector se
    // adelanta hasta 3 filas, lo que permite escalas no enteras (giro en SVGA/HD).
    wire [9:0]  src_h = rot_vo != 2'd0 ? 10'(SRC_W) : 10'(SRC_H);
    wire [10:0] top = il ? (img_y >> 1) : img_y;
    wire [10:0] high = il ? (img_h >> 1) : img_h;
    wire [26:0] inc = il ? {8'd0, step_y, 1'b0} : {9'd0, step_y};
    wire [26:0] pos0 = (il && field) ? {9'd0, step_y} : 27'd0;

    function automatic [9:0] clamp_row(input [26:0] p, input [9:0] h);
        clamp_row = p[25:16] >= h ? h - 10'd1 : p[25:16];
    endfunction

    reg [26:0] pos = 27'd0;               // linea que se esta mostrando
    reg [9:0]  n = 10'd0, n_gray = 10'd0;
    reg        in_img_v = 1'b0;
    reg        first = 1'b0, fs_q = 1'b0, go_tgl = 1'b0, go_field = 1'b0;

    wire [26:0] pos_next = (al == top) ? pos0 : pos + inc;
    wire [9:0]  n_next = (al == top) ? 10'd0 :
                         (clamp_row(pos_next, src_h) != clamp_row(pos, src_h)) ? n + 10'd1 : n;

    always @(posedge clk_vo) begin
        first <= line_start;              // al vale un ciclo despues de line_start
        fs_q <= frame_start;
        if (frame_start) begin in_img_v <= 1'b0; n <= 10'd0; end
        if (fs_q) begin go_tgl <= ~go_tgl; go_field <= field; end
        if (first) begin
            if (v_active && al >= top && al < top + high) begin
                in_img_v <= 1'b1;
                pos <= pos_next;
                n <= n_next;
            end else in_img_v <= 1'b0;
        end
        n_gray <= n ^ (n >> 1);
    end

    // =========================================== lectura de filas (clk)
    wire go_s, gf_s;
    wire [9:0] ng_s;
    anlg_sync #(.WIDTH(2)) s_g (.clk(clk), .i({go_tgl, go_field}), .o({go_s, gf_s}));
    anlg_sync #(.WIDTH(10)) s_n (.clk(clk), .i(n_gray), .o(ng_s));
    function automatic [9:0] ungray(input [9:0] v);
        integer k;
        begin
            ungray[9] = v[9];
            for (k = 8; k >= 0; k = k - 1) ungray[k] = ungray[k+1] ^ v[k];
        end
    endfunction
    wire [9:0] n_disp = ungray(ng_s);

    localparam [1:0] F_DONE = 2'd0, F_WAIT = 2'd1, F_READ = 2'd2, F_NEXT = 2'd3;
    reg [1:0]  fst = F_DONE;
    reg        go_q = 1'b0, rd_kick = 1'b0;
    reg [26:0] fpos = 27'd0;
    reg [10:0] fline = 11'd0;
    reg [9:0]  fn = 10'd0;
    reg [8:0]  frow = 9'd0, fcol = 9'd0;

    wire [9:0] src_h_w = rot_q != 2'd0 ? 10'(SRC_W) : 10'(SRC_H);
    wire [26:0] pos0_w = (il && gf_s) ? {9'd0, step_y} : 27'd0;
    wire [9:0] row_w = rot_q != 2'd0 ? 10'(SRC_H) : 10'(SRC_W);
    wire rbank = ~wbank;
    wire done0, done1;
    wire [15:0] q0, q1;
    wire rd_done = rbank ? done1 : done0;
    wire [15:0] rd_q = rbank ? q1 : q0;
    wire last = {1'b0, fcol} == row_w - 10'd1;
    wire rd_more = fst == F_READ && rd_done && !last;
    wire rd_start = rd_kick | rd_more;
    wire [8:0] rd_col = rd_more ? fcol + 9'd1 : fcol;

    reg [15:0] linebuf [0:2047];          // 4 filas de 512
    always @(posedge clk) begin
        rd_kick <= 1'b0;
        go_q <= go_s;
        if (go_q != go_s) begin
            fpos <= pos0_w; fline <= 11'd0; fn <= 10'd0; fst <= F_WAIT;
        end else case (fst)
            F_WAIT: if (10'(fn - n_disp) < 10'd4) begin
                frow <= 9'(clamp_row(fpos, src_h_w)); fcol <= 9'd0; rd_kick <= 1'b1; fst <= F_READ;
            end
            F_READ: if (rd_done) begin
                linebuf[{fn[1:0], fcol}] <= rd_q;
                if (last) fst <= F_NEXT;
                else fcol <= fcol + 9'd1;
            end
            F_NEXT: begin                  // avanzar hasta la siguiente fila distinta
                if (fline >= high - 11'd1) fst <= F_DONE;
                else begin
                    fpos <= fpos + inc; fline <= fline + 11'd1;
                    if (9'(clamp_row(fpos + inc, src_h_w)) != frow) begin fn <= fn + 10'd1; fst <= F_WAIT; end
                end
            end
            default: ;
        endcase
    end

    // =========================================== salida (clk_vo)
    wire in_img = in_img_v && de && (px - de_x) >= img_x && (px - de_x) < img_x + img_w;
    reg [26:0] xpos = 27'd0;
    reg [15:0] pixel;
    reg        in1 = 1'b0, de1 = 1'b0, hs1 = 1'b0, vs1 = 1'b0, cs1 = 1'b1;
    wire [9:0] row_w_vo = rot_vo != 2'd0 ? 10'(SRC_H) : 10'(SRC_W);
    wire [9:0] col = xpos[25:16] >= row_w_vo ? row_w_vo - 10'd1 : xpos[25:16];

    always @(posedge clk_vo) begin
        if (!in_img) xpos <= 27'd0;
        else if (px_end) xpos <= xpos + {9'd0, step_x};
        pixel <= linebuf[{n[1:0], col[8:0]}];
        in1 <= in_img; de1 <= de; hs1 <= hs; vs1 <= vs; cs1 <= cs;
        out_rgb <= in1 ? {pixel[15:11], pixel[15:13], pixel[10:5], pixel[10:9], pixel[4:0], pixel[4:2]} : 24'd0;
        out_de <= de1; out_hs <= hs1; out_vs <= vs1; out_cs <= cs1;
        if (frame_start) out_active <= ready_vo;
        if (!ready_vo) out_active <= 1'b0;
    end

    // =========================================== PSRAM
    anlg_psram #(.LAT(PSRAM_LAT)) ram0 (
        .clk(clk), .start(wbank ? rd_start : wr_start), .write(~wbank),
        .addr(wbank ? {frow, rd_col} : wr_addr), .wdata(wr_data), .done(done0), .rdata(q0),
        .a(cram0_a), .dq(cram0_dq), .adv_n(cram0_adv_n), .ce_n(cram0_ce_n), .oe_n(cram0_oe_n), .we_n(cram0_we_n)
    );
    anlg_psram #(.LAT(PSRAM_LAT)) ram1 (
        .clk(clk), .start(wbank ? wr_start : rd_start), .write(wbank),
        .addr(wbank ? wr_addr : {frow, rd_col}), .wdata(wr_data), .done(done1), .rdata(q1),
        .a(cram1_a), .dq(cram1_dq), .adv_n(cram1_adv_n), .ce_n(cram1_ce_n), .oe_n(cram1_oe_n), .we_n(cram1_we_n)
    );
endmodule
`default_nettype wire
