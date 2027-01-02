// SPDX-License-Identifier: GPL-3.0-or-later
// Picks the video path from analogizer.bin and, if the core has it, the menu.
//
//   video_type  0 RGBS  1 RGsB  2 YPbPr  3 Y/C NTSC  4 Y/C PAL  5..9 SVGA
//   file_lines  0 native (240p)   1 480i   2 480p   (already filtered by analogizer_file_video)
//   file_rot    0 no rotation     1 90 CW  2 90 CCW
//   fmt_menu    0 as the file     1 480i   2 480p   3 SVGA/VESA
//   rot_menu    0 as the file     1 90 CW  2 90 CCW
//
// With both menu options at 0 the file decides. Any other value there replaces it.
// Rules for the file: 480i and 480p on RGBS, RGsB and YPbPr; rotation only with them.
// Rules for the menu:
//   * Rotation requires at least 480i: there is never rotated 240p.
//   * RGBS, RGsB and Y/C are 15 kHz: 240p or 480i.
//   * YPbPr: 240p, 480i or 480p.
//   * SVGA without rotation and without VESA: line doubler (scandoubler), never rotated.
//   * In a build without the native path (HD profile) everything uses the frame buffer.
`default_nettype none
module analogizer_mode_select #(
    parameter EN_NATIVE = 1'b1,
    parameter EN_DOUBLER = 1'b1,
    parameter EN_FB = 1'b1,
    parameter EN_ROTATE = 1'b1,
    parameter [2:0] EN_MODES = 3'b111        // [0] 480i  [1] 480p  [2] VESA
)(
    input  wire [3:0] video_type,
    input  wire [1:0] file_lines, file_rot,
    input  wire [1:0] fmt_menu,
    input  wire [1:0] rot_menu,
    output reg  [1:0] path,                  // 0 native, 1 scandoubler, 2 frame buffer
    output reg  [1:0] mode,                  // 0 480i, 1 480p, 2 VESA
    output reg  [1:0] rot
);
    wire is_svga = video_type >= 4'd5 && video_type <= 4'd9;
    wire is_ypbpr = video_type == 4'd2;
    wire from_file = fmt_menu == 2'd0 && rot_menu == 2'd0;
    wire [1:0] rot_sel = from_file ? file_rot : rot_menu;
    wire [1:0] rot_req = (EN_FB && EN_ROTATE && rot_sel != 2'd3) ? rot_sel : 2'd0;

    reg       want_fb;
    reg [1:0] want_mode;

    always @* begin
        if (from_file && file_lines != 2'd0) begin
            want_fb   = 1'b1;
            want_mode = file_lines == 2'd2 ? 2'd1 : 2'd0;
        end else if (is_svga) begin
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
