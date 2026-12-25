// SPDX-License-Identifier: GPL-3.0-or-later
// The Pocket's cellular PSRAM in asynchronous mode, one 16-bit access.
// From ikari_psram (@RndMnkIII), with the latency as a parameter:
// LAT = ceil(75 ns * f_clk). Each access takes LAT + 3 cycles.
`default_nettype none
module analogizer_psram #(parameter integer LAT = 4) (
    input  wire         clk,
    input  wire         start,
    input  wire         write,
    input  wire [17:0]  addr,
    input  wire [15:0]  wdata,
    output reg          done = 1'b0,
    output reg  [15:0]  rdata,
    output reg  [21:16] a = 6'd0,
    inout  wire [15:0]  dq,
    output reg          adv_n = 1'b1,
    output reg          ce_n = 1'b1,
    output reg          oe_n = 1'b1,
    output reg          we_n = 1'b1
);
    reg        dq_oe = 1'b0;
    reg [15:0] dq_out;
    assign dq = dq_oe ? dq_out : 16'hZZZZ;

    reg [4:0]  c = 5'd0;
    reg        wr;
    reg [15:0] data;

    always @(posedge clk) begin
        done <= 1'b0;
        if (c == 5'd0) begin
            if (start) begin
                wr <= write; data <= wdata;
                a <= {4'd0, addr[17:16]}; dq_out <= addr[15:0]; dq_oe <= 1'b1;
                ce_n <= 1'b0; adv_n <= 1'b0;
                c <= 5'd1;
            end
        end else begin
            c <= c + 5'd1;
            if (c == 5'd1) adv_n <= 1'b1;
            if (c == 5'd2) begin
                if (wr) begin dq_out <= data; we_n <= 1'b0; end
                else    begin dq_oe <= 1'b0; oe_n <= 1'b0; end
            end
            if (c == 5'(LAT + 1) && wr) we_n <= 1'b1;
            if (c == 5'(LAT + 2)) begin
                if (!wr) rdata <= dq;
                done <= 1'b1; ce_n <= 1'b1; oe_n <= 1'b1; dq_oe <= 1'b0; c <= 5'd0;
            end
        end
    end
endmodule
`default_nettype wire
