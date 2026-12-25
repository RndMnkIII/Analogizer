// SPDX-License-Identifier: GPL-3.0-or-later
// Ejemplo: consumir el teclado y el raton PS/2 del modulo `analogizer` (dominio clk).
//   kbd_code_new es un nivel: se usa su flanco de subida.
//   Codigos "set 2": F0 = tecla soltada, E0 = tecla extendida.
//   mouse_valid es un pulso de un ciclo por paquete.
`default_nettype none
module uso_teclado_raton (
    input  wire              clk,
    input  wire              kbd_ena,
    input  wire              kbd_code_new,
    input  wire [7:0]        kbd_code,
    input  wire              mouse_valid,
    input  wire [2:0]        mouse_btn,
    input  wire signed [8:0] mouse_dx, mouse_dy,
    output reg               espacio = 1'b0,        // barra espaciadora pulsada
    output reg               arriba = 1'b0,         // flecha arriba (E0 75)
    output reg  [9:0]        cursor_x = 10'd160,
    output reg  [9:0]        cursor_y = 10'd120,
    output reg               disparo = 1'b0
);
    reg new_q = 1'b0, suelta = 1'b0, ext = 1'b0;

    function automatic [9:0] limita(input signed [11:0] v, input [9:0] maximo);
        limita = v < 0 ? 10'd0 : v > $signed({2'b0, maximo}) ? maximo : v[9:0];
    endfunction

    always @(posedge clk) begin
        new_q <= kbd_code_new;
        if (!kbd_ena) begin
            espacio <= 1'b0; arriba <= 1'b0; suelta <= 1'b0; ext <= 1'b0;
        end else if (kbd_code_new && !new_q) begin
            if (kbd_code == 8'hF0)      suelta <= 1'b1;
            else if (kbd_code == 8'hE0) ext <= 1'b1;
            else begin
                if (!ext && kbd_code == 8'h29) espacio <= !suelta;
                if (ext && kbd_code == 8'h75)  arriba <= !suelta;
                suelta <= 1'b0; ext <= 1'b0;
            end
        end
        if (mouse_valid) begin
            cursor_x <= limita($signed({2'b0, cursor_x}) + mouse_dx, 10'd319);
            cursor_y <= limita($signed({2'b0, cursor_y}) - mouse_dy, 10'd239);   // PS/2: +Y es arriba
            disparo  <= mouse_btn[0];
        end
    end
endmodule
`default_nettype wire
