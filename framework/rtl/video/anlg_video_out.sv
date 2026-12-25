// SPDX-License-Identifier: GPL-3.0-or-later
// Codificacion de salida hacia el DAC del Analogizer (RGBS, RGsB, YPbPr, Y/C,
// scandoubler y SVGA). Autor de la integracion original: @RndMnkIII.
// Reutiliza sus modulos vga_out, yc_out_legacy, scandoubler_2 y
// scanlines_analogizer.
//
// Reparto de pines (Analogizer):  Y/G -> G, Pr/C -> R, Pb -> B.
// RGsB e YPbPr sacan el sync por el pin SYNC del DAC: interruptor SOG en ON.
`default_nettype none
module anlg_video_out #(
    parameter integer LINE_LENGTH = 320,
    parameter EN_NATIVE = 1'b1,
    parameter EN_DOUBLER = 1'b1,
    parameter EN_YPBPR = 1'b1,
    parameter EN_YC = 1'b1,
    parameter [39:0] NTSC_PHASE_INC = 40'd0,
    parameter [39:0] PAL_PHASE_INC = 40'd0,
    parameter [26:0] COLORBURST_RANGE = 27'd0
)(
    input  wire        clk,               // clk_vo = reloj del DAC
    input  wire [3:0]  video_type,        // casi estatico
    input  wire [1:0]  path,              // 0 nativo, 1 scandoubler, 2 frame buffer

    input  wire        ce_pix,
    input  wire [23:0] rgb,
    input  wire        hs, vs, hb, vb,

    input  wire [23:0] fb_rgb,
    input  wire        fb_hs, fb_vs, fb_cs, fb_de,

    output reg  [5:0]  dac_r, dac_g, dac_b,
    output reg         dac_hs, dac_vs, dac_blank_n,
    output wire        dac_de             // para la ventana de lectura SMS
);
    // ------------------------------------- camino nativo
    wire hs_fix, vs_fix;
    sync_fix u_sh (clk, hs, hs_fix);
    sync_fix u_sv (clk, vs, vs_fix);

    reg [23:0] n_rgb = 24'd0;
    reg        ce = 1'b0, n_hs = 1'b0, n_vs = 1'b0, n_hb = 1'b1, n_vb = 1'b1, old_ce = 1'b0;
    always @(posedge clk) begin
        old_ce <= ce_pix;
        ce <= 1'b0;
        if (~old_ce & ce_pix) begin
            ce <= 1'b1;
            n_hs <= hs_fix;
            if (~n_hs & hs_fix) n_vs <= vs_fix;
            n_rgb <= rgb;
            n_hb <= hb;
            if (n_hb & ~hb) n_vb <= vb;
        end
    end
    wire n_de = EN_NATIVE && !(n_hb || n_vb);
    // Sync compuesto: durante el VS quedan los pulsos de HS invertidos (serrado)
    wire n_cs = ~(n_hs ^ n_vs);

    wire is_fb = path == 2'd2;
    wire [23:0] s_rgb = is_fb ? fb_rgb : (n_de ? n_rgb : 24'd0);
    wire        s_de  = is_fb ? fb_de : n_de;
    wire        s_cs  = is_fb ? fb_cs : n_cs;
    wire        s_hs  = is_fb ? fb_hs : n_hs;
    wire        s_vs  = is_fb ? fb_vs : n_vs;

    // ------------------------------------- YPbPr
    wire [23:0] ypp;
    wire        ypp_cs, ypp_de;
    generate if (EN_YPBPR) begin : g_ypbpr
        vga_out u_ypbpr (
            .clk(clk), .ypbpr_en(1'b1), .hsync(1'b0), .vsync(1'b0), .csync(s_cs), .de(s_de),
            .din(s_de ? s_rgb : 24'd0), .dout(ypp), .hsync_o(), .vsync_o(), .csync_o(ypp_cs), .de_o(ypp_de)
        );
    end else begin : g_noypbpr
        assign ypp = 24'd0; assign ypp_cs = 1'b1; assign ypp_de = 1'b0;
    end endgenerate

    // ------------------------------------- Y/C
    wire [23:0] yc;
    wire        yc_cs;
    wire        pal = video_type == 4'd4;
    generate if (EN_YC) begin : g_yc
        reg [39:0] phase = 40'd0;
        always @(posedge clk) phase <= pal ? PAL_PHASE_INC : NTSC_PHASE_INC;
        yc_out_legacy u_yc (
            .clk(clk), .PAL_EN(pal), .PHASE_INC(phase), .COLORBURST_RANGE(COLORBURST_RANGE),
            .CHRADD(5'd0), .CHRMUL(5'd0), .MULFLAG(1'b0),
            .hsync(s_hs), .vsync(s_vs), .csync(s_cs), .din(s_rgb), .dout(yc),
            .hsync_o(), .vsync_o(), .csync_o(yc_cs)
        );
    end else begin : g_noyc
        assign yc = 24'd0; assign yc_cs = 1'b1;
    end endgenerate

    // ------------------------------------- scandoubler + scanlines
    wire [23:0] sl_rgb;
    wire        sl_hs, sl_vs, sl_de;
    reg  [2:0]  sc_fx = 3'd0;
    always @(posedge clk) if (video_type >= 4'd5) sc_fx <= 3'(video_type - 4'd5);
    generate if (EN_DOUBLER) begin : g_dbl
        wire [7:0] r_sd, g_sd, b_sd;
        wire       hs_sd, vs_sd, hb_sd, vb_sd, ce_sd;
        scandoubler_2 #(.LENGTH(LINE_LENGTH), .HALF_DEPTH(0)) u_sd (
            .clk_vid(clk), .hq2x(sc_fx[2]), .ce_pix(ce), .hs_in(n_hs), .vs_in(n_vs), .hb_in(n_hb), .vb_in(n_vb),
            .r_in(n_de ? n_rgb[23:16] : 8'd0), .g_in(n_de ? n_rgb[15:8] : 8'd0), .b_in(n_de ? n_rgb[7:0] : 8'd0),
            .ce_pix_out(ce_sd), .hs_out(hs_sd), .vs_out(vs_sd), .hb_out(hb_sd), .vb_out(vb_sd),
            .r_out(r_sd), .g_out(g_sd), .b_out(b_sd)
        );
        reg [23:0] in_rgb;
        reg        in_hs, in_vs, in_de, in_ce;
        always @(posedge clk) begin
            in_rgb <= is_fb ? fb_rgb : {r_sd, g_sd, b_sd};
            in_hs  <= is_fb ? fb_hs : hs_sd;
            in_vs  <= is_fb ? fb_vs : vs_sd;
            in_de  <= is_fb ? fb_de : !(hb_sd || vb_sd);
            in_ce  <= is_fb ? 1'b1 : ce_sd;
        end
        scanlines_analogizer #(0) u_sl (
            .clk(clk), .scanlines(sc_fx[1:0]), .din(in_de ? in_rgb : 24'd0),
            .hs_in(in_hs), .vs_in(in_vs), .de_in(in_de), .ce_in(in_ce),
            .dout(sl_rgb), .hs_out(sl_hs), .vs_out(sl_vs), .de_out(sl_de), .ce_out()
        );
    end else begin : g_nodbl
        assign sl_rgb = s_de ? s_rgb : 24'd0;      // solo frame buffer, sin scanlines
        assign sl_hs = s_hs; assign sl_vs = s_vs; assign sl_de = s_de;
    end endgenerate

    reg de_q;
    assign dac_de = de_q;

    always @(*) begin
        dac_r = s_rgb[23:18] & {6{s_de}};
        dac_g = s_rgb[15:10] & {6{s_de}};
        dac_b = s_rgb[7:2]   & {6{s_de}};
        dac_hs = s_cs; dac_vs = 1'b1; dac_blank_n = s_de; de_q = s_de;
        case (video_type)
            4'd1: begin                        // RGsB
                dac_hs = 1'b1; dac_vs = s_cs;
            end
            4'd2: if (EN_YPBPR) begin          // YPbPr
                dac_r = ypp[23:18]; dac_g = ypp[15:10]; dac_b = ypp[7:2];
                dac_hs = 1'b1; dac_vs = ypp_cs; dac_blank_n = 1'b1; de_q = ypp_de;
            end
            4'd3, 4'd4: if (EN_YC) begin       // Y/C: croma por R, luma por G
                dac_r = yc[23:18]; dac_g = yc[15:10]; dac_b = yc[7:2];
                dac_hs = yc_cs; dac_vs = 1'b1; dac_blank_n = 1'b1;
            end
            4'd5, 4'd6, 4'd7, 4'd8, 4'd9: begin // SVGA
                dac_r = sl_rgb[23:18]; dac_g = sl_rgb[15:10]; dac_b = sl_rgb[7:2];
                dac_hs = sl_hs; dac_vs = sl_vs; dac_blank_n = 1'b1; de_q = sl_de;
            end
            default: ;                         // RGBS
        endcase
    end
endmodule
`default_nettype wire
