// Test of the SNAC hub with controller models: SNES (serial latch),
// Master System (read window on bank1) and PSX with Multitap.
`timescale 1ns/1ps
module tb;
    reg clk = 0;
    always #10 clk = ~clk;                          // 50 MHz
    reg rst = 1, ena = 1;
    reg [4:0] type_ = 0;
    wire [15:0] p1, p2, p3, p4, p5;
    wire [31:0] j1, j2, j3, j4;
    wire sticks, n64s, rel, th, d0, p30d, p30o, p31d, p31o;
    wire [7:4] o0;
    wire [7:6] o1;
    reg  [7:4] in0;
    reg  [7:6] in1;
    reg  in30 = 1, in31 = 1;
    reg  de = 0;

    analogizer_snac #(.CLK_HZ(50_000_000), .EN_SNES(1'b1), .EN_SMS(1'b1), .EN_PSX_MTAP(1'b1)) dut (
        .clk(clk), .rst(rst), .ena(ena), .cont_type(type_),
        .p1_key(p1), .p2_key(p2), .p3_key(p3), .p4_key(p4), .p5_key(p5),
        .p1_joy(j1), .p2_joy(j2), .p3_joy(j3), .p4_joy(j4), .has_sticks(sticks), .stick_is_n64(n64s),
        .kbd_code_new(), .kbd_code(), .mouse_valid(), .mouse_btn(), .mouse_dx(), .mouse_dy(), .mouse_dz(),
        .mouse_ready(), .gun_ena(1'b0), .gun_poll_tgl(1'b0), .gun_seen(), .gun_done_tgl(), .gun_ok(),
        .gun_upd1(), .gun_upd2(), .gun_ok2(), .gun_btn(), .gun_x(), .gun_y(), .gun_btn2(), .gun_x2(), .gun_y2(),
        .clk_vo(clk), .dac_de(de), .sms_release_bk1(rel), .sms_th(th),
        .bk0_in(in0), .bk1_in(in1), .pin30_in(in30), .pin31_in(in31),
        .bk0_dir(d0), .bk0_out(o0), .bk1_out(o1),
        .pin30_dir(p30d), .pin30_out(p30o), .pin31_dir(p31d), .pin31_out(p31o));

    // 64 us video line for SMS
    integer lc = 0;
    always @(posedge clk) begin
        lc <= lc == 3199 ? 0 : lc + 1;
        de <= lc < 2600;
    end

    integer errors = 0, bad_release = 0;
    always @(posedge clk) if (rel && de && lc > 2) bad_release++;

    task check(input string what, input [63:0] got, input [63:0] exp);
        if (got !== exp) begin errors++; $display("  ERR %s: %h expected %h", what, got, exp); end
        else $display("  ok  %s: %h", what, got);
    endtask

    // ---------------- SNES: B,Y,Sel,Start,Up,Down,Left,Right,A,X,L,R
    reg [15:0] sn1 = 0, sn2 = 0;                    // bit n = n-th button pressed
    integer si = 0;
    wire s_lat = o1[7], s_clk = o1[6];
    always @(posedge s_lat) si = 0;
    always @(posedge s_clk) if (type_ == 5'h03) si++;

    // ---------------- PSX Multitap
    wire sck = p30o, cmd = p31o, att = o1[6];
    reg dat = 1, ack = 1, next_long = 0, is_long = 0;
    integer nb = 0, bi = 0, nlong = 0, nshort = 0, nblk = 0;
    reg [7:0] rxm = 0;
    reg [7:0] ans [0:34];
    reg present_tap = 1;
    reg [7:0] pads [0:31];
    always @(negedge att) if (type_ == 5'h17 || type_ == 5'h18) begin
        nb = 0; bi = 0; is_long = next_long; next_long = 0;
        for (int i = 0; i < 35; i++) ans[i] = 8'hFF;
        if (is_long) begin ans[1] = 8'h80; ans[2] = 8'h5A; for (int i = 0; i < 32; i++) ans[3 + i] = pads[i]; nlong++; end
        else begin ans[1] = 8'h41; ans[2] = 8'h5A; nshort++; end
    end
    always @(negedge sck) if (!att && present_tap) dat <= ans[nb][bi];
    always @(posedge sck) if (!att) begin
        rxm[bi] = cmd;
        if (bi == 7) begin
            if (nb == 0 && rxm != 8'h01) begin errors++; $display("  ERR first byte %h", rxm); end
            if (nb == 1 && rxm != 8'h42) begin errors++; $display("  ERR second byte %h", rxm); end
            if (nb == 2 && rxm == 8'h01) next_long = 1;
            if (is_long && nb >= 3 && (nb - 3) % 8 == 0) begin        // start of each slot block
                nblk++;
                if (rxm != 8'h42) begin errors++; $display("  ERR block byte %0d: %h, expected 42", nb, rxm); end
            end
            bi = 0;
            if (present_tap && nb < (is_long ? 34 : 4)) begin ack <= #8000 1'b0; ack <= #11000 1'b1; end
            nb++;
        end else bi++;
    end

    // ---------------- pins according to type
    always @* begin
        in0 = 4'hF; in1 = 2'($urandom); in30 = 1; in31 = 1;
        if (type_ == 5'h03) begin in0[4] = ~sn1[si]; in0[5] = ~sn2[si]; end
        if (type_ == 5'h16) begin
            in1 = rel ? 2'b10 : 2'b00;              // up pressed only if read with the bank released
            in30 = 1'b1; in31 = 1'b0; in0[6] = 1'b0; in0[5] = 1'b1; in0[7] = 1'b1;   // right + TL
        end
        if (type_ == 5'h17 || type_ == 5'h18) begin in0[7] = dat; in0[6] = ack; end
    end

    task run(input integer ms); repeat (ms * 50_000) @(posedge clk); endtask

    initial begin
        for (int i = 0; i < 32; i++) pads[i] = 8'hFF;
        // A: analog, START+CROSS; B: digital, UP+CIRCLE; C: empty; D: digital, SQUARE
        pads[0] = 8'h73; pads[1] = 8'h5A; pads[2] = 8'hF7; pads[3] = 8'hBF;
        pads[4] = 8'h10; pads[5] = 8'h20; pads[6] = 8'h30; pads[7] = 8'h40;
        pads[8] = 8'h41; pads[9] = 8'h5A; pads[10] = 8'hEF; pads[11] = 8'hDF;
        pads[24] = 8'h41; pads[25] = 8'h5A; pads[26] = 8'hFF; pads[27] = 8'h7F;
        repeat (20) @(posedge clk); rst = 0;

        $display("SNES");
        type_ = 5'h03;
        sn1 = 16'h0000; sn1[0] = 1; sn1[4] = 1;              // B + up
        sn2 = 16'h0000; sn2[8] = 1; sn2[3] = 1;              // A + start
        run(5);
        check("p1 (B, up)", p1, 16'h0021);
        check("p2 (A, start)", p2, 16'h8010);

        $display("Master System");
        type_ = 5'h16; run(2);
        check("p1 (up, right, TL)", p1, 16'h0019);
        check("bank1 released during the picture", bad_release, 0);

        $display("PSX multitap");
        type_ = 5'h18; run(40);
        check("p1 (start, cross)", p1, 16'h8020);
        check("p2 (up, circle)", p2, 16'h0011);
        check("p3 (empty)", p3, 16'h0000);
        check("p4 (square)", p4, 16'h0080);
        check("p1 axes {ry,rx,ly,lx}", j1, 32'h20104030);
        check("p2 axes (digital)", j2, 32'h80808080);
        check("sticks present", sticks, 1);
        check("alternates request/read", (nlong > 1 && nshort - nlong >= 0 && nshort - nlong <= 1), 1);

        check("block start bytes checked", nblk >= 8, 1);

        $display("no multitap");
        present_tap = 0; dat = 1; run(30);
        check("p1 is zero", p1, 16'h0000);

        if (errors) begin $display("FALLO (%0d)", errors); $fatal(1); end
        $display("OK");
        $finish;
    end
endmodule
