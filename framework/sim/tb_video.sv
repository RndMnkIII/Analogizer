// Checks frame buffer + raster: a synthetic game draws a pattern and every active
// output pixel is compared with the source pixel it should come from.
`timescale 1ns/1ps
module tb;
    parameter integer SRC_W = `SRC_W, SRC_H = `SRC_H, LAT = `LAT;
    parameter integer H_TOTAL = `H_TOTAL, V_TOTAL = `V_TOTAL, PIXDIV = `PIXDIV;
    localparam real T_SYS = `T_SYS;          // ns
    localparam real T_VO = `T_VO;

    reg clk = 0, clk_vo = 0;
    always #(T_SYS / 2.0) clk = ~clk;
`ifdef SAME_CLOCK
    always @* clk_vo = clk;
`else
    always #(T_VO / 2.0) clk_vo = ~clk_vo;
`endif

    // ------------------------------------------------ game
    function automatic [23:0] pattern(input integer x, input integer y);
        reg [15:0] c;
        begin
            c = 16'(x * 67 + y * 1021 + (x >> 3) * (y >> 2));
            pattern = {c[15:11], c[15:13], c[10:5], c[10:9], c[4:0], c[4:2]};
        end
    endfunction
    integer cnt = 0, hc = 0, vc = 0;
    reg ce_pix = 0, hb = 1, vb = 1;
    reg [23:0] rgb = 0;
    always @(posedge clk) begin
        ce_pix <= 0;
        if (cnt == PIXDIV - 1) begin
            cnt <= 0; ce_pix <= 1;
            hb <= hc >= SRC_W; vb <= vc >= SRC_H;
            rgb <= pattern(hc, vc);
            if (hc == H_TOTAL - 1) begin hc <= 0; vc <= vc == V_TOTAL - 1 ? 0 : vc + 1; end
            else hc <= hc + 1;
        end else cnt <= cnt + 1;
    end

    // ------------------------------------------------ DUT
    reg [1:0] mode = 0, rot = 0;
    wire il, vesa, hs_pos, vs_pos;
    wire [10:0] ticks, vs_first, vs_n, v_first0, v_first1, v_n, img_y, img_h;
    wire [3:0] div;
    wire [12:0] hs_w, eq_w, broad_w;
    wire [11:0] de_x, de_w, img_x, img_w;
    wire [17:0] step_x, step_y;
    analogizer_modes m (.mode(mode), .rot(rot != 0), .il(il), .vesa(vesa), .ticks(ticks), .div(div), .hs_w(hs_w),
        .eq_w(eq_w), .broad_w(broad_w), .vs_first(vs_first), .vs_n(vs_n), .hs_pos(hs_pos), .vs_pos(vs_pos),
        .de_x(de_x), .de_w(de_w), .v_first0(v_first0), .v_first1(v_first1), .v_n(v_n), .img_x(img_x),
        .img_w(img_w), .img_y(img_y), .img_h(img_h), .step_x(step_x), .step_y(step_y));

    wire active, o_hs, o_vs, o_cs, o_de;
    wire [23:0] o_rgb;
    wire [21:16] a0, a1;
    wire [15:0] dq0, dq1;
    wire adv0, ce0, oe0, we0, adv1, ce1, oe1, we1;
    analogizer_framebuffer #(.SRC_W(SRC_W), .SRC_H(SRC_H), .PSRAM_LAT(LAT)) dut (
        .clk(clk), .clk_vo(clk_vo), .enable(1'b1), .mode(mode), .rot(rot), .ce_pix(ce_pix), .rgb(rgb),
        .hb(hb), .vb(vb), .il(il), .vesa(vesa), .ticks(ticks), .div(div), .hs_w(hs_w), .eq_w(eq_w),
        .broad_w(broad_w), .vs_first(vs_first), .vs_n(vs_n), .hs_pos(hs_pos), .vs_pos(vs_pos), .de_x(de_x),
        .de_w(de_w), .v_first0(v_first0), .v_first1(v_first1), .v_n(v_n), .img_x(img_x), .img_w(img_w),
        .img_y(img_y), .img_h(img_h), .step_x(step_x), .step_y(step_y),
        .out_active(active), .out_rgb(o_rgb), .out_hs(o_hs), .out_vs(o_vs), .out_cs(o_cs), .out_de(o_de),
        .cram0_a(a0), .cram0_dq(dq0), .cram0_adv_n(adv0), .cram0_ce_n(ce0), .cram0_oe_n(oe0), .cram0_we_n(we0),
        .cram1_a(a1), .cram1_dq(dq1), .cram1_adv_n(adv1), .cram1_ce_n(ce1), .cram1_oe_n(oe1), .cram1_we_n(we1));
    psram_model r0 (.a(a0), .dq(dq0), .adv_n(adv0), .ce_n(ce0), .oe_n(oe0), .we_n(we0));
    psram_model r1 (.a(a1), .dq(dq1), .adv_n(adv1), .ce_n(ce1), .oe_n(oe1), .we_n(we1));

    // ------------------------------------------------ checking
    integer errors = 0, checked = 0, lines = 0, bad_len = 0;
    integer px = 0, phase = 0, line_al = 0, fld = 0, capture = 0, fd = 0;
    reg de_q = 0;
    reg [23:0] img [0:1079][0:1919];

    function automatic [23:0] expect_px(input integer u, input integer line);
        integer lf, col, row, sx, sy;
        longint pos;
        begin
            expect_px = 24'd0;
            lf = il ? line - (img_y >> 1) : line - img_y;
            if (u >= img_x && u < img_x + img_w && lf >= 0 && lf < (il ? (img_h >> 1) : img_h)) begin
                pos = il ? longint'(fld ? step_y : 0) + longint'(lf) * 2 * step_y : longint'(lf) * step_y;
                row = 32'(pos >> 16);
                col = 32'((longint'(u - img_x) * step_x) >> 16);
                sx = rot == 0 ? SRC_W : SRC_H;       // row width
                sy = rot == 0 ? SRC_H : SRC_W;
                if (col > sx - 1) col = sx - 1;
                if (row > sy - 1) row = sy - 1;
                case (rot)
                    2'd1: expect_px = pattern(row, SRC_H - 1 - col);
                    2'd2: expect_px = pattern(SRC_W - 1 - row, col);
                    default: expect_px = pattern(col, row);
                endcase
            end
        end
    endfunction

    // the output is sampled on the falling edge of clk_vo
    always @(negedge clk_vo) begin
        de_q <= o_de;
        if (o_de && !de_q) begin px = 0; phase = 0; line_al = dut.al; fld = dut.field; end
        if (o_de) begin
            if (phase == 0 && active && capture) begin
                reg [23:0] e;
                integer fl;
                e = expect_px(px, line_al);
                fl = il ? line_al * 2 + fld : line_al;
                img[fl][px] = o_rgb;
                checked++;
                if (o_rgb !== e) begin
                    errors++;
                    if (errors <= 5) $display("  ERR field %0d line %0d px %0d: %06h expected %06h", fld, line_al, px, o_rgb, e);
                end
            end
            if (phase == div - 1) begin phase = 0; px++; end else phase++;
        end
        if (!o_de && de_q && capture) begin
            lines++;
            if (px != de_w) bad_len++;
        end
    end

    // ------------------------------------------------ sequence
    integer mm, rr, i, x, y, want_lines, failed = 0;
    string dir, name;
    task frame; @(posedge vb); endtask
    initial begin
        if (!$value$plusargs("dir=%s", dir)) dir = ".";
        for (mm = 0; mm < 3; mm++) begin
            if (`MODES >> mm & 1) for (rr = 0; rr < 3; rr++) begin
                mode = 2'(mm); rot = 2'(rr);
                repeat (4) frame();
                if (!active) begin $display("  the output never becomes active"); failed++; end
                errors = 0; checked = 0; lines = 0; bad_len = 0;
                capture = 1;
                frame(); frame();                        // 2 fields / 2 frames
                capture = 0;
                want_lines = 2 * v_n;
                name = $sformatf("%s/mode%0d_rot%0d.ppm", dir, mm, rr);
                fd = $fopen(name, "wb");
                $fwrite(fd, "P6\n%0d %0d\n255\n", de_w, il ? 2 * v_n : v_n);
                for (y = 0; y < (il ? 2 * v_n : v_n); y++)
                    for (x = 0; x < de_w; x++) $fwrite(fd, "%c%c%c", img[y][x][23:16], img[y][x][15:8], img[y][x][7:0]);
                $fclose(fd);
                $display("  mode %0d rot %0d: %0d pixels, %0d errors, %0d lines (expected %0d), %0d of different width",
                         mm, rr, checked, errors, lines, want_lines, bad_len);
                if (errors != 0 || bad_len != 0 || checked == 0 || lines < want_lines - 2) failed++;
            end
        end
        if (failed) begin $display("FAILED (%0d cases)", failed); $fatal(1); end
        $display("OK");
        $finish;
    end
endmodule
