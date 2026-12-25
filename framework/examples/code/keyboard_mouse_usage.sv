// SPDX-License-Identifier: GPL-3.0-or-later
// Example: using the PS/2 keyboard and mouse of the `analogizer` module (clk domain).
//   kbd_code_new is a level: use its rising edge.
//   "Set 2" codes: F0 = key released, E0 = extended key.
//   mouse_valid is a one-cycle pulse per packet.
`default_nettype none
module keyboard_mouse_usage (
    input  wire              clk,
    input  wire              kbd_ena,
    input  wire              kbd_code_new,
    input  wire [7:0]        kbd_code,
    input  wire              mouse_valid,
    input  wire [2:0]        mouse_btn,
    input  wire signed [8:0] mouse_dx, mouse_dy,
    output reg               space = 1'b0,        // space bar held
    output reg               up = 1'b0,         // up arrow (E0 75)
    output reg  [9:0]        cursor_x = 10'd160,
    output reg  [9:0]        cursor_y = 10'd120,
    output reg               fire = 1'b0
);
    reg new_q = 1'b0, release_f = 1'b0, ext = 1'b0;

    function automatic [9:0] clamp(input signed [11:0] v, input [9:0] maximum);
        clamp = v < 0 ? 10'd0 : v > $signed({2'b0, maximum}) ? maximum : v[9:0];
    endfunction

    always @(posedge clk) begin
        new_q <= kbd_code_new;
        if (!kbd_ena) begin
            space <= 1'b0; up <= 1'b0; release_f <= 1'b0; ext <= 1'b0;
        end else if (kbd_code_new && !new_q) begin
            if (kbd_code == 8'hF0)      release_f <= 1'b1;
            else if (kbd_code == 8'hE0) ext <= 1'b1;
            else begin
                if (!ext && kbd_code == 8'h29) space <= !release_f;
                if (ext && kbd_code == 8'h75)  up <= !release_f;
                release_f <= 1'b0; ext <= 1'b0;
            end
        end
        if (mouse_valid) begin
            cursor_x <= clamp($signed({2'b0, cursor_x}) + mouse_dx, 10'd319);
            cursor_y <= clamp($signed({2'b0, cursor_y}) - mouse_dy, 10'd239);   // PS/2: +Y is up
            fire  <= mouse_btn[0];
        end
    end
endmodule
`default_nettype wire
