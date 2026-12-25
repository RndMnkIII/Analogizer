// Prueba de integracion del modulo generado `analogizer` (ejemplo 03): se
// configura por el bridge como lo haria la Pocket y se observan los pines del
// puerto de cartucho.
`timescale 1ns/1ps
module tb;
    localparam real T = 1e9 / 52.263896e6;
    reg clk = 0, clk74 = 0;
    always #(T / 2.0) clk = ~clk;
    always #6.734 clk74 = ~clk74;

    // juego 288x216 a ~59,94 Hz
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
    wire hit, fb_active, blank;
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
        .pocket_blank_screen(blank), .video_type(), .fb_active(fb_active),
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

    // mando SNES en el puerto 1 con A pulsado (bit 8 de la trama)
    integer si = 0;
    always @(posedge bk1[7]) si = 0;
    always @(posedge bk1[6]) si++;
    assign bk0 = d0 ? 4'bzzzz : {2'b11, 1'b1, si != 8};
    assign p31 = d31 ? 1'bz : 1'b1;

    // contadores por cuadro de juego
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
    // analogizer.bin es un fichero little-endian: en el bridge big-endian llega al reves;
    // los registros del menu llegan como numero tal cual
    task cfg(input [31:0] v); write(32'hF7000000, {v[7:0], v[15:8], v[23:16], v[31:24]}); endtask
    task frames(input integer n); repeat (n) @(posedge vb); #1000; endtask
    task check(input string what, input integer got, input integer lo, input integer hi);
        if (got < lo || got > hi) begin errors++; $display("  ERR %-40s %0d (esperado %0d..%0d)", what, got, lo, hi); end
        else $display("  ok  %-40s %0d", what, got);
    endtask
    task setv(input integer vtype, input integer fmt, input integer rot);
        cfg(32'h23 | (vtype << 10));                     // SNES, activado
        write(32'hF7000004, fmt);
        write(32'hF7000008, rot);
        frames(5);
    endtask

    initial begin
        setv(0, 0, 0);
        check("RGBS 240p: pulsos HS por cuadro", e31, 258, 265);
        check("RGBS 240p: frame buffer parado", fb_active, 0, 0);
        check("RGBS 240p: ciclos con rojo encendido", nlit, 400000, 520000);
        check("SNES: p1 = A", p1[15:0], 16'h0010, 16'h0010);
        check("tipo de mando en p1[31:28]", p1[31:28], 1, 1);
        setv(0, 1, 0);
        check("RGBS 480i: frame buffer activo", fb_active, 1, 1);
        check("RGBS 480i: pulsos sync por campo", e31, 268, 276);
        check("RGBS 480i: rojo encendido", nlit, 400000, 700000);
        setv(0, 0, 1);
        check("RGBS girado fuerza 480i", fb_active, 1, 1);
        setv(1, 0, 0);
        check("RGsB: sync por el pin SOG", e30, 258, 265);
        check("RGsB: pin HS quieto", e31, 0, 0);
        setv(2, 2, 2);
        check("YPbPr 480p girado: sync por SOG", e30, 520, 530);
        setv(5, 0, 0);
        check("SVGA scandoubler: HS por cuadro", e31, 515, 532);
        check("SVGA scandoubler: frame buffer parado", fb_active, 0, 0);
        setv(5, 3, 1);
        check("VGA 640x480 girado: HS por cuadro", e31, 522, 528);
        check("VGA 640x480 girado: VS por cuadro", e30, 1, 1);
        setv(3, 0, 0);
        check("Y/C NTSC: sync compuesto", e31, 255, 270);
        write(32'hF700000C, 2);                              // mando 1 -> jugador 2
        frames(2);
        check("asignacion P1->P2: p2 = A", p2[15:0], 16'h0010, 16'h0010);
        check("asignacion P1->P2: p1 = Pocket", p1[31:28], 1, 1);
        cfg(32'h4023);                                       // apagar pantalla
        frames(2);
        check("apagar pantalla de la Pocket", blank, 1, 1);
        if (errors) begin $display("FALLO (%0d)", errors); $fatal(1); end
        $display("OK");
        $finish;
    end
endmodule
