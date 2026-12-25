// SPDX-License-Identifier: GPL-3.0-or-later
// Concentrador SNAC modular. Cada familia de mandos se incluye con su EN_*; lo
// que no se habilita no se sintetiza (ni hace falta listar su fichero).
// Reparto de pines y frecuencias de sondeo de @RndMnkIII; los lectores estan en
// rtl/vendor.
//
// Codigos de analogizer.bin (bits 4:0):
//   00 nada   01 DB15   02 NES   03 SNES   04 PCE 2b  05 PCE 6b  06 PCE multitap
//   09 DB15 rapido      0B SNES A,B<->X,Y
//   0C PS/2+NES  0D PS/2+SNES  0E PS/2+DB15  0F solo PS/2
//   10 PSX  11 PSX rapido  12 PSX analogico  13 PSX analogico rapido
//   15 N64
//   Propios de este framework (el Configurator oficial no los conoce):
//   16 SMS (interruptor A)   17 PSX multitap   18 PSX multitap analogico
`default_nettype none
module anlg_snac #(
    parameter integer CLK_HZ = 50_000_000,
    parameter EN_DB15 = 1'b0, EN_NES = 1'b0, EN_SNES = 1'b0,
    parameter EN_PCE = 1'b0, EN_PCE_MTAP = 1'b0, EN_SMS = 1'b0,
    parameter EN_PSX = 1'b0, EN_PSX_MTAP = 1'b0, EN_GUNCON = 1'b0,
    parameter EN_N64 = 1'b0, EN_PS2 = 1'b0,
    parameter integer N64_PADS = 4,
    parameter [4:0] CODE_SMS = 5'h16, CODE_PSXM = 5'h17, CODE_PSXM_A = 5'h18
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        ena,
    input  wire [4:0]  cont_type,

    output reg  [15:0] p1_key, p2_key, p3_key, p4_key, p5_key,
    output reg  [31:0] p1_joy, p2_joy, p3_joy, p4_joy,
    output wire        has_sticks,
    output wire        stick_is_n64,

    // PS/2
    output wire        kbd_code_new,
    output wire [7:0]  kbd_code,
    output wire        mouse_valid,
    output wire [2:0]  mouse_btn,
    output wire signed [8:0] mouse_dx, mouse_dy,
    output wire signed [4:0] mouse_dz,
    output wire        mouse_ready,

    // GunCon (los puertos del guncon_sio; el posicionamiento va fuera)
    input  wire        gun_ena,
    input  wire        gun_poll_tgl,
    output wire        gun_seen, gun_done_tgl, gun_ok, gun_upd1, gun_upd2, gun_ok2,
    output wire [15:0] gun_btn, gun_x, gun_y, gun_btn2, gun_x2, gun_y2,

    // SMS: su ventana de lectura va con el reloj del DAC
    input  wire        clk_vo,
    input  wire        dac_de,
    output wire        sms_release_bk1,
    output wire        sms_th,

    // pines (nivel leido y valor/direccion a imponer)
    input  wire [7:4]  bk0_in,
    input  wire [7:6]  bk1_in,
    input  wire        pin30_in,
    input  wire        pin31_in,
    output reg         bk0_dir,
    output reg  [7:4]  bk0_out,
    output reg  [7:6]  bk1_out,
    output reg         pin30_dir, pin30_out,
    output reg         pin31_dir, pin31_out
);
    // ------------------------------------------------------------ decodificacion
    wire on = ena && !rst;
    wire sel_db15 = on && EN_DB15 && (cont_type == 5'h01 || cont_type == 5'h09 || cont_type == 5'h0E);
    wire sel_nes  = on && EN_NES  && (cont_type == 5'h02 || cont_type == 5'h0C);
    wire sel_snes = on && EN_SNES && (cont_type == 5'h03 || cont_type == 5'h0B || cont_type == 5'h0D);
    wire sel_serl = sel_db15 || sel_nes || sel_snes;
    wire sel_pce  = on && EN_PCE && (cont_type == 5'h04 || cont_type == 5'h05);
    wire sel_pcem = on && EN_PCE_MTAP && cont_type == 5'h06;
    wire sel_psx  = on && EN_PSX && cont_type[4:2] == 3'b100;              // 10..13
    wire sel_psxm = on && EN_PSX_MTAP && (cont_type == CODE_PSXM || cont_type == CODE_PSXM_A);
    wire sel_sms  = on && EN_SMS && cont_type == CODE_SMS;
    wire sel_n64  = on && EN_N64 && cont_type == 5'h15;
    wire ps2      = on && EN_PS2 && cont_type >= 5'h0C && cont_type <= 5'h0F;
    wire conf_b   = sel_psx || sel_psxm;

    assign has_sticks   = (sel_psx && cont_type[1]) || (sel_psxm && cont_type == CODE_PSXM_A) || sel_n64;
    assign stick_is_n64 = sel_n64;

    // ------------------------------------------------------------ sondeo
    function automatic [31:0] step_of(input integer hz);
        step_of = 32'(((64'd1 << 32) * 64'(2 * hz)) / 64'(CLK_HZ));
    endfunction
    localparam [31:0] ST_PCE  = step_of(40_000), ST_PCEM = step_of(80_000);
    localparam [31:0] ST_DB15 = step_of(200_000), ST_DB15F = step_of(400_000), ST_NES = step_of(50_000);
    localparam [31:0] ST_PSX  = step_of(125_000), ST_PSXF = step_of(250_000);

    reg [31:0] step = 32'd0;
    always @(posedge clk) begin
        if (sel_db15)      step <= cont_type == 5'h09 ? ST_DB15F : ST_DB15;
        else if (sel_nes || sel_snes) step <= ST_NES;
        else if (sel_pce)  step <= ST_PCE;
        else if (sel_pcem) step <= ST_PCEM;
        else if (sel_psx)  step <= cont_type[0] ? ST_PSXF : ST_PSX;
        else               step <= 32'd0;
    end
    reg [4:0] type_q = 5'd0;
    reg       restart = 1'b1;
    always @(posedge clk) begin type_q <= cont_type; restart <= rst || type_q != cont_type; end

    wire stb;
    clock_divider_fract u_div (.i_clk(clk), .i_rst(restart), .i_step(step), .o_stb(stb));

    wire mouse_clk_oe, mouse_dat_oe, mouse_busy;

    // ------------------------------------------------------------ DB15 / NES / SNES
    wire [15:0] sl_p1, sl_p2;
    wire        sl_clk, sl_clk2, sl_lat;
    generate if (EN_DB15 || EN_NES || EN_SNES) begin : g_serlatch
        wire [3:0] kind = cont_type == 5'h0C ? 4'h2 : cont_type == 5'h0D ? 4'h3 :
                          cont_type == 5'h0E ? 4'h1 : cont_type[3:0];
        // DB15 sin PS/2: el dato puede venir por IO3 o por IO6 (cables cruzados)
        wire d1 = (sel_db15 && !ps2) ? bk0_in[4] & pin31_in : bk0_in[4];
        serlatch_game_controller #(.MASTER_CLK_FREQ(CLK_HZ)) u_sl (
            .i_clk(clk), .i_rst(restart | mouse_busy | ~sel_serl), .game_controller_type(kind), .i_stb(stb),
            .p1_btn_state(sl_p1), .p2_btn_state(sl_p2), .busy(),
            .o_clk(sl_clk), .o_clk2(sl_clk2), .o_lat(sl_lat),
            .i_dat1(d1), .i_dat2(ps2 ? 1'b1 : bk0_in[5])
        );
    end else begin : g_noserlatch
        assign sl_p1 = 16'd0; assign sl_p2 = 16'd0;
        assign sl_clk = 1'b0; assign sl_clk2 = 1'b0; assign sl_lat = 1'b0;
    end endgenerate

    reg [1:0] zap3 = 2'b11, zap4 = 2'b11;       // NES Zapper: D3 (IO6) y D4 (IN4)
    always @(posedge clk) begin zap3 <= {zap3[0], pin31_in}; zap4 <= {zap4[0], bk0_in[7]}; end

    // ------------------------------------------------------------ PC Engine
    wire [3:0] pce_dat = {bk0_in[5], bk0_in[4], pin31_in, bk0_in[7]};
    wire [15:0] pce_p;
    wire        pce_clr, pce_sel;
    generate if (EN_PCE) begin : g_pce
        pcengine_game_controller #(.MASTER_CLK_FREQ(CLK_HZ), .PULSE_CLR_LINE(1'b1)) u_pce (
            .i_clk(clk), .i_rst(restart | ~sel_pce), .game_controller_type(cont_type[3:0]), .i_stb(stb),
            .player_btn_state(pce_p), .busy(), .o_clr(pce_clr), .o_sel(pce_sel), .i_dat(pce_dat)
        );
    end else begin : g_nopce
        assign pce_p = 16'd0; assign pce_clr = 1'b0; assign pce_sel = 1'b0;
    end endgenerate

    wire [15:0] pm1, pm2, pm3, pm4, pm5;
    wire        pm_clr, pm_sel;
    generate if (EN_PCE_MTAP) begin : g_pcem
        pcengine_game_controller_multitap #(.MASTER_CLK_FREQ(CLK_HZ)) u_pcem (
            .i_clk(clk), .i_rst(restart | ~sel_pcem), .game_controller_type(cont_type[3:0]), .i_stb(stb),
            .player1_btn_state(pm1), .player2_btn_state(pm2), .player3_btn_state(pm3),
            .player4_btn_state(pm4), .player5_btn_state(pm5), .busy(),
            .o_clr(pm_clr), .o_sel(pm_sel), .i_dat(pce_dat)
        );
    end else begin : g_nopcem
        assign pm1 = 16'd0; assign pm2 = 16'd0; assign pm3 = 16'd0; assign pm4 = 16'd0; assign pm5 = 16'd0;
        assign pm_clr = 1'b0; assign pm_sel = 1'b0;
    end endgenerate

    // ------------------------------------------------------------ PSX 1-2 jugadores
    wire [15:0] px1, px2;
    wire [31:0] pj1, pj2;
    wire        psx_sck, psx_cmd, psx_att1, psx_att2;
    generate if (EN_PSX) begin : g_psx
        analogizer_psx #(.MASTER_CLK_FREQ(CLK_HZ)) u_psx (
            .i_clk(clk), .i_rst(restart), .i_ena(sel_psx & ~gun_ena), .i_stb(stb), .o_gun_seen(gun_seen),
            .key1(px1), .joy1(pj1), .key2(px2), .joy2(pj2),
            .i_VIB_SW1(2'd0), .i_VIB_DAT1(8'd0), .i_VIB_SW2(2'd0), .i_VIB_DAT2(8'd0),
            .PSX_CLK(psx_sck), .PSX_DAT(bk0_in[7]), .PSX_CMD(psx_cmd),
            .PSX_ATT1(psx_att1), .PSX_ATT2(psx_att2), .PSX_ACK(bk0_in[6]), .DBG_TX()
        );
    end else begin : g_nopsx
        assign px1 = 16'd0; assign px2 = 16'd0; assign pj1 = 32'h80808080; assign pj2 = 32'h80808080;
        assign psx_sck = 1'b1; assign psx_cmd = 1'b1; assign psx_att1 = 1'b1; assign psx_att2 = 1'b1;
        assign gun_seen = 1'b0;
    end endgenerate

    wire gun_sck, gun_cmd, gun_att1, gun_att2;
    generate if (EN_GUNCON && EN_PSX) begin : g_gun
        guncon_sio #(.CLK_HZ(CLK_HZ)) u_gun (
            .clk(clk), .ena(gun_ena & sel_psx), .poll_tgl(gun_poll_tgl),
            .sck(gun_sck), .cmd(gun_cmd), .att1_n(gun_att1), .att2_n(gun_att2),
            .dat(bk0_in[7]), .ack_n(bk0_in[6]),
            .done_tgl(gun_done_tgl), .ok(gun_ok), .id(), .buttons(gun_btn), .x(gun_x), .y(gun_y),
            .upd1(gun_upd1), .upd2(gun_upd2), .ok2(gun_ok2), .buttons2(gun_btn2), .x2(gun_x2), .y2(gun_y2)
        );
    end else begin : g_nogun
        assign gun_sck = 1'b1; assign gun_cmd = 1'b1; assign gun_att1 = 1'b1; assign gun_att2 = 1'b1;
        assign gun_done_tgl = 1'b0; assign gun_ok = 1'b0; assign gun_upd1 = 1'b0; assign gun_upd2 = 1'b0;
        assign gun_ok2 = 1'b0; assign gun_btn = 16'hFFFF; assign gun_x = 16'd0; assign gun_y = 16'd0;
        assign gun_btn2 = 16'hFFFF; assign gun_x2 = 16'd0; assign gun_y2 = 16'd0;
    end endgenerate

    // ------------------------------------------------------------ PSX multitap
    wire [63:0]  mk;
    wire [127:0] mj;
    wire         m_sck, m_cmd, m_att;
    generate if (EN_PSX_MTAP) begin : g_psxm
        snac_psx_multitap #(.CLK_HZ(CLK_HZ)) u_psxm (
            .clk(clk), .ena(sel_psxm), .sck(m_sck), .cmd(m_cmd), .att_n(m_att),
            .dat(bk0_in[7]), .ack_n(bk0_in[6]), .key(mk), .joy(mj), .present()
        );
    end else begin : g_nopsxm
        assign mk = 64'd0; assign mj = {4{32'h80808080}};
        assign m_sck = 1'b1; assign m_cmd = 1'b1; assign m_att = 1'b1;
    end endgenerate

    // ------------------------------------------------------------ SMS
    wire [15:0] sms_key;
    generate if (EN_SMS) begin : g_sms
        wire sms_ena_vo;
        anlg_sync u_se (.clk(clk_vo), .i(sel_sms), .o(sms_ena_vo));
        snac_sms #(.GUARD(8), .SETTLE(8)) u_sms (
            .clk(clk_vo), .ena(sms_ena_vo), .de(dac_de), .bk1_in(bk1_in),
            .pin30_in(pin30_in), .pin31_in(pin31_in), .bk0_in(bk0_in[7:5]),
            .release_bk1(sms_release_bk1), .key(sms_key), .th(sms_th)
        );
    end else begin : g_nosms
        assign sms_release_bk1 = 1'b0; assign sms_key = 16'd0; assign sms_th = 1'b0;
    end endgenerate
    wire [15:0] sms_key_s;
    anlg_sync #(.WIDTH(16)) u_sk (.clk(clk), .i(sms_key), .o(sms_key_s));

    // ------------------------------------------------------------ N64
    wire        n_p30, n_p31, n_bk0;
    wire [7:4]  n_out;
    wire [63:0] nk, nj;
    generate if (EN_N64) begin : g_n64
        analogizer_n64 #(.CLK_HZ(CLK_HZ), .N_PADS(N64_PADS)) u_n64 (
            .i_clk(clk), .i_ena(sel_n64), .i_stick_dirs(1'b0),
            .i_si({bk0_in[7], bk0_in[4], pin31_in, pin30_in}),
            .o_pin30_dir(n_p30), .o_pin31_dir(n_p31), .o_bk0_dir(n_bk0), .o_bk0_out(n_out),
            .o_present(), .o_key(nk), .o_joy(nj)
        );
    end else begin : g_non64
        assign n_p30 = 1'b0; assign n_p31 = 1'b0; assign n_bk0 = 1'b0; assign n_out = 4'h0;
        assign nk = 64'd0; assign nj = {4{16'h8080}};
    end endgenerate

    // ------------------------------------------------------------ PS/2
    generate if (EN_PS2) begin : g_ps2
        wire kbd_new;
        ps2_keyboard #(.clk_freq(CLK_HZ), .debounce_counter_size($clog2(CLK_HZ / 85_000))) u_kbd (
            .clk(clk), .ps2_clk(ps2 ? pin30_in : 1'b1), .ps2_data(bk0_in[7]),
            .ps2_code_new(kbd_new), .ps2_code(kbd_code)
        );
        assign kbd_code_new = kbd_new & ps2 & ~mouse_busy;
        ps2_mouse #(.CLK_HZ(CLK_HZ)) u_mouse (
            .clk(clk), .rst(~ps2), .ps2_clk_i(pin31_in), .ps2_dat_i(bk0_in[5]),
            .ps2_clk_oe(mouse_clk_oe), .ps2_dat_oe(mouse_dat_oe), .tx_busy(mouse_busy),
            .init_done(mouse_ready), .has_wheel(), .mouse_valid(mouse_valid),
            .btn(mouse_btn), .dx(mouse_dx), .dy(mouse_dy), .dz(mouse_dz)
        );
    end else begin : g_nops2
        assign kbd_code_new = 1'b0; assign kbd_code = 8'd0;
        assign mouse_clk_oe = 1'b0; assign mouse_dat_oe = 1'b0; assign mouse_busy = 1'b0;
        assign mouse_ready = 1'b0; assign mouse_valid = 1'b0; assign mouse_btn = 3'd0;
        assign mouse_dx = 9'sd0; assign mouse_dy = 9'sd0; assign mouse_dz = 5'sd0;
    end endgenerate

    // ------------------------------------------------------------ pines
    always @(posedge clk) begin
        // reposo: todo entrada salvo bank1[7:6]
        bk0_dir <= 1'b0; bk0_out <= 4'h0; bk1_out <= 2'b00;
        pin30_dir <= 1'b0; pin30_out <= 1'b0; pin31_dir <= 1'b0; pin31_out <= 1'b0;
        if (conf_b) begin                               // PSX: CLK y CMD salen
            pin30_dir <= 1'b1; pin31_dir <= 1'b1;
            pin30_out <= sel_psxm ? m_sck : (gun_ena ? gun_sck : psx_sck);
            pin31_out <= sel_psxm ? m_cmd : (gun_ena ? gun_cmd : psx_cmd);
            bk1_out   <= sel_psxm ? {1'b1, m_att}
                                  : (gun_ena ? {gun_att2, gun_att1} : {psx_att2, psx_att1});
        end else if (sel_n64) begin                     // Joybus: colector abierto
            bk0_dir <= n_bk0; bk0_out <= n_out; pin30_dir <= n_p30; pin31_dir <= n_p31;
        end else if (sel_sms) begin
            bk1_out <= 2'b11;                           // como en el core SMS
        end else begin
            if (sel_serl) begin
                bk1_out <= {sl_lat, sl_clk};
                if (!ps2) begin pin30_dir <= 1'b1; pin30_out <= sl_clk2; end
            end
            if (sel_pce)  bk1_out <= {pce_sel, pce_clr};
            if (sel_pcem) bk1_out <= {pm_sel, pm_clr};
            if (ps2) begin                              // raton: colector abierto
                bk0_dir <= mouse_dat_oe; pin31_dir <= mouse_clk_oe;
            end
        end
    end

    // ------------------------------------------------------------ jugadores
    function automatic [31:0] n64j(input [15:0] j);
        n64j = {16'h8080, j};
    endfunction
    localparam [31:0] MID = 32'h80808080;
    always @(posedge clk) begin
        p1_key <= 16'd0; p2_key <= 16'd0; p3_key <= 16'd0; p4_key <= 16'd0; p5_key <= 16'd0;
        p1_joy <= MID; p2_joy <= MID; p3_joy <= MID; p4_joy <= MID;
        if (sel_serl) begin
            p1_key <= sl_p1;
            if (cont_type != 5'h0C && cont_type != 5'h0D)
                p2_key <= cont_type == 5'h02 ? {sl_p2[15:8], ~zap4[1], ~zap3[1], sl_p2[5:0]} : sl_p2;
        end
        if (sel_pce) p1_key <= pce_p;
        if (sel_pcem) begin p1_key <= pm1; p2_key <= pm2; p3_key <= pm3; p4_key <= pm4; p5_key <= pm5; end
        if (sel_psx && !gun_ena) begin p1_key <= px1; p2_key <= px2; p1_joy <= pj1; p2_joy <= pj2; end
        if (sel_psxm) begin
            {p4_key, p3_key, p2_key, p1_key} <= mk;
            {p4_joy, p3_joy, p2_joy, p1_joy} <= mj;
        end
        if (sel_sms) p1_key <= sms_key_s;
        if (sel_n64) begin
            {p4_key, p3_key, p2_key, p1_key} <= nk;
            p1_joy <= n64j(nj[15:0]); p2_joy <= n64j(nj[31:16]); p3_joy <= n64j(nj[47:32]); p4_joy <= n64j(nj[63:48]);
        end
    end
endmodule
`default_nettype wire
