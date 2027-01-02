// SPDX-License-Identifier: GPL-3.0-or-later
// Player assignment: every value Analogizer Toolbox writes in analogizer.bin [9:6].
// The file goes in over the bridge; the four SNAC ports are forced after the readers.
`timescale 1ns/1ps
module tb;
    reg clk = 0, clk74 = 0;
    always #7 clk = ~clk;
    always #6.7 clk74 = ~clk74;

    reg [31:0] addr = 0, wdata = 0;
    reg wr = 0;
    wire [31:0] p1, p2, p3, p4;
    analogizer dut (.clk(clk), .clk_vo(clk), .clk_74a(clk74), .reset_n(1'b1), .pll_locked(1'b1),
                    .bridge_endian_little(1'b0), .bridge_addr(addr), .bridge_rd(1'b0), .bridge_wr(wr),
                    .bridge_wr_data(wdata),
                    .cont1_key(32'h0), .cont2_key(32'h0), .cont3_key(32'h0), .cont4_key(32'h0),
                    .p1_key(p1), .p2_key(p2), .p3_key(p3), .p4_key(p4));

    integer errors = 0;
    // SNAC port n holds 16'h00n0; 'want' is the port feeding P1..P4 (0 = none)
    task check(input [3:0] mode, input [15:0] want);
        reg [15:0] got;
        reg [31:0] v;
        v = 32'h23 | (32'(mode) << 6);                       // SNES, enabled
        @(posedge clk74); addr <= 32'hF7000000; wdata <= {v[7:0], v[15:8], v[23:16], v[31:24]}; wr <= 1;
        @(posedge clk74); wr <= 0;
        repeat (100) @(posedge clk74);                       // the button map takes up to 44
        got = {p1[7:4], p2[7:4], p3[7:4], p4[7:4]};
        if (got !== want) begin errors++; $display("  FAIL assignment %0d: ports %h (want %h)", mode, got, want); end
        else $display("  ok   assignment %0d: P1..P4 from ports %h", mode, got);
    endtask

    initial begin
        force dut.u_top.k1 = 16'h0010; force dut.u_top.k2 = 16'h0020;
        force dut.u_top.k3 = 16'h0030; force dut.u_top.k4 = 16'h0040;
        check(4'd0, 16'h1000);
        check(4'd1, 16'h0100);
        check(4'd2, 16'h1200);
        check(4'd3, 16'h2100);
        check(4'd4, 16'h0012);
        check(4'd5, 16'h1234);
        if (errors) $fatal(1);
        $display("OK");
        $finish;
    end
endmodule
