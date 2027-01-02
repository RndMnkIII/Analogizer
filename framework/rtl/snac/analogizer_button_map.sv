// SPDX-License-Identifier: GPL-3.0-or-later
// Button map of the SNAC controllers: analogizer_map.bin, common to all cores, and the
// profile of this core, core_<name>.bin. Everything in clk_74a.
//
// Table, the first 128 bytes of either file: 32 little-endian words of 32 bits, one per SNAC type ([4:0] of analogizer.bin).
// Word: 8 fields of 4 bits, one per button the core reads, from bit 0: A B X Y L1 R1 L2 R2.
// Field: the button of the controller that feeds it: 0 A, 1 B, 2 X, 3 Y, 4 L1, 5 R1, 6 L2, 7 R2,
//        8 none. 9-15 are reserved and leave the button as it is.
// A word of 0 is an empty entry: it says nothing about that controller.
//
// Two tables: +000 common to all cores, +100 for this core. For each controller the entry of
// this core is used, or else the common one, or else the buttons stay as they are. A table
// counts once its last word arrives, so a shorter file is ignored, and the order in which
// the Pocket loads the files does not matter.
//
// Controllers are read every few milliseconds, so one 8:1 multiplexer goes round all of them:
// 5 players x 8 buttons, under 1 us.
`default_nettype none
module analogizer_button_map (
    input  wire        clk,
    input  wire        wr,                   // write inside the 512 bytes of the tables
    input  wire [8:0]  wr_addr,
    input  wire [31:0] wr_data,              // already in file order: bit 0 is bit 0 of the word
    input  wire [4:0]  snac_type,
    input  wire [7:0]  in1, in2, in3, in4, in5,        // {R2, L2, R1, L1, Y, X, B, A}
    output reg  [7:0]  out1, out2, out3, out4, out5
);
    localparam [31:0] IDENTITY = 32'h76543210;

    // ---------------------------------------------------- tables
    (* ramstyle = "MLAB, no_rw_check" *) reg [31:0] mem [0:63];
    reg [1:0] ok = 2'b00;                    // [0] common  [1] this core
    always @(posedge clk) if (wr && wr_addr[1:0] == 2'd0 && !wr_addr[7]) begin
        mem[{wr_addr[8], wr_addr[6:2]}] <= wr_data;
        if (wr_addr[6:2] == 5'd0)  ok[wr_addr[8]] <= 1'b0;
        if (wr_addr[6:2] == 5'd31) ok[wr_addr[8]] <= 1'b1;
    end

    // the two tables are read in turns
    reg        bank = 1'b0, q_bank = 1'b0, q_ok = 1'b0;
    reg [31:0] q = 32'd0, own = 32'd0, map = IDENTITY;
    wire       used = q_ok && q != 32'd0;
    always @(posedge clk) begin
        bank   <= ~bank;
        q      <= mem[{bank, snac_type}];
        q_ok   <= ok[bank];
        q_bank <= bank;
        if (q_bank) own <= used ? q : 32'd0;
        else        map <= own != 32'd0 ? own : used ? q : IDENTITY;
    end

    // ---------------------------------------------------- one button per cycle
    reg [5:0] n = 6'd0;                      // {player, button}
    wire [2:0] player = n[5:3], dst = n[2:0];
    wire [3:0] field  = map[{dst, 2'b00} +: 4];
    wire [2:0] src    = field > 4'd8 ? dst : field[2:0];
    reg  [7:0] pad;
    always @* case (player)
        3'd0: pad = in1;
        3'd1: pad = in2;
        3'd2: pad = in3;
        3'd3: pad = in4;
        default: pad = in5;
    endcase
    wire bit_o = field != 4'd8 && pad[src];

    reg [6:0] work = 7'd0;                   // the first seven, so that a player changes at once
    always @(posedge clk) begin
        n    <= n == 6'd39 ? 6'd0 : n + 6'd1;
        work <= {bit_o, work[6:1]};
        if (dst == 3'd7) case (player)
            3'd0: out1 <= {bit_o, work};
            3'd1: out2 <= {bit_o, work};
            3'd2: out3 <= {bit_o, work};
            3'd3: out4 <= {bit_o, work};
            default: out5 <= {bit_o, work};
        endcase
    end
    initial {out1, out2, out3, out4, out5} = 40'd0;
endmodule
`default_nettype wire
