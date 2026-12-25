// Modelo de PSRAM asincrona (del banco de pruebas de ikari_rotate, @RndMnkIII)
`timescale 1ns/1ps
module psram_model (input [21:16] a, inout [15:0] dq, input adv_n, input ce_n, input oe_n, input we_n);
    reg [15:0] mem [0:(1<<18)-1];
    reg [17:0] addr = 0;
    reg [15:0] q = 0;
    reg drive = 0;
    realtime t_ce = 0, t_we = 0;
    assign dq = drive && !oe_n && !ce_n ? q : 16'hZZZZ;
    always @(negedge ce_n) t_ce = $realtime;
    always @(posedge adv_n) if (!ce_n) addr <= {a[17:16], dq};
    always @(negedge oe_n) if (!ce_n) begin
        drive <= 0;
        #(70.0 - ($realtime - t_ce)) if (!oe_n && !ce_n) begin q <= mem[addr]; drive <= 1; end
    end
    always @(posedge oe_n) drive <= 0;
    always @(negedge we_n) t_we = $realtime;
    always @(posedge we_n) if (!ce_n) begin
        if ($realtime - t_we < 45.0) begin $display("write pulse too short"); $fatal(1); end
        mem[addr] <= dq;
    end
endmodule
