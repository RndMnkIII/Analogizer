**Please read this before**:
[Analogizer - Compatibility Device Table](https://t.co/8UEyy8XCcC)

# SNAC N64:
Supports up 4 N64 native game controllers. Controller Pak, Rumble Pak and Transer Pak under development. The [MIRLO 64](https://github.com/tortugaveloz/MIRLO64) core supports up to 4 N64 controllers natively. Many other cores read N64 controllers as generic SNAC pads for one or two players (see [Supported Cores](https://github.com/RndMnkIII/Analogizer/wiki/Supported-Cores-and-How-to-Configure-Them)).
Needs a [N64 cable harness ](https://analogizer-fpga.com/en/products/n64-snac-cable-harness-for-analogizer)between the N64 SNAC adapter and Analogizer.

<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/n64_controller.jpg"  />
</p>
<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/blue212_N64_SNAC_assembly.png"  />
</p>

![Rumble Pak](https://github.com/RndMnkIII/Analogizer/blob/main/img/rumble_Pak.jpg)
![Transfer Pak](https://github.com/RndMnkIII/Analogizer/blob/main/img/transfer_pak.jpg)
![Controller Pak](https://github.com/RndMnkIII/Analogizer/blob/main/img/controller_pak.jpg)

You also can build your own cable harness following this [guide](https://github.com/RndMnkIII/Analogizer/blob/main/docs/Harness%20infographic%20(EN)%401x.png).

The Gerber files also are [avalaible](https://github.com/RndMnkIII/Analogizer/tree/main/hardware/N64_harness) if you want to if you want to commission the design from a PCB manufacturer


# SNAC PS/2 Keyboard & Mouse:
Custom-designed SNAC adapter for the Analogizer that supports a PS/2 keyboard and mouse while allowing the simultaneous use of an NES/SNES controller or two DB15 NeoGeo controllers. This adapter is intended for use with the Blue212 SNAC voltage level converter (adapter preview):
<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/PS%202%20SNAC%20infographic%20(EN)%401x.png"  />
</p>
<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/Captura de pantalla 2026-08-24 103251.png"  />
</p>
<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/Captura de pantalla 2026-08-24 103532.png"  />
</p>

# PSX DUAL SHOCK (DS)/DS2: 
Native `Playstation Dual Shock/Dual Shock 2` game controllers. Can be used the dual analog sticks, both in analog mode or emulating DPAD.Support for this controller is not available on all cores, it is being introduced little by little. Consult each core's Readme for specific support. You can use any SNAC PSX adapter you already have or this one sold through the Analogizer online store: 
[PSX SNAC + Cable](https://analogizer-fpga.com/products/psx-snac-adapter-usb-3-type-a-male-female-cable)
<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/PSX_SNAC_LIGHT_GRAY_01.webp" width="500" />
</p>
<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/PSX_SNAC_LIGHT_GRAY_02.jpg" width="500" />
</p>
<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/1738831503520.jpg" width="500" />
</p>

# DB15:
Native NeoGeo controllers and arcade controllers with up to 6 action buttons following DB15 connection scheme.

![SNAC DB15 AV](https://github.com/RndMnkIII/Analogizer/blob/main/img/SNAC_DB15_Antonio_Villena.jpg)
![SNAC DB15 UM](https://github.com/RndMnkIII/Analogizer/blob/main/img/SNAC_DB15_Splitter_UltimateMister.png)

# NES:
Native controller for the NES console.

![SNAC NES AV](https://github.com/RndMnkIII/Analogizer/blob/main/img/SNAC_NES_Splitter_Antonio_Villena.jpg)

# SNES:
Native controller of the SNES console.

![SNAC NES AV](https://github.com/RndMnkIII/Analogizer/blob/main/img/ultimate_mister_snes_snac.png)

I have created this document where I will add the devices tested by users and their degree of compatibility:
https://docs.google.com/spreadsheets/d/10iuDrmut3mm6FIIGvGas8eOBX_8D-Txi52ibHLDFC5w/edit?usp=sharing

# PCENGINE 2btn:
Native two-button controller for the TurboGrafx/PCEngine console (requires a specific harness for use with the Analogizer).
# PCENGINE 6btn:
Native six-button controller for the TurboGrafx/PCEngine console (requires a specific harness for use with the Analogizer).
# PCENGINE Multitap:
5-port multitap adapter. Only supports 2-button controls (requires a specific harness for use with the Analogizer).
  
![SNAC PCENGINE AV](https://github.com/RndMnkIII/Analogizer/blob/main/img/SNAC_PCEngine_Antonio_Villena.jpg)

I also recommend this type of SNAC adapter from Ultimate MiSTer which is very compact and allows you to connect two game controllers (except for PCEngine/TurboGrafx16 controllers where only a single controller or the MultiTap adapter can be connected):

<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/SNAC-HDMI-2X-scaled.webp" width="500" />
</p>

https://ultimatemister.com/product/ultimate-snac-mini-hdmi/

# PSX Dual Shock/ Dual Shock 2 Native controllers:
You can use it with this SNAC adapters:

https://analogizer-fpga.com/products/psx-snac-adapter-usb-3-type-a-male-female-cable

https://misterfpga.co.uk/product/mister-snac-playstation-psx-adapter/

https://manuferhi.com/p/mister-snac-playstation-adapter

https://ultimatemister.com/product/ultimate-snac-psx/

https://misteraddons.com/es/products/snax?_pos=3&_sid=319323043&_ss=r

