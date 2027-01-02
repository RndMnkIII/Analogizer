// SPDX-License-Identifier: GPL-3.0-or-later
// Button and stick map of the SNAC controllers: analogizer_map.bin, common to all cores, and the
// profile of this core, core_<name>.bin. Everything in clk_74a. Both files have 256 bytes:
//
// 000-07F  buttons: 32 little-endian words of 32 bits, one per SNAC type ([4:0] of analogizer.bin).
//          8 fields of 4 bits, one per button the core reads, from bit 0: A B X Y L1 R1 L2 R2.
//          Field: the button of the controller that feeds it, 0 A .. 7 R2. 8-15 are reserved and
//          leave the button as it is. The tools only write one-to-one maps.
// 0C0-0DF  sticks: one byte per SNAC type. [7] the entry is used. [3:0] axes that also move
//          the d-pad: 0 left X, 1 left Y, 2 right X, 3 right Y.
//
// 0FC-0FF  'A' 'M', major version (1), minor version. A file with another major version is ignored.
//          A new minor version only adds: what this module does not know is left alone.
//
// An entry at 0 is empty: it says nothing about that controller. For each controller the entry of
// this core is used, or else the common one, or else nothing changes. A file counts once
// its version word arrives, so a shorter one is ignored, and the order in which the Pocket loads
// the files does not matter. Files may grow in the future: the caller only passes the first 256 bytes.
//
// Controllers are read every few milliseconds, so one 8:1 multiplexer goes round all of them:
// 5 players x 8 buttons, under 1 us.
`default_nettype none
module analogizer_button_map (
    input  wire        clk,
    input  wire        wr,                   // write inside the two files
    input  wire [8:0]  wr_addr,              // [8] 0 common, 1 this core
    input  wire [31:0] wr_data,              // already in file order: bit 0 is bit 0 of the word
    input  wire [4:0]  snac_type,
    input  wire [7:0]  in1, in2, in3, in4, in5,        // {R2, L2, R1, L1, Y, X, B, A}
    output reg  [4:0]  axes,                 // {entry used, right Y, right X, left Y, left X}
    output reg  [7:0]  out1, out2, out3, out4, out5
);
    localparam [31:0] IDENTITY = 32'h76543210;
    localparam [23:0] VERSION  = {8'd1, "M", "A"};

    // ---------------------------------------------------- tables
    (* ramstyle = "MLAB, no_rw_check" *) reg [31:0] mem [0:63];
    reg [1:0] ok = 2'b00;                    // [0] common  [1] this core
    (* ramstyle = "MLAB, no_rw_check" *) reg [31:0] mem_ax [0:15];
    wire [5:0] word = wr_addr[7:2];
    always @(posedge clk) if (wr && wr_addr[1:0] == 2'd0) begin
        if (!word[5])           mem[{wr_addr[8], word[4:0]}]    <= wr_data;
        if (word[5:3] == 3'd6)  mem_ax[{wr_addr[8], word[2:0]}] <= wr_data;
        if (word == 6'd0)  ok[wr_addr[8]] <= 1'b0;
        if (word == 6'd63) ok[wr_addr[8]] <= wr_data[23:0] == VERSION;
    end

    // the two tables are read in turns
    reg        bank = 1'b0, q_bank = 1'b0, q_ok = 1'b0;
    reg [31:0] q = 32'd0, own = 32'd0, map = IDENTITY;
    reg [31:0] q_ax = 32'd0;
    reg [4:0]  own_ax = 5'd0;
    wire       used = q_ok && q != 32'd0;
    wire [7:0] ax   = q_ok ? q_ax[{snac_type[1:0], 3'b000} +: 8] : 8'd0;
    wire [4:0] ax_e = ax[7] ? {1'b1, ax[3:0]} : 5'd0;
    always @(posedge clk) begin
        bank   <= ~bank;
        q      <= mem[{bank, snac_type}];
        q_ax   <= mem_ax[{bank, snac_type[4:2]}];
        q_ok   <= ok[bank];
        q_bank <= bank;
        if (q_bank) begin
            own    <= used ? q : 32'd0;
            own_ax <= ax_e;
        end else begin
            map    <= own != 32'd0 ? own : used ? q : IDENTITY;
            axes   <= own_ax[4] ? own_ax : ax_e;
        end
    end

    // ---------------------------------------------------- one button per cycle
    reg [5:0] n = 6'd0;                      // {player, button}
    wire [2:0] player = n[5:3], dst = n[2:0];
    wire [3:0] field  = map[{dst, 2'b00} +: 4];
    wire [2:0] src    = field[3] ? dst : field[2:0];
    reg  [7:0] pad;
    always @* case (player)
        3'd0: pad = in1;
        3'd1: pad = in2;
        3'd2: pad = in3;
        3'd3: pad = in4;
        default: pad = in5;
    endcase
    wire bit_o = pad[src];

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
    initial axes = 5'd0;
    initial {out1, out2, out3, out4, out5} = 40'd0;
endmodule
`default_nettype wire
