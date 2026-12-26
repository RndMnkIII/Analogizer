DISCLAIMER: I am not responsible for your use of the adapter and any possible damage that may occur due to misuse or connection of unsupported adapters or controls. The adapter is designed to fit optimally with a standard Pocket configuration without the use of screen protectors or other accessories that could alter the thickness or other dimensions of the console. I am going to offer an alternative version of the adapter with a case adapted to a 0.3mm tempered glass sheet, I cannot be responsible for making more specific adjustments due to the great variety and thicknesses for this type of accessories for the Pocket, it is the responsibility It is up to the user to consider this before purchasing the Analogizer, depending on the design and thickness of the screen protector, it could result in the Adapter not being able to fit optimally or not fitting at all.

<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/WARNING_HQ.png" width="400" />
</p>

### How to connect the Analogizer?
1. Insert the Analogizer as seen in the image, matching the end of the cartridge with the cartridge port of the Analogue Pocket. It should fit completely and without being twisted. The anchors on the front must fit into the top edge of the Pocket:

<p float="left">
<img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/1710557132168.jpg" width="300" />
<img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/INSERT1.jpg" width="300" />
<img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/INSERT2.jpg" width="300" />
</p>

2. Make sure the SNAC device configuration switch is in position A:

<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/ANALOGIZER_SWITCH_AB.jpg" width="400" />
</p>

3. Connect the VGA connector of the VGA to SCART adapter cable (see section What do you need to use it?) to the VGA port of the Analogizer.
4. Connect the SNAC adapter cable chosen for the type of controller we want to use (DB15, NES, SNES, PCENGINE, PCENGINE MULTITAP) to the SNAC port. Previously we will have connected the game controller to the corresponding SNAC adapter:

<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/ANALOGIZER_FRONT_SIDE.jpg" width="400" />
</p>
   
5. Connect the 3.5mm jack connector of the VGA to SCART adapter cable to the headphone port of the Analogue Pocket:

<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/audio_jack.png" width="400" />
</p>
   
6. Connect a 5V USB C power supply to the +5V power port of the Analogizer (you can use any power adapter from a phone with a USB C port or the same adapter from the Analogue Pocket):

<p float="left">
  <img src="https://github.com/RndMnkIII/Analogizer/blob/main/img/ANALOGIZER_USB_C_PWR.jpg" width="400" />
</p>
   
7.  Turn on the Analogue Pocket and load an OpenFPGA core with support for the Analogizer.
8.  Make specific core settings for the Analogizer: choose the type of native controller connected, what type of controller we are going to use for each player (SNAC or Pocket game controllers), sampling rate of the controllers,...