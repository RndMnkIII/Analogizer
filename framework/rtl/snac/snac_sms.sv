// SPDX-License-Identifier: GPL-3.0-or-later
// Sega Master System controller (1 player) over SNAC, switch in position A.
// Pin map taken from @RndMnkIII's SMS core (analogizer branch):
//   Up      DB9-1  bank1[6]      Down   DB9-2  bank1[7]
//   Left    DB9-3  pin30         Right  DB9-4  bank0[6]
//   TL      DB9-6  pin31         TR     DB9-9  bank0[5]      TH DB9-7 bank0[7]
//
// WARNING: bank1[7:6] shares its direction with the video clock and B[5:1] of the
// DAC. To read Up/Down the WHOLE bank has to be turned into an input for a
// moment. This is done once per line, at the start of blanking, when the DAC is
// already black. Runs on clk_vo (DAC clock).
`default_nettype none
module snac_sms #(
    parameter integer GUARD = 8,              // cycles after the picture ends
    parameter integer SETTLE = 8              // cycles with the bank as input
)(
    input  wire        clk,                   // clk_vo
    input  wire        ena,
    input  wire        de,                    // DAC active picture
    input  wire [7:6]  bk1_in,
    input  wire        pin30_in,
    input  wire        pin31_in,
    input  wire [7:5]  bk0_in,
    output reg         release_bk1 = 1'b0,    // 1: bank1 as input
    output reg  [15:0] key = 16'd0,
    output reg         th = 1'b0
);
    reg        de_q = 1'b0;
    reg [15:0] c = 16'd0;                     // 0: idle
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
            if (de) begin release_bk1 <= 1'b0; c <= 16'd0; end   // never during the picture
            // s2 = {bk0[7], bk0[6], bk0[5], pin31, pin30}; active low
            key <= {10'd0,
                    ~s2[2],            // [5] B = TR
                    ~s2[1],            // [4] A = TL
                    ~s2[3],            // [3] right
                    ~s2[0],            // [2] left
                    ~updown[7],        // [1] down
                    ~updown[6]};       // [0] up
            th <= ~s2[4];
        end
    end
endmodule
`default_nettype wire
