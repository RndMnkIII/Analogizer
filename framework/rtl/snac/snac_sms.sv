// SPDX-License-Identifier: GPL-3.0-or-later
// Mando Sega Master System (1 jugador) por SNAC, interruptor en posicion A.
// Mapa de pines tomado del core SMS de @RndMnkIII (rama analogizer):
//   Arriba  DB9-1  bank1[6]      Abajo  DB9-2  bank1[7]
//   Izq.    DB9-3  pin30         Der.   DB9-4  bank0[6]
//   TL      DB9-6  pin31         TR     DB9-9  bank0[5]      TH DB9-7 bank0[7]
//
// ATENCION: bank1[7:6] comparte direccion con el reloj de video y B[5:1] del
// DAC. Para leer Arriba/Abajo hay que poner TODO el banco como entrada un
// instante. Aqui se hace una vez por linea, al empezar el blanking, cuando el
// DAC ya esta en negro. Funciona en clk_vo (reloj del DAC).
`default_nettype none
module snac_sms #(
    parameter integer GUARD = 8,              // ciclos tras acabar la imagen
    parameter integer SETTLE = 8              // ciclos con el banco como entrada
)(
    input  wire        clk,                   // clk_vo
    input  wire        ena,
    input  wire        de,                    // imagen activa del DAC
    input  wire [7:6]  bk1_in,
    input  wire        pin30_in,
    input  wire        pin31_in,
    input  wire [7:5]  bk0_in,
    output reg         release_bk1 = 1'b0,    // 1: bank1 como entrada
    output reg  [15:0] key = 16'd0,
    output reg         th = 1'b0
);
    reg        de_q = 1'b0;
    reg [15:0] c = 16'd0;                     // 0: en reposo
    reg [7:6]  updown = 2'b11;
    reg [4:0]  s1 = 5'h1F, s2 = 5'h1F;

    always @(posedge clk) begin
        de_q <= de;
        s1 <= {bk0_in, pin31_in, pin30_in};
        s2 <= s1;
        if (!ena) begin
            c <= 16'd0; release_bk1 <= 1'b0; key <= 16'd0; th <= 1'b0; updown <= 2'b11;
        end else begin
            if (de_q & ~de) c <= 16'd1;
            else if (c != 16'd0) c <= c + 16'd1;
            if (c == 16'(GUARD)) release_bk1 <= 1'b1;
            if (c == 16'(GUARD + SETTLE)) begin updown <= bk1_in; release_bk1 <= 1'b0; c <= 16'd0; end
            if (de) begin release_bk1 <= 1'b0; c <= 16'd0; end   // nunca durante la imagen
            // s2 = {bk0[7], bk0[6], bk0[5], pin31, pin30}; activo a nivel bajo
            key <= {10'd0,
                    ~s2[2],            // [5] B = TR
                    ~s2[1],            // [4] A = TL
                    ~s2[3],            // [3] derecha
                    ~s2[0],            // [2] izquierda
                    ~updown[7],        // [1] abajo
                    ~updown[6]};       // [0] arriba
            th <= ~s2[4];
        end
    end
endmodule
`default_nettype wire
