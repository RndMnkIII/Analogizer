// SPDX-License-Identifier: GPL-3.0-or-later
// PSX reader with the SCPH-1070 Multitap on port 1 (4 players).
// NEW in this framework: verified in simulation only, not tested on hardware.
//
// Protocol (psx-spx, "Multitap Controller Access", method 1):
//   * Sending 01h as third byte does not change the current reply: it asks for the
//     NEXT transfer to be long. Request and long read alternate.
//   * Long reply: Hi-Z, 80h, 5Ah and 4 blocks of 8 bytes (ID, 5Ah, buttons x2,
//     axes x4). Empty slots return FFh.
//   * The request only works with a controller in slot A.
// SPI: clock idles high, LSB first, data changes on the falling edge and is
// sampled on the rising one. ACK is awaited after each byte (with a timeout).
`default_nettype none
module snac_psx_multitap #(
    parameter integer CLK_HZ = 50_000_000,
    parameter integer SCK_HZ = 250_000,
    parameter integer POLL_US = 4000          // between transfers
)(
    input  wire        clk,
    input  wire        ena,
    output reg         sck = 1'b1,
    output reg         cmd = 1'b1,
    output reg         att_n = 1'b1,
    input  wire        dat,
    input  wire        ack_n,
    output reg  [63:0] key = 64'd0,           // 4 x 16, Pocket format
    output reg  [127:0] joy = {4{32'h80808080}},
    output reg  [3:0]  present = 4'd0
);
    localparam integer HALF = CLK_HZ / (2 * SCK_HZ);
    localparam integer US = CLK_HZ / 1_000_000;
    localparam integer GAP = US * 2;                 // after ACK
    localparam integer ACK_TO = US * 100;            // ACK timeout
    localparam integer SETUP = US * 20;              // ATT -> first bit
    localparam integer IDLE_T = US * POLL_US;

    localparam [2:0] S_IDLE = 3'd0, S_SETUP = 3'd1, S_LOW = 3'd2, S_HIGH = 3'd3,
                     S_ACK = 3'd4, S_GAP = 3'd5, S_END = 3'd6;
    reg [2:0]  st = S_IDLE;
    reg [31:0] t = 32'd0;
    reg [2:0]  nbit = 3'd0;
    reg [5:0]  nbyte = 6'd0;
    reg [7:0]  tx = 8'h01, rx = 8'd0;
    reg        long_xfer = 1'b0;              // this transfer reads the 4 controllers
    reg [1:0]  dat_s = 2'b11, ack_s = 2'b11;
    reg        ack_q = 1'b1, ack_seen = 1'b0;
    reg [7:0]  slot [0:7];
    reg        id_ok = 1'b0;

    wire [5:0] last_byte = long_xfer ? 6'd34 : 6'd4;
    wire [5:0] k = nbyte - 6'd3;              // byte within the 32 data bytes

    function automatic [15:0] pad_key(input [7:0] l, input [7:0] h);
        pad_key = {~l[3], ~l[0], ~l[2], ~l[1], ~h[1], ~h[0], ~h[3], ~h[2],
                   ~h[7], ~h[4], ~h[6], ~h[5], ~l[5], ~l[7], ~l[6], ~l[4]};
    endfunction

    // In the long read each 8-byte slot block (bytes 3, 11, 19, 27) starts with the
    // read command 42h. psx-spx PR 218 (measured on an SCPH-1070): with 00h there, one
    // long reply is followed by garbage on every later access.
    function automatic [7:0] tx_byte(input [5:0] n);
        if (long_xfer && n[2:0] == 3'd3) return 8'h42;
        case (n)
            6'd0: tx_byte = 8'h01;
            6'd1: tx_byte = 8'h42;
            6'd2: tx_byte = long_xfer ? 8'h00 : 8'h01;     // ask for the long reply
            default: tx_byte = 8'h00;
        endcase
    endfunction

    wire [7:0] next_tx = tx_byte(st == S_SETUP ? nbyte : nbyte + 6'd1);
    wire [7:0] slot_id = slot[0];
    wire       slot_pad = slot_id == 8'h41 || slot_id == 8'h73 || slot_id == 8'h53;
    wire       slot_analog = slot_id != 8'h41;

    always @(posedge clk) begin
        dat_s <= {dat_s[0], dat};
        ack_s <= {ack_s[0], ack_n};
        ack_q <= ack_s[1];
        if (ack_q & ~ack_s[1]) ack_seen <= 1'b1;
        t <= t + 32'd1;
        if (!ena) begin
            st <= S_IDLE; t <= 0; att_n <= 1'b1; sck <= 1'b1; cmd <= 1'b1;
            long_xfer <= 1'b0; key <= 64'd0; joy <= {4{32'h80808080}}; present <= 4'd0;
        end else case (st)
            S_IDLE: if (t >= IDLE_T) begin att_n <= 1'b0; nbyte <= 6'd0; id_ok <= 1'b0; t <= 0; st <= S_SETUP; end
            S_SETUP: if (t >= SETUP) begin
                tx <= next_tx; nbit <= 3'd0; sck <= 1'b0; cmd <= next_tx[0]; t <= 0; st <= S_LOW;
            end
            S_LOW: if (t >= HALF - 1) begin
                sck <= 1'b1; rx <= {dat_s[1], rx[7:1]}; ack_seen <= 1'b0; t <= 0; st <= S_HIGH;
            end
            S_HIGH: if (t >= HALF - 1) begin
                if (nbit != 3'd7) begin
                    nbit <= nbit + 3'd1; sck <= 1'b0; cmd <= tx[nbit + 3'd1]; t <= 0; st <= S_LOW;
                end else begin
                    cmd <= 1'b1; t <= 0; st <= S_ACK;
                    if (long_xfer) begin
                        if (nbyte == 6'd1) id_ok <= rx == 8'h80;
                        if (nbyte == 6'd2) id_ok <= id_ok && rx == 8'h5A;
                        if (nbyte >= 6'd3) begin
                            slot[k[2:0]] <= rx;
                            if (k[2:0] == 3'd7 && id_ok) begin
                                present[k[4:3]] <= slot_pad;
                                key[k[4:3]*16 +: 16] <= slot_pad ? pad_key(slot[2], slot[3]) : 16'd0;
                                // {ry, rx, ly, lx}
                                joy[k[4:3]*32 +: 32] <= (slot_pad && slot_analog) ? {slot[5], slot[4], rx, slot[6]}
                                                                                  : 32'h80808080;
                            end
                        end
                    end
                end
            end
            S_ACK: begin
                if (nbyte == last_byte) begin st <= S_END; t <= 0; end
                else if (ack_seen) begin st <= S_GAP; t <= 0; end
                else if (t >= ACK_TO) begin                     // nobody answers
                    st <= S_END; t <= 0;
                    key <= 64'd0; joy <= {4{32'h80808080}}; present <= 4'd0;
                end
            end
            S_GAP: if (t >= GAP) begin
                nbyte <= nbyte + 6'd1; nbit <= 3'd0; sck <= 1'b0;
                tx <= next_tx; cmd <= next_tx[0]; t <= 0; st <= S_LOW;
            end
            S_END: if (t >= GAP) begin
                att_n <= 1'b1; long_xfer <= ~long_xfer; t <= 0; st <= S_IDLE;
            end
            default: st <= S_IDLE;
        endcase
    end
endmodule
`default_nettype wire
