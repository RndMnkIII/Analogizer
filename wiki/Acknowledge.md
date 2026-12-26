The Analogizer-FPGA code interface uses the following code in whole or in part from other projects:
* The Y/C NTSC/PAL video output for SVideo and composite video is based on Mike Simone's MiSTerFPGA_YC_Encoder project:
 [https://github.com/MikeS11/MiSTerFPGA_YC_Encode](https://github.com/MikeS11/MiSTerFPGA_YC_Encoder)

* The YPbPr video output is based on the `vga_out.sv` module of the MiSTer FPGA project:
 [Template_MiSTer/sys/vga_out.sv](https://github.com/MiSTer-devel/Template_MiSTer/blob/master/sys/vga_out.sv)

* The scandoubler RGBHV video output is based on the `scandoubler.v` module and the `scanlines.v` module of the MiSTer FPGA project:
 [Template_MiSTer/sys/scandoubler.v](https://github.com/MikeS11/MiSTerFPGA_YC_Encoder)
 [https://github.com/MiSTer-devel/Template_MiSTer/blob/master/sys/scanlines.v](https://github.com/MikeS11/MiSTerFPGA_YC_Encoder)