// stubs solo para lint (VHDL)
module ps2_keyboard #(parameter clk_freq=0, parameter debounce_counter_size=8)(
  input wire clk, input wire ps2_clk, input wire ps2_data, output wire ps2_code_new, output wire [7:0] ps2_code);
  assign ps2_code_new = ps2_clk & clk; assign ps2_code = {8{ps2_data}};
endmodule
`ifdef STUB_YC
module yc_out_legacy(input wire clk, input wire [39:0] PHASE_INC, input wire PAL_EN, input wire [26:0] COLORBURST_RANGE,
  input wire [4:0] CHRADD, input wire [4:0] CHRMUL, input wire MULFLAG, input wire hsync, input wire vsync, input wire csync,
  input wire [23:0] din, output wire [23:0] dout, output wire hsync_o, output wire vsync_o, output wire csync_o);
  assign dout=din; assign hsync_o=hsync; assign vsync_o=vsync; assign csync_o=csync;
endmodule
`endif
