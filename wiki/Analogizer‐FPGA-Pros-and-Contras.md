If someone tells you something, let them tell you everything:
This is about whether you want to reproduce as closely as possible to how the original hardware was intended. Most home console and arcade systems that are recreated on the Pocket are designed to work with a CRT screen and lower resolution what is commonly called 240p (240 scanlines in progressive mode, not interlaced) than any CRT television with 480i capacity can reproduce.

Basically, these analog video systems have no output latency, the signal they generate is interpreted directly by the TV circuitry without having to perform any processing or conversion from analog to digital and vice versa.

Regarding the controls used for games, in most cases they are simple switches that are activated or deactivated, in others they are potentiometers, and in other cases optical encoders, these input systems are characterized by being able to perform a rapid conversion in question. of microseconds of the input signals to digital values ​​to be processed by the machine in question, they do not use complex protocols nor do they have to process them to extract the information as occurs in current systems with USB controls.

So why should I use Analogizer or in which case would it not be interesting to me?

Well, it depends on whether you care about reproducing the original system with the highest degree of fidelity, without having to force the video signal to fit the specifications of the Pocket's screen and without having to suffer delays in the processing of the controls and in the video output.

## Analogizer Pros:
* You don't need the Dock to connect native controls or get video output, it makes use of the Pocket's cartridge expansion port
* It has a connector for expansion of native SNAC gaming devices, you can use any DB15 Neogeo or Arcade controller, NES, SNES and PCEngine/TurboGrafx16 including the 5-player MultiTap. You can combine any type of controller with any of the cores adapted for Analogizer
*It has a very versatile video DAC connected to a VGA output port. The Analogizer interface is currently very versatile and allows you to connect the video output to:
TV with RGB SCART input, YPbPr or RGsB component video, Svideo and composite video both NTSC and PAL, SVGA for Scandoubler modes that can be connected to an SVGA monitor. You simply need to connect the appropriate cable and/or adapter to the Analogizer output depending on the video output or the device you want to connect it to.
* It does not incur delays as if the Dock or the Pocket itself does, by directly using the video signals that come out of the core before being pre-processed for the Pocket's video output, you avoid having a delay of one frame, which is usually about 15/16 ms. Furthermore, if you connect SNAC controls you will not add any extra delay in processing the input of the controls.
* It is allowed to combine SNAC controls with the built-in controls of the Pocket or the controls connected through the Dock if you have one. You can also have two video outputs, the one offered by Analogizer and the one you have through the Dock, both can work simultaneously, although this can be somewhat annoying, especially because you could see how the Analogizer video signal is displayed one frame earlier than what the Pocket outputs through the Dock via HDMI.
* Currently you have the cores of the main consoles supported: NES, SNES, Neogeo, Genesis, PC Engine, PC Engine CD and a lot of arcade cores, including all JT cores from Jotego, Irem-M92 from Boogerman, Gauntlet and Atari System-I from Obsidian-dot-dev, and others that are in the pipeline.

## Analogizer Contras:
Analogizer makes use only of the hardware exposed by Analogue for the openFPGA framework, but does not make use of any internal firmware capabilities to output the video signal or to obtain the SNAC inputs from the controllers. All input and output is through the cartridge port. This has a number of implications:
* The most obvious is that it requires the cores to be specifically adapted to have Analogizer support. This is more laborious but there is currently a good representation of cores that work with Analogizer and the list continues to grow.
* By not using the Analogue video pipeline, it does not allow the menu to be displayed in the video output, depending on the Pocket screen to be able to view it, as well as the Pocket buttons to be able to operate it. This limitation is imposed by the capabilities you have access to with the openFPGA framework and nothing can be done about it unless Analogue decides to expose that functionality to developers.
* Some combination of a core's native video output with a type of video output could be incompatible, but there are very few exceptions and you will almost always have another alternative that works well.
* The variety of native controls available for SNAC is currently not that wide, but adding more types of controls with support for SNAC are being studied.