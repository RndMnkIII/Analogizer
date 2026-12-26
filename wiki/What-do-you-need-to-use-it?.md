 This table establishes the type of cable and/or adapter necessary depending on the type of video output:
 
 | VIDEO SIGNAL    | CABLE AND/OR ADAPTER               | COMMENTS                                                                                                                                |
 | :-------------: | :--------------------------------: | :-------------------------------------------------------------------------------------------------------------------------------------: |
 | RGBS            | VGA TO SCART                       | There are specific models that also incorporate a jack-type audio connector. See main repository for more information.                  |
 | RGBS            | VGA TO BNC                         | For CRT models with BNC type inputs. These are normally PVM type professional range screens.                                            |
 | RGsB            | VGA TO SCART                       | Similar to YPbPr but uses RGB channels with sync on G channel. Requires Analogizer R2 with SOG switch (ON position)                     |
 | RGsB            | VGA TO component                   | Similar to YPbPr but uses RGB channels with sync on G channel. Requires Analogizer R2 with SOG switch (ON position)                     |
 | YPbPr           | VGA TO component                   | This cable has 3 RCA cables on the other end. Requires the use of Analogizer R2 with SOG switch (ON position)                           |
 | Y/C             | Active Y/C adapter + cable         | SVideo cable with MiniDIN4 connector or composite video cable with RCA connector.                                                       |
 | RGBHV           | VGA                                | VGA cable to connect directly to a monitor of this type.                                                                                |

If your intention is to use the analog video output, you must have a device that can display said video signal such as a CRT TV with SCART input, or convert it to another format using
a converter like OSSC or Retrotink. A VGA to SCART converter cable.
It is recommended to use this cable with the Analogizer because it is verified that it takes the +5V from pin 9 of the VGA connector and passes it to pin 16 of the SCART connector and includes a 470 Ohm resistor in the CSYNC signal (I recomend to read this article before you buy any cable https://www.retrorgb.com/beware-of-mister-scart-cables.html):

<p float="left">
<img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/cable_vga_scart_manuferhi.PNG" width="400" />
</p>

If you want to connect it to an arcade monitor you will need a VGA cable with a double female connector or gender changer and a VGA JAMMA adapter to connect to an Arcade monitor.
The adapter allows you to output a native signal from the RGB sync core, but I can't tell you all the possibilities to connect to all the countless devices that support this type of signal.
To use a native DB15, NES, SNES or PCEngine controller you will need the corresponding SNAC adapter, both a single controller and a split configuration for two controllers. You can do these
You can buy them from various places but they must be ones that use a USB3 connector. You will need a USB3 extension or male-male cable (if you use Antonio Villena's SNAC adapters).
* https://manuferhi.com/p/cable-rgb-scart-for-mister-mist-sidi-and-n-go
* https://ultimatemister.com/product/rgb-scart-cable/
* https://antoniovillena.com/product/splitter-for-official-mister/
* https://manuferhi.com/p/snac-adapter-for-mister
* https://ultimatemister.com/product/snac-db15-neogeo/

In summary you will need:
* A USB C power adapter that supplies +5V power to the Analogizer through the side connector. Any adapter used to charge a modern phone can work or the same adapter that the Pocket includes.
* A video cable. Either a VGA to SCART adapter cable (recommended), or a VGA cable that connects to a JAMMA adapter for use in an arcade cabinet. Includes an audio cable that can be connected to the Pocket's 3.5mm headphone jack to output audio through the TV.
* If you want to use SNAC: one or two DB15, NES, SNES or PCENGINE 2btn, 6btn and/or MultiTap type controllers from PCEngine and its SNAC7 adapter with corresponding USB3 connector. Yes, the Antonio Villena type also has a USB3 type A cable (male-male, crossed type). For the rest of the adapters, a USB3 type A extender cable (female-male, uncrossed) is used. The length of the cables: something between 0.5 and 1.5m.
* To use the PCEngine controls with the Analogizer it is necessary to additionally use a harness that modifies the USB3 wiring and connects between the PCengine SNAC adapter and the Analogizer.

I have left a diagram and a plate design to make the harness or you can buy it in the online store:

<p float="left">
<img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/PCENGINE_CABLE_HARNESS.jpg" width="400" />
<img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/como_conectar_cable_harness.jpg" width="340" />
</p>

[PCB Design](https://oshwlab.com/rndmnkiv/pcengine_cable_harness_snac)