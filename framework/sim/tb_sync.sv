// Measures the sync analogizer_timing generates in 480i (serration, half lines,
// frequencies) and in 480p, with the table of example 03.
`timescale 1ns/1ps
module tb;
    localparam real F = 52.263896e6, T = 1e9 / F;
    reg clk = 0;
    always #(T / 2.0) clk = ~clk;

    reg [1:0] mode = 0;
    wire il, vesa, hs_pos, vs_pos, cs, field;
    wire [10:0] ticks, vs_first, vs_n, v_first0, v_first1, v_n, img_y, img_h;
    wire [3:0] div;
    wire [12:0] hs_w, eq_w, broad_w;
    wire [11:0] de_x, de_w, img_x, img_w;
    wire [17:0] step_x, step_y;
    analogizer_modes m (.mode(mode), .rot(1'b1), .il(il), .vesa(vesa), .ticks(ticks), .div(div), .hs_w(hs_w),
        .eq_w(eq_w), .broad_w(broad_w), .vs_first(vs_first), .vs_n(vs_n), .hs_pos(hs_pos), .vs_pos(vs_pos),
        .de_x(de_x), .de_w(de_w), .v_first0(v_first0), .v_first1(v_first1), .v_n(v_n), .img_x(img_x),
        .img_w(img_w), .img_y(img_y), .img_h(img_h), .step_x(step_x), .step_y(step_y));

    // game frame at 59.94 Hz
    integer fc = 0;
    reg frame_start = 0;
    localparam integer FLEN = 871936;
    always @(posedge clk) begin
        frame_start <= fc == 0;
        fc <= fc == FLEN - 1 ? 0 : fc + 1;
    end

    analogizer_timing t (.clk(clk), .frame_start(frame_start), .il(il), .vesa(vesa), .ticks(ticks), .div(div),
        .hs_w(hs_w), .eq_w(eq_w), .broad_w(broad_w), .vs_first(vs_first), .vs_n(vs_n), .hs_pos(hs_pos),
        .vs_pos(vs_pos), .de_x(de_x), .de_w(de_w), .v_first0(v_first0), .v_first1(v_first1), .v_n(v_n),
        .field(field), .line_start(), .al(), .v_active(), .v_pre(), .de(), .px(), .px_end(), .hs(), .vs(), .cs(cs));

    // classifies each low pulse: H (4.7 us), E (equalizing 2.3 us), B (broad)
    integer frames = 0, run_n = 0, errors = 0;
    realtime tf = 0, tr = 0, prev = 0;
    byte kind, last = "?";
    real gap, gmin = 1e9, gmax = 0;
    integer nh = 0, ne = 0, nb = 0;
    string seq = "";
    always @(posedge frame_start) begin
        frames++;
        if (frames > 3 && frames <= 5) begin
            $display("  field: H=%0d equalizing=%0d broad=%0d   line period %.3f..%.3f us", nh, ne, nb, gmin, gmax);
            $display("  sequence: %s", seq);
        end
        nh = 0; ne = 0; nb = 0; gmin = 1e9; gmax = 0; seq = ""; last = "?"; run_n = 0;
    end
    always @(negedge cs) begin
        gap = (prev != 0) ? ($realtime - prev) / 1000.0 : 0;
        prev = $realtime; tf = $realtime;
    end
    always @(posedge cs) begin
        real w;
        w = ($realtime - tf) / 1000.0;
        kind = w < 3.0 ? "E" : (w < 6.0 ? "H" : "B");
        if (kind == "H") nh++; else if (kind == "E") ne++; else nb++;
        if (kind == "H" && last == "H" && gap > 1.0) begin
            if (gap < gmin) gmin = gap;
            if (gap > gmax) gmax = gap;
        end
        if (kind != last) begin
            if (run_n != 0) seq = {seq, $sformatf("%0d%s ", run_n, last)};
            run_n = 1;
        end else run_n++;
        last = kind;
    end

    initial begin
        $display("480i");
        wait (frames == 6);
        mode = 1; frames = 0;
        $display("480p");
        wait (frames == 6);
        $finish;
    end
endmodule
