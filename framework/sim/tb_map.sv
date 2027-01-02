// analogizer_map.bin in the complete generated module (example 03, SNAC ports forced after the
// readers): the file goes in over the bridge and P1..P4 are read, as the Pocket and the core do.
`timescale 1ns/1ps
module tb;
    reg clk = 0, clk74 = 0;
    always #9.567 clk = ~clk;
    always #6.734 clk74 = ~clk74;
    reg [31:0] addr = 0, wdata = 0;
    reg wr = 0;
    wire [31:0] p1, p2, p3, p4;
    wire [15:0] p5;
    reg [31:0] pocket = 32'h1000_0000;
    reg        analog = 0;
    analogizer dut (.clk(clk), .clk_vo(clk), .clk_74a(clk74), .reset_n(1'b1), .pll_locked(1'b1),
                    .bridge_endian_little(1'b0), .bridge_addr(addr), .bridge_rd(1'b0), .bridge_wr(wr), .bridge_wr_data(wdata),
                    .cont1_key(pocket), .cont2_key(pocket), .cont3_key(pocket), .cont4_key(pocket),
                    .stick_analog(analog), .p1_key(p1), .p2_key(p2), .p3_key(p3), .p4_key(p4), .p5_key(p5), .video_type(vt), .refresh_std(rate));

    reg [7:0]  file [0:511];
    wire [3:0] vt;
    wire       rate;
    reg [31:0] table_ [0:31];
    integer errors = 0, tests = 0, t0, lat;
    reg [31:0] common_n64, core_snes;
    string nm [0:7] = '{"A", "B", "X", "Y", "L1", "R1", "L2", "R2"};

    task put(input [31:0] a, input [31:0] file_bytes);       // first byte of the file in [31:24]
        @(posedge clk74); addr <= a; wdata <= file_bytes; wr <= 1;
        @(posedge clk74); wr <= 0;
    endtask
    task settings(input [4:0] snac, input [3:0] assign_);
        reg [31:0] v;
        v = 32'h20 | 32'(snac) | (32'(assign_) << 6);
        put(32'hF7000000, {v[7:0], v[15:8], v[23:16], v[31:24]});
        repeat (200) @(posedge clk74);
    endtask
    task load(input string name, input [31:0] base, input integer words);
        $readmemh(name, file);
        for (int i = 0; i < words; i++) begin
            put(base + 4 * i, {file[4*i], file[4*i+1], file[4*i+2], file[4*i+3]});
            if (i < 32) table_[i] = {file[4*i+3], file[4*i+2], file[4*i+1], file[4*i]};
        end
        repeat (200) @(posedge clk74);
    endtask
    function automatic [7:0] model(input [31:0] w, input [7:0] k);
        for (int d = 0; d < 8; d++) begin
            reg [3:0] f; f = w[4*d +: 4];
            model[d] = w == 0 || f > 7 ? k[d] : k[f[2:0]];
        end
    endfunction
    task eq(input string what, input [31:0] got, input [31:0] want);
        tests++;
        if (got !== want) begin errors++; $display("  ERR %s: %h, expected %h", what, got, want); end
    endtask
    // the 256 button combinations on the four players, with different buttons on each one
    task sweep(input string what, input [31:0] w);
        integer e0; e0 = errors;
        for (int i = 0; i < 256; i++) begin
            reg [7:0] k1, k2, k3, k4;
            k1 = 8'(i); k2 = 8'(i * 7 + 3); k3 = ~k1; k4 = 8'(i * 31);
            // d-pad, Select, Start, L3 and R3 set: they must go through untouched
            force dut.u_top.k1 = {4'hA, k1, 4'h5}; force dut.u_top.k2 = {4'h5, k2, 4'hA};
            force dut.u_top.k3 = {4'hF, k3, 4'h0}; force dut.u_top.k4 = {4'h0, k4, 4'hF};
            repeat (90) @(posedge clk74);
            eq({what, " P1"}, p1[15:0], {4'hA, model(w, k1), 4'h5});
            eq({what, " P2"}, p2[15:0], {4'h5, model(w, k2), 4'hA});
            eq({what, " P3"}, p3[15:0], {4'hF, model(w, k3), 4'h0});
            eq({what, " P4"}, p4[15:0], {4'h0, model(w, k4), 4'hF});
        end
        $display("  %s %-46s map %h", errors == e0 ? "ok " : "ERR", what, w);
    endtask
    task press(input integer b);
        string s; s = "";
        force dut.u_top.k1 = 16'd1 << (4 + b);
        repeat (90) @(posedge clk74);
        for (int d = 0; d < 8; d++) if (p1[4 + d]) s = {s, " ", nm[d]};
        $display("       controller %-2s -> core%s", nm[b], s == "" ? " nothing" : s);
    endtask

    // one axis at a time, both ways: which ones move the d-pad. want = {RY, RX, LY, LX}
    task sticks(input string what, input [3:0] want);
        integer e0; e0 = errors;
        force dut.u_top.k1 = 16'h0;
        for (int a = 0; a < 4; a++) for (int s = 0; s < 2; s++) begin
            reg [31:0] j;
            j = 32'h80808080; j[8*a +: 8] = s ? 8'hF0 : 8'h10;
            force dut.u_top.j1 = j; repeat (90) @(posedge clk74);
            eq({what, " axis"}, p1[3:0], !want[a] ? 4'h0 : a & 1 ? (s ? 4'h2 : 4'h1) : (s ? 4'h8 : 4'h4));
        end
        force dut.u_top.j1 = 32'h80808080;
        $display("  %s sticks, %-38s LX %0d LY %0d RX %0d RY %0d", errors == e0 ? "ok " : "ERR", what, want[0], want[1], want[2], want[3]);
    endtask

    initial begin
        force dut.u_top.j1 = 32'h80808080; force dut.u_top.j2 = 32'h80808080;
        force dut.u_top.j3 = 32'h80808080; force dut.u_top.j4 = 32'h80808080;
        force dut.u_top.k5 = 16'h0;
        settings(5'h15, 5); sticks("N64, no file: the core reads them", 4'b0000);
        settings(5'h11, 5); sticks("PSX digital, no file", 4'b0011);
        settings(5'h03, 5);
        sweep("no file", 32'h0);
        load("build/map_common.hex", 32'hF7001000, 63);
        sweep("file cut short: ignored", 32'h0);
        load("build/map_major2.hex", 32'hF7001000, 64);
        sweep("file of an incompatible version: ignored", 32'h0);
        load("build/map_future.hex", 32'hF7001000, 128);        // version 1.9, 512 bytes, all that is new in use
        load("build/prof_future.hex", 32'hF7002000, 128);
        sweep("newer minor version, longer file: the same map", 32'h36527401);
        eq("  and its settings", vt, 0);
        put(32'hF7002000, 32'h0); repeat (200) @(posedge clk74);       // profile out of the way
        load("build/map_common.hex", 32'hF7001000, 64);
        sweep("common file, SNES", table_[3]);
        for (int b = 0; b < 8; b++) press(b);
        settings(5'h15, 5); common_n64 = table_[21]; sweep("common file, N64", table_[21]);
        settings(5'h01, 5); sweep("common file, DB15 (not in the file)", table_[1]);
        settings(5'h13, 5); sweep("reserved values", table_[19]);
        settings(5'h15, 5); sticks("N64, common file: as World Rally", 4'b0001);
        settings(5'h11, 5); sticks("PSX digital, common file: none", 4'b0000);
        settings(5'h13, 5); sticks("PSX analog, not in the common file", 4'b0000);
        analog = 1;
        settings(5'h15, 5); sticks("N64, file says LX, analog game", 4'b0000);
        settings(5'h13, 5); sticks("PSX analog, analog game", 4'b0000);
        settings(5'h11, 5); sticks("PSX digital, file says none, analog game", 4'b0000);
        load("build/map_core.hex", 32'hF7002000, 64);
        settings(5'h13, 5); sticks("PSX analog, file says RX RY, analog game", 4'b0000);
        analog = 0; repeat (200) @(posedge clk74);
        sticks("PSX analog, this core: right stick", 4'b1100);
        settings(5'h03, 5); core_snes = table_[3]; sweep("SNES in both files: the one of this core", table_[3]);
        load("build/map_common.hex", 32'hF7001000, 64);              // now in the other order
        settings(5'h03, 5); sweep("  the same, loaded in the other order", core_snes);
        settings(5'h15, 5); sweep("N64 only in the common file", common_n64);
        settings(5'h13, 5); sweep("PSX: this core asks for no change", 32'h0);
        eq("profile without settings: video of analogizer.bin", vt, 0);
        eq("profile without settings: assignment 5", dut.u_top.cfg_assign, 5);
        // profile with its own settings: N64, YPbPr 480i. analogizer.bin stays on SNES, RGBS
        load("build/prof.hex", 32'hF7002000, 64);
        settings(5'h03, 1);
        eq("profile with settings: video YPbPr", vt, 2);
        eq("profile with settings: 480i", dut.u_top.file_lines, 1);
        eq("profile with settings: standard rate", rate, 1);
        eq("profile with settings: controller N64", dut.u_top.snac_type, 5'h15);
        sweep("  N64 of the profile, map of the common file", common_n64);
        put(32'hF7002080, 32'h0); repeat (200) @(posedge clk74);       // settings of the profile off
        eq("back to analogizer.bin: video", vt, 0);
        eq("back to analogizer.bin: controller", dut.u_top.snac_type, 5'h03);
        $display("  ok  profile with and without its own settings");
        // the analogizer.bin settings are still there, and the Pocket's own buttons are not mapped
        settings(5'h03, 1);
        pocket = 32'h1000_0FF0; repeat (200) @(posedge clk74);
        eq("Pocket buttons untouched", p1, 32'h1000_0FF0);
        // delay, from the reader to the core
        force dut.u_top.k1 = 16'h0; repeat (200) @(posedge clk74);
        for (int i = 0; i < 40; i++) begin
            repeat (i) @(posedge clk74);
            force dut.u_top.k1 = 16'h0FF0; t0 = 0;
            while (p2[11:4] == 0) begin @(posedge clk74); t0++; end
            if (t0 > lat || i == 0) lat = t0;
            force dut.u_top.k1 = 16'h0; repeat (100) @(posedge clk74);
        end
        $display("  worst delay: %0d cycles of 74.25 MHz = %0.2f us", lat, lat / 74.25);
        if (lat > 80) errors++;
        if (errors) $fatal(1, "FAILED: %0d of %0d", errors, tests);
        $display("OK: %0d checks", tests);
        $finish;
    end
endmodule
