// SPDX-License-Identifier: GPL-3.0-or-later
// 3-stage synchronizer (same as analogizer_synch in the Ikari Warriors core).
// Shift register inference is disabled so that the stages remain named
// registers (the .sdc false paths point at stage_1).
`default_nettype none
(* altera_attribute = "-name AUTO_SHIFT_REGISTER_RECOGNITION OFF" *)
module analogizer_sync #(parameter integer WIDTH = 1) (
    input  wire             clk,
    input  wire [WIDTH-1:0] i,
    output reg  [WIDTH-1:0] o
);
    reg [WIDTH-1:0] stage_1, stage_2;
    always @(posedge clk) {o, stage_2, stage_1} <= {stage_2, stage_1, i};
endmodule
`default_nettype wire
