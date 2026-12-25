// SPDX-License-Identifier: GPL-3.0-or-later
// Ejemplo: fuente de video de prueba para validar el Analogizer sin ningun juego.
// Barras de color al 100 % arriba, rampa de grises abajo y un borde blanco de
// 1 pixel (para ajustar overscan y ver si el giro va en el sentido correcto:
// el cuadrado rojo marca la esquina superior izquierda del origen).
//
// Con clk = 48 MHz, DIV = 8 (6 MHz), 382 x 262 -> 15,71 kHz y 59,94 Hz.
// TOML correspondiente: width = 256, height = 224, pixel_clock_hz = 6_000_000.
`default_nettype none
module test_pattern #(
    parameter integer DIV = 8,
    parameter integer H_ACT = 256, H_TOTAL = 382, HS_START = 290, HS_LEN = 28,
    parameter integer V_ACT = 224, V_TOTAL = 262, VS_START = 236, VS_LEN = 3
)(
    input  wire       clk,
    output reg        ce_pix = 1'b0,
    output reg  [7:0] r = 8'd0, g = 8'd0, b = 8'd0,
    output reg        hs = 1'b0, vs = 1'b0,
    output reg        hblank = 1'b1, vblank = 1'b1
);
    reg [7:0] cnt = 8'd0;
    reg [9:0] x = 10'd0, y = 10'd0;

    wire [2:0] bar = 3'(x / (H_ACT / 8));
    wire       border = x == 0 || x == H_ACT - 1 || y == 0 || y == V_ACT - 1;
    wire       corner = x >= 4 && x < 20 && y >= 4 && y < 20;

    always @(posedge clk) begin
        ce_pix <= 1'b0;
        if (cnt != 8'(DIV - 1)) cnt <= cnt + 8'd1;
        else begin
            cnt <= 8'd0;
            ce_pix <= 1'b1;
            hblank <= x >= H_ACT;
            vblank <= y >= V_ACT;
            hs <= x >= HS_START && x < HS_START + HS_LEN;       // ~4,7 us
            vs <= y >= VS_START && y < VS_START + VS_LEN;       // 3 lineas
            if (border)       {r, g, b} <= 24'hFFFFFF;
            else if (corner)  {r, g, b} <= 24'hFF0000;
            else if (y < 160) begin      // blanco, amarillo, cian, verde, magenta, rojo, azul, negro
                r <= {8{~bar[1]}};
                g <= {8{~bar[2]}};
                b <= {8{~bar[0]}};
            end else          {r, g, b} <= {3{x[7:0]}};
            if (x != 10'(H_TOTAL - 1)) x <= x + 10'd1;
            else begin
                x <= 10'd0;
                y <= y == 10'(V_TOTAL - 1) ? 10'd0 : y + 10'd1;
            end
        end
    end
endmodule
`default_nettype wire
