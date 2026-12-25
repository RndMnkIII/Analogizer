// SPDX-License-Identifier: GPL-3.0-or-later
// Ajustes de Analogizer (analogizer.bin) a traves del bridge APF.
// Formato (compatible con Analogizer Toolbox):
//   [4:0] SNAC   [5] activado   [9:6] asignacion   [13:10] video
//   [14] apagar pantalla de la Pocket   [15] OSD   [18:16] region
// Con HONOR_ENABLE = 0 (comportamiento del core Ikari) la salida esta siempre
// activa y sin fichero se obtiene RGBS sin mando SNAC.
`default_nettype none
module anlg_config #(
    parameter [7:0] CONFIG_ADDR  = 8'hF7,
    parameter       HONOR_ENABLE = 1'b0
)(
    input  wire        clk_74a,
    input  wire        bridge_endian_little,
    input  wire [31:0] bridge_addr,
    input  wire        bridge_rd,
    input  wire        bridge_wr,
    input  wire [31:0] bridge_wr_data,
    output wire        bridge_rd_hit,
    output reg  [31:0] bridge_rd_data,
    // en clk (casi estaticos)
    input  wire        clk,
    output wire        ena,
    output wire [4:0]  snac_type,
    output wire [3:0]  assignment,
    output wire [3:0]  video_type,
    output wire        blank_screen
);
    function automatic [31:0] swap(input [31:0] d);
        swap = bridge_endian_little ? d : {d[7:0], d[15:8], d[23:16], d[31:24]};
    endfunction

    reg [31:0] cfg = 32'd0;
    assign bridge_rd_hit = bridge_addr[31:24] == CONFIG_ADDR;

    always @(posedge clk_74a) begin
        if (bridge_wr && bridge_rd_hit && bridge_addr[23:0] == 24'd0) cfg <= swap(bridge_wr_data);
        if (bridge_rd && bridge_rd_hit) bridge_rd_data <= bridge_addr[23:0] == 24'd0 ? swap(cfg) : 32'd0;
    end

    wire [31:0] s;
    anlg_sync #(.WIDTH(32)) u_s (.clk(clk), .i(cfg), .o(s));

    assign ena          = HONOR_ENABLE ? s[5] : 1'b1;
    assign snac_type    = s[4:0];
    assign assignment   = s[9:6];
    assign video_type   = s[13:10];
    assign blank_screen = s[14] & ena;
endmodule
`default_nettype wire
