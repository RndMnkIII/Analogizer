// SPDX-License-Identifier: GPL-3.0-or-later
// Decide el camino de video a partir del tipo de analogizer.bin y del menu.
//
//   video_type  0 RGBS  1 RGsB  2 YPbPr  3 Y/C NTSC  4 Y/C PAL  5..9 SVGA
//   fmt_menu    0 nativo (240p)   1 480i   2 480p   3 SVGA/VESA
//   rot_menu    0 sin giro        1 90 CW  2 90 CCW
//
// Reglas:
//   * El giro exige como minimo 480i: nunca hay 240p girado.
//   * RGBS, RGsB e Y/C son de 15 kHz: 240p o 480i.
//   * YPbPr: 240p, 480i o 480p.
//   * SVGA sin giro y sin VESA: doblador de lineas (scandoubler), nunca girado.
//   * En un build sin camino nativo (perfil HD) todo sale por el frame buffer.
`default_nettype none
module anlg_mode_select #(
    parameter EN_NATIVE = 1'b1,
    parameter EN_DOUBLER = 1'b1,
    parameter EN_FB = 1'b1,
    parameter EN_ROTATE = 1'b1,
    parameter [2:0] EN_MODES = 3'b111        // [0] 480i  [1] 480p  [2] VESA
)(
    input  wire [3:0] video_type,
    input  wire [1:0] fmt_menu,
    input  wire [1:0] rot_menu,
    output reg  [1:0] path,                  // 0 nativo, 1 scandoubler, 2 frame buffer
    output reg  [1:0] mode,                  // 0 480i, 1 480p, 2 VESA
    output reg  [1:0] rot
);
    wire is_svga = video_type >= 4'd5 && video_type <= 4'd9;
    wire is_ypbpr = video_type == 4'd2;
    wire [1:0] rot_req = (EN_FB && EN_ROTATE && rot_menu != 2'd3) ? rot_menu : 2'd0;

    reg       want_fb;
    reg [1:0] want_mode;

    always @* begin
        if (is_svga) begin
            want_fb   = rot_req != 2'd0 || fmt_menu == 2'd3 || !EN_DOUBLER;
            want_mode = 2'd2;
        end else if (is_ypbpr) begin
            want_fb   = rot_req != 2'd0 || fmt_menu == 2'd1 || fmt_menu == 2'd2 || !EN_NATIVE;
            want_mode = fmt_menu == 2'd2 ? 2'd1 : 2'd0;
        end else begin
            want_fb   = rot_req != 2'd0 || fmt_menu == 2'd1 || !EN_NATIVE;
            want_mode = 2'd0;
        end

        if (want_fb && EN_FB && EN_MODES[want_mode]) begin
            path = 2'd2; mode = want_mode; rot = rot_req;
        end else begin
            path = (is_svga && EN_DOUBLER) ? 2'd1 : 2'd0;
            mode = 2'd0; rot = 2'd0;
        end
    end
endmodule
`default_nettype wire
