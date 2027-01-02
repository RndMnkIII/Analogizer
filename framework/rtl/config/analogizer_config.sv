// SPDX-License-Identifier: GPL-3.0-or-later
// Analogizer settings (analogizer.bin) over the APF bridge.
// Format (compatible with Analogizer Toolbox):
//   [4:0] SNAC   [5] enabled   [9:6] assignment   [13:10] video
//   [14] blank the Pocket screen   [15] OSD   [18:16] region
//   [21:20] lines   [23:22] rotation   [25:24] refresh rate
// The profile of this core (core_<name>.bin) is loaded at PROFILE_OFS and has a word with the
// same format at 080. If its bit 5 is set it replaces the whole word of analogizer.bin.
// The profile counts once its last word arrives with a format version this core knows.
// With HONOR_ENABLE = 0 (as in the Ikari core) the output is always on and
// without a file you get RGBS with no SNAC controller.
`default_nettype none
module analogizer_config #(
    parameter [7:0] CONFIG_ADDR  = 8'hF7,
    parameter       HONOR_ENABLE = 1'b0,
    parameter       EN_PROFILE   = 1'b1,
    parameter [23:0] PROFILE_OFS = 24'h002000
)(
    input  wire        clk_74a,
    input  wire        bridge_endian_little,
    input  wire [31:0] bridge_addr,
    input  wire        bridge_rd,
    input  wire        bridge_wr,
    input  wire [31:0] bridge_wr_data,
    output wire        bridge_rd_hit,
    output reg  [31:0] bridge_rd_data,
    // in clk (quasi-static)
    input  wire        clk,
    output wire        ena,
    output wire [4:0]  snac_type,
    output wire [3:0]  assignment,
    output wire [3:0]  video_type,
    output wire        blank_screen,
    output wire [1:0]  lines, rotation, refresh,   // as written; see analogizer_file_video
    // in clk_74a, for a core that changes clk itself to reach the refresh rate
    output wire [31:0] cfg_74a
);
    function automatic [31:0] swap(input [31:0] d);
        swap = bridge_endian_little ? d : {d[7:0], d[15:8], d[23:16], d[31:24]};
    endfunction

    localparam [23:0] VERSION = {8'd1, "M", "A"};      // bytes 'A' 'M' 1 and the minor version, not checked
    reg  [31:0] shared = 32'd0, profile = 32'd0;
    reg         profile_ok = 1'b0;
    wire [31:0] cfg = (EN_PROFILE && profile_ok && profile[5]) ? profile : shared;
    wire [31:0] d = swap(bridge_wr_data);
    assign bridge_rd_hit = bridge_addr[31:24] == CONFIG_ADDR;

    always @(posedge clk_74a) begin
        if (bridge_wr && bridge_rd_hit && bridge_addr[23:0] == 24'd0) shared <= swap(bridge_wr_data);
        if (EN_PROFILE && bridge_wr && bridge_rd_hit) case (bridge_addr[23:0])
            PROFILE_OFS:          profile_ok <= 1'b0;
            PROFILE_OFS + 24'h80: profile    <= d;
            PROFILE_OFS + 24'hFC: profile_ok <= d[23:0] == VERSION;
            default: ;
        endcase
        if (bridge_rd && bridge_rd_hit) bridge_rd_data <= bridge_addr[23:0] == 24'd0 ? swap(cfg) : 32'd0;
    end

    wire [31:0] s;
    analogizer_sync #(.WIDTH(32)) u_s (.clk(clk), .i(cfg), .o(s));

    assign ena          = HONOR_ENABLE ? s[5] : 1'b1;
    assign snac_type    = s[4:0];
    assign assignment   = s[9:6];
    assign video_type   = s[13:10];
    assign blank_screen = s[14] & ena;
    assign lines        = s[21:20];
    assign rotation     = s[23:22];
    assign refresh      = s[25:24];
    assign cfg_74a      = cfg;
endmodule
`default_nettype wire
