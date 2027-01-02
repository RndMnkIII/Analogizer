// SPDX-License-Identifier: GPL-3.0-or-later
// Modular Analogizer for openFPGA (Analogue Pocket): single layer between the core
// and the cartridge port. Do not instantiate it by hand: tools/analogizer_gen.py generates
// the 'analogizer' module with the parameters and the core_top fragment.
//
// Domains: clk_74a (bridge and Pocket controllers), clk (core/game, PSRAM and
// SNAC), clk_vo (DAC; in the CRT profile it is the same as clk).
//
// Bridge registers (CONFIG_ADDR = F7):
//   +00 analogizer.bin
//   +04 format   (0 = the file's, 1 480i, 2 480p, 3 SVGA/VESA); optional core menu
//   +08 rotation (0 = the file's, 1 90 CW, 2 90 CCW);           optional core menu
//   +0C unused: the controller assignment only comes from analogizer.bin (Toolbox)
//   +10 SNAC type (0 = the file's; any other value overrides it)
//   +1000 analogizer_map.bin, button and stick map common to all cores
//   +2000 core_<name>.bin, profile of this core: the same map, and settings at +2080
//   Each file has 4 KB reserved and only its first 256 bytes are read, so they can grow
`default_nettype none
module analogizer_top #(
    parameter integer CLK_HZ = 50_000_000,
    parameter [7:0] CONFIG_ADDR = 8'hF7,
    parameter HONOR_ENABLE = 1'b0,
    // video
    parameter EN_NATIVE = 1'b1, EN_DOUBLER = 1'b1, EN_YPBPR = 1'b1, EN_YC = 1'b1,
    parameter EN_FB = 1'b1, EN_ROTATE = 1'b1,
    parameter RATE_IN_RANGE = 1'b1,            // the game runs from 57 to below 62 Hz
    parameter [2:0] EN_MODES = 3'b111,
    parameter integer SRC_W = 320, SRC_H = 240, PSRAM_LAT = 4, LINE_LENGTH = 320,
    parameter [39:0] NTSC_PHASE_INC = 40'd0, PAL_PHASE_INC = 40'd0,
    parameter [26:0] COLORBURST_RANGE = 27'd0,
    // SNAC
    parameter EN_DB15 = 1'b0, EN_NES = 1'b0, EN_SNES = 1'b0,
    parameter EN_PCE = 1'b0, EN_PCE_MTAP = 1'b0, EN_SMS = 1'b0,
    parameter EN_PSX = 1'b0, EN_PSX_MTAP = 1'b0, EN_GUNCON = 1'b0,
    parameter EN_N64 = 1'b0, EN_PS2 = 1'b0,
    parameter integer N64_PADS = 4,
    parameter N64_STICK_DPAD = 1'b0,
    parameter [3:0] STICK_DPAD = 4'b0000,      // axes that move the d-pad if the user says nothing: {RY, RX, LY, LX}
    parameter EN_MAP = 1'b1,                   // button and stick map of the SNAC controllers
    parameter EN_PROFILE = 1'b1,               // profile of this core
    parameter [4:0] CODE_SMS = 5'h16, CODE_PSXM = 5'h17, CODE_PSXM_A = 5'h18,
    parameter integer GUN_X_ORG = 82, GUN_Y_ORG = 21
)(
    input  wire        clk_74a,
    input  wire        clk,
    input  wire        clk_vo,
    input  wire        reset_n,               // APF
    input  wire        pll_locked,

    input  wire        bridge_endian_little,
    input  wire [31:0] bridge_addr,
    input  wire        bridge_rd,
    input  wire        bridge_wr,
    input  wire [31:0] bridge_wr_data,
    output wire        bridge_rd_hit,
    output wire [31:0] bridge_rd_data,

    // game video (clk domain). hs/vs of any polarity
    input  wire        ce_pix,
    input  wire [7:0]  r, g, b,
    input  wire        hs, vs, hblank, vblank,
    output wire        pocket_blank_screen,
    output wire [3:0]  video_type,
    output wire        fb_active,
    output wire        refresh_std,            // clk_74a: run the game at 59.94 Hz. Latch it at start-up

    // controllers: Pocket ones in, merged ones out (clk_74a)
    input  wire [31:0] cont1_key, cont2_key, cont3_key, cont4_key,
    input  wire [31:0] cont1_joy, cont2_joy, cont3_joy, cont4_joy,
    input  wire        stick_analog,          // 1: the game is using the sticks as analog axes (quasi-static, any clock)
    output reg  [31:0] p1_key, p2_key, p3_key, p4_key,
    output reg  [31:0] p1_joy, p2_joy, p3_joy, p4_joy,
    output reg  [15:0] p5_key,                // PC Engine multitap

    // keyboard and mouse (clk)
    output wire        kbd_ena,
    output wire        kbd_code_new,
    output wire [7:0]  kbd_code,
    output wire        mouse_valid,
    output wire [2:0]  mouse_btn,
    output wire signed [8:0] mouse_dx, mouse_dy,
    output wire signed [4:0] mouse_dz,
    output wire        sms_th,

    // GunCon (clk)
    input  wire        gun_game,
    input  wire        gun_cal_btn,
    input  wire [4:0]  gun_adj_btn,
    output wire        gun_active, gun_two,
    output wire [7:0]  gun_aim_x, gun_aim_y, gun_aim2_x, gun_aim2_y,
    output wire        gun_fire, gun_bomb, gun_coin, gun_fire2, gun_bomb2,
    output wire        gun_sync_low,

    // PSRAM
    output wire [21:16] cram0_a,
    inout  wire [15:0]  cram0_dq,
    output wire         cram0_adv_n, cram0_ce_n, cram0_oe_n, cram0_we_n,
    output wire [21:16] cram1_a,
    inout  wire [15:0]  cram1_dq,
    output wire         cram1_adv_n, cram1_ce_n, cram1_oe_n, cram1_we_n,

    // cartridge port
    inout  wire [7:0]  cart_tran_bank2,
    output wire        cart_tran_bank2_dir,
    inout  wire [7:0]  cart_tran_bank3,
    output wire        cart_tran_bank3_dir,
    inout  wire [7:0]  cart_tran_bank1,
    output wire        cart_tran_bank1_dir,
    inout  wire [7:4]  cart_tran_bank0,
    output wire        cart_tran_bank0_dir,
    inout  wire        cart_tran_pin30,
    output wire        cart_tran_pin30_dir,
    output wire        cart_pin30_pwroff_reset,
    inout  wire        cart_tran_pin31,
    output wire        cart_tran_pin31_dir
);
    // ================================================================ settings
    wire       cfg_ena;
    wire [4:0] cfg_snac;
    wire [3:0] cfg_assign, cfg_vtype;
    wire       cfg_blank;
    wire [1:0] cfg_lines, cfg_rot;
    wire [31:0] cfg_74a;
    wire       cfg_hit;
    wire [31:0] cfg_q;
    analogizer_config #(.CONFIG_ADDR(CONFIG_ADDR), .HONOR_ENABLE(HONOR_ENABLE), .EN_PROFILE(EN_PROFILE)) u_cfg (
        .clk_74a(clk_74a), .bridge_endian_little(bridge_endian_little), .bridge_addr(bridge_addr),
        .bridge_rd(bridge_rd), .bridge_wr(bridge_wr), .bridge_wr_data(bridge_wr_data),
        .bridge_rd_hit(cfg_hit), .bridge_rd_data(cfg_q),
        .clk(clk), .ena(cfg_ena), .snac_type(cfg_snac), .assignment(cfg_assign),
        .video_type(cfg_vtype), .blank_screen(cfg_blank),
        .lines(cfg_lines), .rotation(cfg_rot), .refresh(), .cfg_74a(cfg_74a)
    );
    assign bridge_rd_hit = cfg_hit;

    // A build that only has VESA (HD profile, or modes = ["vga"]) always outputs
    // VGA, even if analogizer.bin is missing or asks for a 15 kHz output.
    localparam VESA_ONLY = !EN_NATIVE && !EN_DOUBLER && EN_MODES == 3'b100;
    wire [3:0] vtype = VESA_ONLY && (cfg_vtype < 4'd5 || cfg_vtype > 4'd9) ? 4'd5 : cfg_vtype;

    // core menu options
    wire [31:0] menu_d = bridge_endian_little ? {bridge_wr_data[7:0], bridge_wr_data[15:8],
                                                 bridge_wr_data[23:16], bridge_wr_data[31:24]} : bridge_wr_data;
    // files are little endian: on the big-endian bridge their bytes arrive reversed
    wire [31:0] file_word = bridge_endian_little ? bridge_wr_data : {bridge_wr_data[7:0], bridge_wr_data[15:8],
                                                                   bridge_wr_data[23:16], bridge_wr_data[31:24]};
    reg [1:0] m_fmt = 2'd0, m_rot = 2'd0;
    reg [4:0] m_snac = 5'd0;
    always @(posedge clk_74a)
        if (bridge_wr && cfg_hit) case (bridge_addr[23:0])
            24'h04: m_fmt    <= menu_d[1:0];
            24'h08: m_rot    <= menu_d[1:0];
            24'h10: m_snac   <= menu_d[4:0];
            default: ;
        endcase
    reg [31:0] menu_q = 32'd0;
    reg        sel_menu = 1'b0;
    always @(posedge clk_74a) if (bridge_rd && cfg_hit) begin
        sel_menu <= bridge_addr[23:0] != 24'd0;
        case (bridge_addr[23:0])
            24'h04: menu_q <= {30'd0, m_fmt};
            24'h08: menu_q <= {30'd0, m_rot};
            24'h10: menu_q <= {27'd0, m_snac};
            default: menu_q <= 32'd0;
        endcase
    end
    assign bridge_rd_data = sel_menu ? (bridge_endian_little ? {menu_q[7:0], menu_q[15:8], menu_q[23:16], menu_q[31:24]}
                                                             : menu_q) : cfg_q;

    wire [1:0] fmt_s, rot_s;
    wire [4:0] snac_s;
    analogizer_sync #(.WIDTH(9)) u_ms (.clk(clk), .i({m_fmt, m_rot, m_snac}), .o({fmt_s, rot_s, snac_s}));
    wire [4:0] snac_type = snac_s != 5'd0 ? snac_s : cfg_snac;
    wire [3:0] assignment = cfg_assign;

    // ================================================================ reset
    wire rn_s, lk_s;
    analogizer_sync u_rs (.clk(clk), .i(reset_n), .o(rn_s));
    analogizer_sync u_ls (.clk(clk), .i(pll_locked), .o(lk_s));
    reg rst = 1'b1;
    always @(posedge clk) rst <= ~rn_s | ~lk_s;
    wire io_off = rst | ~cfg_ena;             // cartridge port released

    assign video_type = vtype;
    assign pocket_blank_screen = cfg_blank;

    // ================================================================ video
    localparam [1:0] EN_LINES = EN_FB ? EN_MODES[1:0] : 2'b00;
    wire [1:0] file_lines, file_rot;
    analogizer_file_video #(.EN_ROTATE(EN_ROTATE), .EN_LINES(EN_LINES)) u_fv (
        .ena(cfg_ena), .video_type(vtype), .lines_raw(cfg_lines), .rotation_raw(cfg_rot), .refresh_raw(2'd0),
        .lines(file_lines), .rotation(file_rot), .refresh_std()
    );
    // The rate is worked out in clk_74a: the core may have to stop and change clk for it
    wire rate_std;
    analogizer_file_video #(.EN_ROTATE(1'b0), .EN_LINES(EN_LINES)) u_fr (
        .ena(cfg_74a[5]), .video_type(cfg_74a[13:10]), .lines_raw(cfg_74a[21:20]), .rotation_raw(2'd0),
        .refresh_raw(cfg_74a[25:24]), .lines(), .rotation(), .refresh_std(rate_std)
    );
    assign refresh_std = RATE_IN_RANGE && !VESA_ONLY && rate_std;

    wire [1:0] path, mode, rot;
    analogizer_mode_select #(.EN_NATIVE(EN_NATIVE), .EN_DOUBLER(EN_DOUBLER), .EN_FB(EN_FB),
                       .EN_ROTATE(EN_ROTATE), .EN_MODES(EN_MODES)) u_sel (
        .video_type(vtype), .file_lines(file_lines), .file_rot(file_rot), .fmt_menu(fmt_s), .rot_menu(rot_s), .path(path), .mode(mode), .rot(rot)
    );

    wire [23:0] fb_rgb;
    wire        fb_hs, fb_vs, fb_cs, fb_de, fb_on;
    generate if (EN_FB) begin : g_fb
        wire        il, vesa, hs_pos, vs_pos;
        wire [10:0] ticks, vs_first, vs_n, v_first0, v_first1, v_n, img_y, img_h;
        wire [3:0]  div;
        wire [12:0] hs_w, eq_w, broad_w;
        wire [11:0] de_x, de_w, img_x, img_w;
        wire [17:0] step_x, step_y;
        analogizer_modes u_modes (
            .mode(mode), .rot(rot != 2'd0), .il(il), .vesa(vesa), .ticks(ticks), .div(div),
            .hs_w(hs_w), .eq_w(eq_w), .broad_w(broad_w), .vs_first(vs_first), .vs_n(vs_n),
            .hs_pos(hs_pos), .vs_pos(vs_pos), .de_x(de_x), .de_w(de_w),
            .v_first0(v_first0), .v_first1(v_first1), .v_n(v_n),
            .img_x(img_x), .img_w(img_w), .img_y(img_y), .img_h(img_h), .step_x(step_x), .step_y(step_y)
        );
        analogizer_framebuffer #(.SRC_W(SRC_W), .SRC_H(SRC_H), .PSRAM_LAT(PSRAM_LAT)) u_fb (
            .clk(clk), .clk_vo(clk_vo), .enable(path == 2'd2 && !rst), .mode(mode), .rot(rot),
            .ce_pix(ce_pix), .rgb({r, g, b}), .hb(hblank), .vb(vblank),
            .il(il), .vesa(vesa), .ticks(ticks), .div(div), .hs_w(hs_w), .eq_w(eq_w), .broad_w(broad_w),
            .vs_first(vs_first), .vs_n(vs_n), .hs_pos(hs_pos), .vs_pos(vs_pos), .de_x(de_x), .de_w(de_w),
            .v_first0(v_first0), .v_first1(v_first1), .v_n(v_n),
            .img_x(img_x), .img_w(img_w), .img_y(img_y), .img_h(img_h), .step_x(step_x), .step_y(step_y),
            .out_active(fb_on), .out_rgb(fb_rgb), .out_hs(fb_hs), .out_vs(fb_vs), .out_cs(fb_cs), .out_de(fb_de),
            .cram0_a(cram0_a), .cram0_dq(cram0_dq), .cram0_adv_n(cram0_adv_n), .cram0_ce_n(cram0_ce_n),
            .cram0_oe_n(cram0_oe_n), .cram0_we_n(cram0_we_n),
            .cram1_a(cram1_a), .cram1_dq(cram1_dq), .cram1_adv_n(cram1_adv_n), .cram1_ce_n(cram1_ce_n),
            .cram1_oe_n(cram1_oe_n), .cram1_we_n(cram1_we_n)
        );
    end else begin : g_nofb
        assign fb_on = 1'b0; assign fb_rgb = 24'd0; assign fb_hs = 1'b0; assign fb_vs = 1'b0;
        assign fb_cs = 1'b1; assign fb_de = 1'b0;
        assign cram0_a = 6'd0; assign cram0_dq = {16{1'bz}};
        assign {cram0_adv_n, cram0_ce_n, cram0_oe_n, cram0_we_n} = 4'hF;
        assign cram1_a = 6'd0; assign cram1_dq = {16{1'bz}};
        assign {cram1_adv_n, cram1_ce_n, cram1_oe_n, cram1_we_n} = 4'hF;
    end endgenerate
    analogizer_sync u_fbs (.clk(clk), .i(fb_on), .o(fb_active));

    wire [3:0] vtype_vo;
    wire [1:0] path_vo;
    analogizer_sync #(.WIDTH(6)) u_vs (.clk(clk_vo), .i({vtype, path}), .o({vtype_vo, path_vo}));
    // native until the frame buffer holds a complete frame
    wire [1:0] path_eff = (path_vo == 2'd2 && !fb_on) ? (EN_DOUBLER && vtype_vo >= 4'd5 ? 2'd1 : 2'd0) : path_vo;

    wire [5:0] dac_r, dac_g, dac_b;
    wire       dac_hs, dac_vs, dac_blank_n, dac_de;
    analogizer_video_out #(
        .LINE_LENGTH(LINE_LENGTH), .EN_NATIVE(EN_NATIVE), .EN_DOUBLER(EN_DOUBLER),
        .EN_YPBPR(EN_YPBPR), .EN_YC(EN_YC), .NTSC_PHASE_INC(NTSC_PHASE_INC),
        .PAL_PHASE_INC(PAL_PHASE_INC), .COLORBURST_RANGE(COLORBURST_RANGE)
    ) u_out (
        .clk(clk_vo), .video_type(vtype_vo), .path(path_eff),
        .ce_pix(ce_pix), .rgb({r, g, b}), .hs(hs), .vs(vs), .hb(hblank), .vb(vblank),
        .fb_rgb(fb_rgb), .fb_hs(fb_hs), .fb_vs(fb_vs), .fb_cs(fb_cs), .fb_de(fb_de),
        .dac_r(dac_r), .dac_g(dac_g), .dac_b(dac_b), .dac_hs(dac_hs), .dac_vs(dac_vs),
        .dac_blank_n(dac_blank_n), .dac_de(dac_de)
    );

    // ================================================================ SNAC
    wire [15:0] k1, k2, k3, k4, k5;
    wire [31:0] j1, j2, j3, j4;
    wire        has_sticks, is_n64;
    wire        gun_poll_tgl, gun_done_tgl, gun_seen, gun_ok, gun_upd1, gun_upd2, gun_ok2;
    wire [15:0] gun_btn, gun_x, gun_y, gun_btn2, gun_x2, gun_y2;
    wire        sms_release;
    wire        bk0_dir, p30_dir, p30_out, p31_dir, p31_out;
    wire [7:4]  bk0_out;
    wire [7:6]  bk1_out;

    analogizer_snac #(
        .CLK_HZ(CLK_HZ), .EN_DB15(EN_DB15), .EN_NES(EN_NES), .EN_SNES(EN_SNES), .EN_PCE(EN_PCE),
        .EN_PCE_MTAP(EN_PCE_MTAP), .EN_SMS(EN_SMS), .EN_PSX(EN_PSX), .EN_PSX_MTAP(EN_PSX_MTAP),
        .EN_GUNCON(EN_GUNCON), .EN_N64(EN_N64), .EN_PS2(EN_PS2), .N64_PADS(N64_PADS),
        .CODE_SMS(CODE_SMS), .CODE_PSXM(CODE_PSXM), .CODE_PSXM_A(CODE_PSXM_A)
    ) u_snac (
        .clk(clk), .rst(rst), .ena(cfg_ena), .cont_type(snac_type),
        .p1_key(k1), .p2_key(k2), .p3_key(k3), .p4_key(k4), .p5_key(k5),
        .p1_joy(j1), .p2_joy(j2), .p3_joy(j3), .p4_joy(j4),
        .has_sticks(has_sticks), .stick_is_n64(is_n64),
        .kbd_code_new(kbd_code_new), .kbd_code(kbd_code), .mouse_valid(mouse_valid), .mouse_btn(mouse_btn),
        .mouse_dx(mouse_dx), .mouse_dy(mouse_dy), .mouse_dz(mouse_dz), .mouse_ready(),
        .gun_ena(gun_active), .gun_poll_tgl(gun_poll_tgl), .gun_seen(gun_seen), .gun_done_tgl(gun_done_tgl),
        .gun_ok(gun_ok), .gun_upd1(gun_upd1), .gun_upd2(gun_upd2), .gun_ok2(gun_ok2),
        .gun_btn(gun_btn), .gun_x(gun_x), .gun_y(gun_y), .gun_btn2(gun_btn2), .gun_x2(gun_x2), .gun_y2(gun_y2),
        .clk_vo(clk_vo), .dac_de(dac_de), .sms_release_bk1(sms_release), .sms_th(sms_th),
        .bk0_in(cart_tran_bank0), .bk1_in(cart_tran_bank1[7:6]),
        .pin30_in(cart_tran_pin30), .pin31_in(cart_tran_pin31),
        .bk0_dir(bk0_dir), .bk0_out(bk0_out), .bk1_out(bk1_out),
        .pin30_dir(p30_dir), .pin30_out(p30_out), .pin31_dir(p31_dir), .pin31_out(p31_out)
    );
    assign kbd_ena = EN_PS2 && cfg_ena && snac_type >= 5'h0C && snac_type <= 5'h0F;

    generate if (EN_GUNCON && EN_PSX) begin : g_gun
        analogizer_guncon #(.X_ORG(GUN_X_ORG), .Y_ORG(GUN_Y_ORG)) u_guncon (
            .clk(clk), .rst(rst), .allow(gun_game && cfg_ena && snac_type[4:2] == 3'b100), .id_seen(gun_seen),
            .ena(gun_active), .poll_tgl(gun_poll_tgl), .done_tgl(gun_done_tgl), .upd1(gun_upd1), .ok(gun_ok),
            .buttons(gun_btn), .x(gun_x), .y(gun_y), .upd2(gun_upd2), .ok2(gun_ok2), .buttons2(gun_btn2),
            .x2(gun_x2), .y2(gun_y2), .cal_btn(gun_cal_btn), .adj_btn(gun_adj_btn),
            .hs(hs), .vs(vs), .vblank(vblank), .aim_x(gun_aim_x), .aim_y(gun_aim_y),
            .fire(gun_fire), .bomb(gun_bomb), .coin(gun_coin), .two(gun_two), .aim2_x(gun_aim2_x),
            .aim2_y(gun_aim2_y), .fire2(gun_fire2), .bomb2(gun_bomb2), .sync_low(gun_sync_low)
        );
    end else begin : g_nogun
        assign gun_active = 1'b0; assign gun_two = 1'b0; assign gun_poll_tgl = 1'b0;
        assign gun_aim_x = 8'd128; assign gun_aim_y = 8'd128; assign gun_aim2_x = 8'd128; assign gun_aim2_y = 8'd128;
        assign gun_fire = 1'b0; assign gun_bomb = 1'b0; assign gun_coin = 1'b0;
        assign gun_fire2 = 1'b0; assign gun_bomb2 = 1'b0; assign gun_sync_low = 1'b0;
    end endgenerate

    // ================================================================ controllers -> Pocket
    wire [15:0] k1s, k2s, k3s, k4s, k5s;
    wire [31:0] j1s, j2s, j3s, j4s;
    wire [3:0]  as_s;
    wire        en_s, st_s, n64_s;
    analogizer_sync #(.WIDTH(80)) u_k (.clk(clk_74a), .i({k1, k2, k3, k4, k5}), .o({k1s, k2s, k3s, k4s, k5s}));
    analogizer_sync #(.WIDTH(128)) u_j (.clk(clk_74a), .i({j1, j2, j3, j4}), .o({j1s, j2s, j3s, j4s}));
    analogizer_sync #(.WIDTH(7)) u_c (.clk(clk_74a), .i({assignment, cfg_ena && snac_type != 5'd0 && snac_type != 5'h0F,
                                                   has_sticks, is_n64}), .o({as_s, en_s, st_s, n64_s}));

    // the N64 stick only travels about +-80: x1.625 with saturation
    function automatic [7:0] n64_axis(input [7:0] u);
        reg signed [9:0] s, v;
        begin
            s = $signed({2'b00, u}) - 10'sd128;
            v = s + (s >>> 1) + (s >>> 3);
            n64_axis = v > 10'sd127 ? 8'hFF : v < -10'sd128 ? 8'h00 : {~v[7], v[6:0]};
        end
    endfunction
    function automatic [31:0] joy_of(input [31:0] j);
        joy_of = n64_s ? {16'h8080, n64_axis(j[15:8]), n64_axis(j[7:0])} : j;
    endfunction
    // stick -> d-pad, axis by axis. Never while the game uses the axes as such. Otherwise, what the
    // user chose for this controller; if nothing, both axes of the left stick in digital mode and
    // the axes the core chose (STICK_DPAD) in analog mode
    wire an_s;
    analogizer_sync u_an (.clk(clk_74a), .i(stick_analog), .o(an_s));
    function automatic [15:0] pad_of(input [15:0] k, input [31:0] j, input [4:0] a);
        reg [3:0] m;
        begin
            m = (an_s && st_s) ? 4'b0000 : a[4] ? a[3:0] : !st_s ? 4'b0011 : STICK_DPAD | {2'b00, {2{n64_s && N64_STICK_DPAD}}};
            pad_of = k | {12'd0, (m[0] && j[7:0]   > 8'hC0) || (m[2] && j[23:16] > 8'hC0),
                                 (m[0] && j[7:0]   < 8'h40) || (m[2] && j[23:16] < 8'h40),
                                 (m[1] && j[15:8]  > 8'hC0) || (m[3] && j[31:24] > 8'hC0),
                                 (m[1] && j[15:8]  < 8'h40) || (m[3] && j[31:24] < 8'h40)};
        end
    endfunction
    function automatic [31:0] word(input [31:0] base, input [15:0] pad);
        word = {base[31:28] == 4'h0 ? 4'h2 : base[31:28], base[27:16], pad};
    endfunction

    // button map: only A B X Y L1 R1 L2 R2, and only on the SNAC controllers
    wire [15:0] k1m, k2m, k3m, k4m, k5m;
    wire [4:0]  axes;                         // {chosen by the user, RY, RX, LY, LX}
    generate if (EN_MAP) begin : g_map
        wire [4:0]  type_74;
        wire [7:0]  m1, m2, m3, m4, m5;
        analogizer_sync #(.WIDTH(5)) u_mt (.clk(clk_74a), .i(snac_type), .o(type_74));
        analogizer_button_map u_map (
            .clk(clk_74a),
            .wr(bridge_wr && cfg_hit && (bridge_addr[23:8] == 16'h0010 || bridge_addr[23:8] == 16'h0020)),
            .wr_addr({bridge_addr[13], bridge_addr[7:0]}), .wr_data(file_word), .snac_type(type_74),
            .in1(k1s[11:4]), .in2(k2s[11:4]), .in3(k3s[11:4]), .in4(k4s[11:4]), .in5(k5s[11:4]),
            .axes(axes), .out1(m1), .out2(m2), .out3(m3), .out4(m4), .out5(m5)
        );
        assign k1m = {k1s[15:12], m1, k1s[3:0]};
        assign k2m = {k2s[15:12], m2, k2s[3:0]};
        assign k3m = {k3s[15:12], m3, k3s[3:0]};
        assign k4m = {k4s[15:12], m4, k4s[3:0]};
        assign k5m = {k5s[15:12], m5, k5s[3:0]};
    end else begin : g_nomap
        assign {k1m, k2m, k3m, k4m, k5m} = {k1s, k2s, k3s, k4s, k5s};
        assign axes = 5'd0;
    end endgenerate

    wire [15:0] s1 = pad_of(k1m, j1s, axes), s2 = pad_of(k2m, j2s, axes),
                s3 = pad_of(k3m, j3s, axes), s4 = pad_of(k4m, j4s, axes);
    always @(posedge clk_74a) begin
        p1_key <= cont1_key; p2_key <= cont2_key; p3_key <= cont3_key; p4_key <= cont4_key;
        p1_joy <= cont1_joy; p2_joy <= cont2_joy; p3_joy <= cont3_joy; p4_joy <= cont4_joy;
        p5_key <= en_s ? k5m : 16'd0;
        // assignments as Analogizer Toolbox lists them (SNAC port -> Pocket player)
        if (en_s) case (as_s)
            4'd1: begin                                                 // 1 -> P2
                p2_key <= word(cont2_key, s1); if (st_s) p2_joy <= joy_of(j1s);
            end
            4'd2: begin                                                 // 1,2 -> P1,P2
                p1_key <= word(cont1_key, s1); p2_key <= word(cont2_key, s2);
                if (st_s) begin p1_joy <= joy_of(j1s); p2_joy <= joy_of(j2s); end
            end
            4'd3: begin                                                 // 1,2 -> P2,P1
                p1_key <= word(cont1_key, s2); p2_key <= word(cont2_key, s1);
                if (st_s) begin p1_joy <= joy_of(j2s); p2_joy <= joy_of(j1s); end
            end
            4'd4: begin                                                 // 1,2 -> P3,P4
                p3_key <= word(cont3_key, s1); p4_key <= word(cont4_key, s2);
                if (st_s) begin p3_joy <= joy_of(j1s); p4_joy <= joy_of(j2s); end
            end
            4'd5: begin                                                 // 1-4 -> P1-P4
                p1_key <= word(cont1_key, s1); p2_key <= word(cont2_key, s2);
                p3_key <= word(cont3_key, s3); p4_key <= word(cont4_key, s4);
                if (st_s) begin p1_joy <= joy_of(j1s); p2_joy <= joy_of(j2s); p3_joy <= joy_of(j3s); p4_joy <= joy_of(j4s); end
            end
            default: begin                                              // 0: 1 -> P1
                p1_key <= word(cont1_key, s1); if (st_s) p1_joy <= joy_of(j1s);
            end
        endcase
    end

    // ================================================================ cartridge port
    wire bk1_off = io_off | sms_release;
    assign cart_tran_bank0     = io_off ? 4'hF : (bk0_dir ? bk0_out : 4'hZ);
    assign cart_tran_bank0_dir = io_off ? 1'b1 : bk0_dir;
    assign cart_tran_bank3     = io_off ? 8'hZZ : {dac_r, dac_hs, dac_vs};
    assign cart_tran_bank3_dir = ~io_off;
    assign cart_tran_bank2     = io_off ? 8'hZZ : {dac_b[0], dac_blank_n, dac_g};
    assign cart_tran_bank2_dir = ~io_off;
    assign cart_tran_bank1     = bk1_off ? 8'hZZ : {bk1_out, clk_vo, dac_b[5:1]};
    assign cart_tran_bank1_dir = ~bk1_off;
    assign cart_tran_pin30     = (!io_off && p30_dir) ? p30_out : 1'bZ;
    assign cart_tran_pin30_dir = !io_off && p30_dir;
    assign cart_pin30_pwroff_reset = ~io_off;
    assign cart_tran_pin31     = (!io_off && p31_dir) ? p31_out : 1'bZ;
    assign cart_tran_pin31_dir = !io_off && p31_dir;
endmodule
`default_nettype wire
