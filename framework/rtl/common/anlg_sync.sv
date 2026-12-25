// SPDX-License-Identifier: GPL-3.0-or-later
// Sincronizador de 3 etapas (igual que analogizer_synch del core Ikari Warriors).
// Se desactiva la inferencia de registros de desplazamiento para que las etapas
// sigan siendo registros con nombre (los cortes del .sdc apuntan a stage_1).
`default_nettype none
(* altera_attribute = "-name AUTO_SHIFT_REGISTER_RECOGNITION OFF" *)
module anlg_sync #(parameter integer WIDTH = 1) (
    input  wire             clk,
    input  wire [WIDTH-1:0] i,
    output reg  [WIDTH-1:0] o
);
    reg [WIDTH-1:0] stage_1, stage_2;
    always @(posedge clk) {o, stage_2, stage_1} <= {stage_2, stage_1, i};
endmodule
`default_nettype wire
