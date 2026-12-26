The Analogizer support of the JT cores for Pocket differs from the cores adapted by me in that it does not use the Pocket menu system to configure options. It uses a single configuration file 'crtcfg.bin' which is stored in the SD card folder at '/Assets/jtpatreon/common' and is common for all JT cores.

If you don't want to generate the Analogizer JT profile with the supplied tool you can directly download your desired profile from this folder:
https://github.com/RndMnkIII/Analogizer/blob/main/JT_cores_profiles

There is a configuration file for each combination of video output mode and SNAC gamepad. You only need to rename the 'crtcfg.bin_XXX' downloaded file as 'crtcfg.bin' and copy it to the Pocket SD folder '/Assets/jtpatreon/common' overwriting the configuration file for Analogizer if one already existed.

I've created a windows executable from the Python script tool to generate the `crtcfg.bin` file for configurate the @Jotego JT cores for Analogizer that can be executed as standalone command line tool:
https://github.com/RndMnkIII/Analogizer/blob/main/JT_cores_configurator/jt-crtcfg.exe

To use [@jotego](https://x.com/topapate) JT cores with Analogizer support, see instructions here:
https://github.com/jotego/jtbin/wiki/Analogue-Pocket-Cores#using-analogizer-with-jt-cores

See how to use the tool and where is needed to copy the `crtcfg.bin`file:
![How to execute the tool](https://github.com/RndMnkIII/Analogizer/blob/main/JT_cores_configurator/how_to_use1.PNG)
![The generated crtcfg.bin file](https://github.com/RndMnkIII/Analogizer/blob/main/JT_cores_configurator/how_to_use2.PNG)
![Where to copy](https://github.com/RndMnkIII/Analogizer/blob/main/JT_cores_configurator/how_to_use3.PNG)

You also can use the Matt Pannella PUpdate tool to configurate Analogizer for JT cores, check the latest release from his GitHub repository:
https://github.com/mattpannella/pupdate/releases

Another novelty for the JT Cores is the way in which the controls are configured. Up to four game controllers can be used simultaneously. To detect the controllers and in the order in which they are used, the following system is used: the first press of a button on a controller that is detected after starting the core will cause that controller to be assigned to player 1, the press of another button on another controller will assign that controller to player 2, and so on up to a maximum of 4 controllers for 4 players. You can mix SNAC controllers supported by Analogizer using the corresponding SNAC adapter for the type of controller, the controls on the Pocket itself, and the controllers that connect through the Dock.

You can support @Jotego excellent work here:
https://www.patreon.com/jotego