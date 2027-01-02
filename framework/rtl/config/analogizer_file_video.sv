// SPDX-License-Identifier: GPL-3.0-or-later
// Video options of analogizer.bin: lines, rotation and refresh rate.
// Implements the "rules for cores" of the format, published with Analogizer Toolbox
// (docs/analogizer-bin.md). Checked against its vectors by sim/run_file.sh.
//
//   lines     0 native       1 480i/576i   2 480p/576p   (3 reads as 0)
//   rotation  0 none         1 90 CW       2 90 CCW      (3 reads as 0)
//   refresh   0 auto         1 original    2 standard    (3 reads as 0)
//
// A file written before these options existed has them at 0.
`default_nettype none
module analogizer_file_video #(
    parameter       EN_ROTATE = 1'b1,
    parameter [1:0] EN_LINES  = 2'b11        // [0] 480i  [1] 480p in this build
)(
    input  wire        ena,                  // Analogizer on
    input  wire [3:0]  video_type,
    input  wire [1:0]  lines_raw, rotation_raw, refresh_raw,
    output wire [1:0]  lines,                // what applies to this output
    output wire [1:0]  rotation,
    output wire        refresh_std           // 1: the standard rate is wanted (59.94 Hz)
);
    // only RGBS, RGsB and YPbPr have lines and rotation
    wire tv = ena && video_type <= 4'd2;
    assign lines    = !tv ? 2'd0 :
                      (lines_raw == 2'd1 && EN_LINES[0]) ? 2'd1 :
                      (lines_raw == 2'd2 && EN_LINES[1]) ? 2'd2 : 2'd0;
    // rotation needs 480 lines
    assign rotation = (EN_ROTATE && lines != 2'd0 && rotation_raw != 2'd3) ? rotation_raw : 2'd0;
    // auto: standard for YPbPr and for 480 lines, original for everything else
    wire auto_std   = tv && (video_type == 4'd2 || lines != 2'd0);
    assign refresh_std = ena && (refresh_raw == 2'd2 || (refresh_raw != 2'd1 && auto_std));
endmodule
`default_nettype wire
