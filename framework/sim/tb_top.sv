// Integration test of the generated `analogizer` module (example 03): it is
// configured over the bridge as the Pocket would do it, and the cartridge
// port pins are observed.
`timescale 1ns/1ps
module tb;
    localparam real T = 1e9 / 52.263896e6;
    reg clk = 0, clk74 = 0;
    always #(T / 2.0) clk = ~clk;
    always #6.734 clk74 = ~clk74;

    // 288x216 game at ~59.94 Hz
    integer cnt = 0, hc = 0, vc = 0;
    reg ce = 0, hb = 1, vb = 1, hs = 0, vs = 0;
    always @(posedge clk) begin
        ce <= 0;
        if (cnt == 7) begin
            cnt <= 0; ce <= 1;
            hb <= hc >= 288; vb <= vc >= 216;
            hs <= hc >= 320 && hc < 352; vs <= vc >= 232 && vc < 235;
            if (hc == 414) begin hc <= 0; vc <= vc == 262 ? 0 : vc + 1; end else hc <= hc + 1;
        end else cnt <= cnt + 1;
    end

    reg [31:0] addr = 0, wdata = 0;
    reg wr = 0, rd = 0;
    wire [31:0] rdata, p1, p2;
    wire hit, fb_active, blank, rate;
    wire [21:16] a0, a1;
    wire [15:0] dq0, dq1;
    wire adv0, ce0, oe0, we0, adv1, ce1, oe1, we1;
    wire [7:0] bk1, bk2, bk3;
    wire [7:4] bk0;
    wire p30, p31, d0, d1, d2, d3, d30, d31;

    analogizer dut (
        .clk_74a(clk74), .clk(clk), .clk_vo(clk), .reset_n(1'b1), .pll_locked(1'b1),
        .bridge_endian_little(1'b0), .bridge_addr(addr), .bridge_rd(rd), .bridge_wr(wr), .bridge_wr_data(wdata),
        .bridge_rd_hit(hit), .bridge_rd_data(rdata),
        .ce_pix(ce), .r(8'hFF), .g(8'h80), .b(8'h40), .hs(hs), .vs(vs), .hblank(hb), .vblank(vb),
        .pocket_blank_screen(blank), .video_type(), .fb_active(fb_active), .refresh_std(rate),
        .cont1_key(32'h10000000), .cont2_key(32'h0), .cont3_key(32'h0), .cont4_key(32'h0),
        .cont1_joy(32'h0), .cont2_joy(32'h0), .cont3_joy(32'h0), .cont4_joy(32'h0),
        .p1_key(p1), .p2_key(p2), .p3_key(), .p4_key(), .p1_joy(), .p2_joy(), .p3_joy(), .p4_joy(),
        .p5_key(), .kbd_ena(), .kbd_code_new(), .kbd_code(), .mouse_valid(), .mouse_btn(), .mouse_dx(),
        .mouse_dy(), .mouse_dz(), .sms_th(), .gun_game(1'b0), .gun_cal_btn(1'b0), .gun_adj_btn(5'd0),
        .gun_active(), .gun_two(), .gun_aim_x(), .gun_aim_y(), .gun_aim2_x(), .gun_aim2_y(), .gun_fire(),
        .gun_bomb(), .gun_coin(), .gun_fire2(), .gun_bomb2(), .gun_sync_low(),
        .cram0_a(a0), .cram0_dq(dq0), .cram0_adv_n(adv0), .cram0_ce_n(ce0), .cram0_oe_n(oe0), .cram0_we_n(we0),
        .cram1_a(a1), .cram1_dq(dq1), .cram1_adv_n(adv1), .cram1_ce_n(ce1), .cram1_oe_n(oe1), .cram1_we_n(we1),
        .cart_tran_bank2(bk2), .cart_tran_bank2_dir(d2), .cart_tran_bank3(bk3), .cart_tran_bank3_dir(d3),
        .cart_tran_bank1(bk1), .cart_tran_bank1_dir(d1), .cart_tran_bank0(bk0), .cart_tran_bank0_dir(d0),
        .cart_tran_pin30(p30), .cart_tran_pin30_dir(d30), .cart_pin30_pwroff_reset(),
        .cart_tran_pin31(p31), .cart_tran_pin31_dir(d31));
    psram_model r0 (.a(a0), .dq(dq0), .adv_n(adv0), .ce_n(ce0), .oe_n(oe0), .we_n(we0));
    psram_model r1 (.a(a1), .dq(dq1), .adv_n(adv1), .ce_n(ce1), .oe_n(oe1), .we_n(we1));

    // SNES pad on port 1 with A pressed (bit 8 of the frame)
    integer si = 0;
    always @(posedge bk1[7]) si = 0;
    always @(posedge bk1[6]) si++;
    assign bk0 = d0 ? 4'bzzzz : {2'b11, 1'b1, si != 8};
    assign p31 = d31 ? 1'bz : 1'b1;

    // counters per game frame
    integer n_bk31 = 0, n_bk30 = 0, lit = 0, e31 = 0, e30 = 0, nlit = 0;
    always @(negedge bk3[1]) n_bk31++;
    always @(negedge bk3[0]) n_bk30++;
    always @(posedge clk) if (bk3[7:2] != 0) lit++;
    always @(posedge vb) begin e31 = n_bk31; e30 = n_bk30; nlit = lit; n_bk31 = 0; n_bk30 = 0; lit = 0; end

    integer errors = 0;
    task write(input [31:0] a, input [31:0] d);
        @(posedge clk74); addr <= a; wdata <= d; wr <= 1;
        @(posedge clk74); wr <= 0;
    endtask
    // analogizer.bin is a little-endian file: on the big-endian bridge it arrives reversed;
    // menu registers arrive as plain numbers
    task cfg(input [31:0] v); write(32'hF7000000, {v[7:0], v[15:8], v[23:16], v[31:24]}); endtask
    task frames(input integer n); repeat (n) @(posedge vb); #1000; endtask
    task check(input string what, input integer got, input integer lo, input integer hi);
        if (got < lo || got > hi) begin errors++; $display("  ERR %-40s %0d (expected %0d..%0d)", what, got, lo, hi); end
        else $display("  ok  %-40s %0d", what, got);
    endtask
    task setv(input integer vtype, input integer fmt, input integer rot);
        cfg(32'h23 | (vtype << 10));                     // SNES, enabled
        write(32'hF7000004, fmt);
        write(32'hF7000008, rot);
        frames(5);
    endtask

    // everything from analogizer.bin, menu untouched
    task setf(input integer vtype, input integer lines, input integer rot, input integer refresh);
        write(32'hF7000004, 0);
        write(32'hF7000008, 0);
        cfg(32'h23 | (vtype << 10) | (lines << 20) | (rot << 22) | (refresh << 24));
        frames(5);
    endtask

    initial begin
        setv(0, 0, 0);
        check("RGBS 240p: HS pulses per frame", e31, 258, 265);
        check("RGBS 240p: frame buffer stopped", fb_active, 0, 0);
        check("RGBS 240p: cycles with red lit", nlit, 400000, 520000);
        check("SNES: p1 = A", p1[15:0], 16'h0010, 16'h0010);
        check("controller type in p1[31:28]", p1[31:28], 1, 1);
        setv(0, 1, 0);
        check("RGBS 480i: frame buffer active", fb_active, 1, 1);
        check("RGBS 480i: sync pulses per field", e31, 268, 276);
        check("RGBS 480i: red lit", nlit, 400000, 700000);
        setv(0, 0, 1);
        check("RGBS rotated forces 480i", fb_active, 1, 1);
        setv(1, 0, 0);
        check("RGsB: sync on the SOG pin", e30, 258, 265);
        check("RGsB: HS pin idle", e31, 0, 0);
        setv(2, 2, 2);
        check("YPbPr 480p rotated: sync on SOG", e30, 520, 530);
        setv(5, 0, 0);
        check("SVGA scandoubler: HS per frame", e31, 515, 532);
        check("SVGA scandoubler: frame buffer stopped", fb_active, 0, 0);
        setv(5, 3, 1);
        check("VGA 640x480 rotated: HS per frame", e31, 522, 528);
        check("VGA 640x480 rotated: VS per frame", e30, 1, 1);
        setv(3, 0, 0);
        check("Y/C NTSC: composite sync", e31, 255, 270);
        // the same paths, asked for by analogizer.bin
        setf(0, 0, 0, 0);
        check("file, RGBS native: HS per frame", e31, 258, 265);
        check("file, RGBS native: original rate", rate, 0, 0);
        setf(0, 1, 0, 0);
        check("file, RGBS 480i: pulses per field", e31, 268, 276);
        check("file, RGBS 480i: standard rate", rate, 1, 1);
        setf(0, 2, 1, 1);
        check("file, RGBS 480p rotated: pulses per frame", e31, 520, 530);
        check("file, RGBS 480p, original rate", rate, 0, 0);
        setf(2, 1, 2, 0);
        check("file, YPbPr 480i rotated: SOG pulses", e30, 268, 276);
        setf(2, 2, 0, 0);
        check("file, YPbPr 480p: SOG pulses", e30, 520, 530);
        setf(2, 0, 1, 0);
        check("file, YPbPr native ignores rotation", fb_active, 0, 0);
        check("file, YPbPr native: standard rate", rate, 1, 1);
        setf(3, 2, 1, 0);
        check("file, Y/C ignores lines and rotation", fb_active, 0, 0);
        check("file, Y/C: original rate", rate, 0, 0);
        setf(5, 1, 1, 0);
        check("file, scandoubler ignores lines", e31, 515, 532);
        setf(0, 2, 0, 0);
        write(32'hF7000004, 1);                              // the core menu, if any, wins
        frames(5);
        check("menu 480i over file 480p", e31, 268, 276);
        write(32'hF7000004, 0);
        cfg(32'h23 | (3 << 10) | (1 << 6));                  // assignment 1: pad 1 -> player 2
        frames(2);
        check("assignment P1->P2: p2 = A", p2[15:0], 16'h0010, 16'h0010);
        check("assignment P1->P2: p1 = Pocket", p1[31:28], 1, 1);
        cfg(32'h4023);                                       // blank screen
        frames(2);
        check("blank the Pocket screen", blank, 1, 1);
        if (errors) begin $display("FALLO (%0d)", errors); $fatal(1); end
        $display("OK");
        $finish;
    end
endmodule
