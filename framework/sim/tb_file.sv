// analogizer_config + analogizer_file_video against the vectors published with the
// format (sim/data/analogizer-bin-vectors.json, turned into text by run_file.sh).
// Also checks that the reserved value 3 reads as 0 in the three fields.
`timescale 1ns/1ps
module tb;
    reg clk = 0, clk74 = 0;
    always #5 clk = ~clk;
    always #6.734 clk74 = ~clk74;
    reg [31:0] d = 0; reg wr = 0;
    wire ena, std; wire [3:0] vt; wire [1:0] l, r, f, ol, orot;
    analogizer_config #(.HONOR_ENABLE(1'b1)) u_c (
        .clk_74a(clk74), .bridge_endian_little(1'b0), .bridge_addr(32'hF7000000), .bridge_rd(1'b0), .bridge_wr(wr),
        .bridge_wr_data(d), .bridge_rd_hit(), .bridge_rd_data(), .clk(clk), .ena(ena), .snac_type(), .assignment(),
        .video_type(vt), .blank_screen(), .lines(l), .rotation(r), .refresh(f), .cfg_74a());
    analogizer_file_video u_v (.ena(ena), .video_type(vt), .lines_raw(l), .rotation_raw(r), .refresh_raw(f),
                               .lines(ol), .rotation(orot), .refresh_std(std));
    integer fd, n = 0, errors = 0, el, er, es; reg [31:0] w;
    task send(input [31:0] v);
        @(posedge clk74); d <= v; wr <= 1; @(posedge clk74); wr <= 0; repeat (8) @(posedge clk); #1;
    endtask
    initial begin
        fd = $fopen("build/vectors.txt", "r");
        if (fd == 0) $fatal(1, "build/vectors.txt not found");
        while ($fscanf(fd, "%h %d %d %d\n", w, el, er, es) == 4) begin       // bytes in file order
            send(w); n++;
            if (int'(ol) != el || int'(orot) != er || int'(std) != es) begin
                errors++; $display("  ERR %08x: lines %0d rot %0d std %0d, expected %0d %0d %0d", w, ol, orot, std, el, er, es);
            end
        end
        if (n < 100) $fatal(1, "only %0d vectors read", n);
        $display("  %0d vectors", n);
        // a reserved 3 behaves as 0. File bytes: 20, video << 2, {rotation, lines, 0}, refresh
        for (int v = 0; v < 10; v++) for (int i = 0; i < 3; i++) begin
            reg [4:0] a;
            reg [7:0] b2;
            b2 = i == 1 ? 8'h10 : 8'h00;                 // rotation only shows with 480 lines
            send({8'h20, 8'(v << 2), b2, 8'h00}); a = {ol, orot, std};
            send({8'h20, 8'(v << 2), b2 | (i == 0 ? 8'h30 : i == 1 ? 8'hC0 : 8'h00), i == 2 ? 8'h03 : 8'h00});
            if ({ol, orot, std} != a) begin errors++; $display("  ERR video %0d field %0d: 3 is not 0", v, i); end
        end
        if (errors) $fatal(1, "FAILED (%0d)", errors);
        $display("OK"); $finish;
    end
endmodule
