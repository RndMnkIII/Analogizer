/* ------------------------------------------------------------------
   Analogizer knowledge base — single source of truth for the site.
   Every table on the site AND every answer from the assistant is built
   from this file. To update the site, edit the data here.

   Source: Analogizer wiki + specification (RndMnkIII/Analogizer),
   snapshot of Dec 2026. Text fields are { en, es }.
   ------------------------------------------------------------------ */
window.AZ = (function () {
  'use strict';

  const SNAC_WARN = {
    en: 'Warning: the SNAC port is not a USB 3 port. It only looks like one; electrically it has nothing to do with USB. Never connect USB 3 devices to it: you can damage the Pocket and the device you connect, and that is the user’s responsibility.',
    es: 'Aviso: el puerto SNAC no es un puerto USB 3. Solo se le parece; eléctricamente no tiene nada que ver con USB. No conectes nunca dispositivos USB 3: puedes dañar la Pocket y el propio dispositivo, y es responsabilidad del usuario.'
  };
  const USB3_RULE = {
    en: 'USB 3 cable (between the SNAC adapter and the SNAC port): Antonio Villena adapters use a crossed male–male type-A cable; every other adapter uses a straight (not crossed) female–male type-A extension. Recommended length 0.5–1.5 m.',
    es: 'Cable USB 3 (entre el adaptador SNAC y el puerto SNAC): los adaptadores de Antonio Villena usan un cable tipo A macho–macho cruzado; el resto, un alargador tipo A hembra–macho sin cruzar. Longitud recomendada 0,5–1,5 m.'
  };

  /* ---------- video outputs ---------- */
  const displays = {
    scart: {
      label: { en: 'SCART TV (RGBS)', es: 'TV con SCART (RGBS)' },
      mode: 'RGBS', rank: 1, sog: false, power: true,
      cable: {
        en: 'VGA → SCART cable (recommended). Look for one that takes +5 V from VGA pin 9 to SCART pin 16 and puts a 470 Ω resistor on CSYNC; some add a 3.5 mm audio jack.',
        es: 'Cable VGA → SCART (recomendado). Busca uno que lleve +5 V del pin 9 del VGA al pin 16 del SCART y una resistencia de 470 Ω en CSYNC; algunos añaden un jack de audio de 3,5 mm.'
      },
      setting: { en: 'Analogizer Video Out → RGBS', es: 'Analogizer Video Out → RGBS' },
      best: { en: 'Best quality on a CRT with SCART.', es: 'Mejor calidad en un CRT con SCART.' }
    },
    bnc: {
      label: { en: 'BNC monitor (PVM/BVM, RGBS)', es: 'Monitor BNC (PVM/BVM, RGBS)' },
      mode: 'RGBS', rank: 1, sog: false, power: false,
      cable: { en: 'VGA → BNC cable.', es: 'Cable VGA → BNC.' },
      setting: { en: 'Analogizer Video Out → RGBS', es: 'Analogizer Video Out → RGBS' },
      best: { en: 'Professional CRTs, typically PVM class.', es: 'CRT profesionales, normalmente tipo PVM.' }
    },
    ypbpr: {
      label: { en: 'Component TV (YPbPr)', es: 'TV con componente (YPbPr)' },
      mode: 'YPbPr', rank: 2, sog: true, power: false,
      cable: {
        en: 'VGA → component cable (3 RCA at the TV end).',
        es: 'Cable VGA → componente (3 RCA en el extremo de la TV).'
      },
      setting: { en: 'Analogizer Video Out → YPbPr', es: 'Analogizer Video Out → YPbPr' },
      best: { en: 'Second best on a CRT, after SCART RGB.', es: 'Segunda mejor opción en CRT, tras SCART RGB.' }
    },
    rgsb: {
      label: { en: 'RGsB (sync on green)', es: 'RGsB (sincronismo en verde)' },
      mode: 'RGsB', rank: 2, sog: true, power: false,
      cable: {
        en: 'VGA → SCART or VGA → component, whichever matches your TV’s input.',
        es: 'VGA → SCART o VGA → componente, según la entrada de tu TV.'
      },
      setting: { en: 'Analogizer Video Out → RGsB', es: 'Analogizer Video Out → RGsB' },
      best: { en: 'Like YPbPr, but carried on RGB channels.', es: 'Como YPbPr, pero sobre canales RGB.' }
    },
    svideo: {
      label: { en: 'S-Video (Y/C)', es: 'S-Video (Y/C)' },
      mode: 'Y/C', rank: 3, sog: false, power: true,
      cable: {
        en: 'Active Y/C adapter (powered from VGA pin 9) + S-Video (MiniDIN4) cable. Only Mike Simone’s active Y/C adapter designs are officially supported.',
        es: 'Adaptador Y/C activo (alimentado desde el pin 9 del VGA) + cable S-Video (MiniDIN4). Solo los diseños activos de Mike Simone tienen soporte oficial.'
      },
      setting: { en: 'Analogizer Video Out → Y/C NTSC', es: 'Analogizer Video Out → Y/C NTSC' },
      best: { en: 'Third on the quality ladder.', es: 'Tercera en la escala de calidad.' }
    },
    composite: {
      label: { en: 'Composite (CVBS)', es: 'Compuesto (CVBS)' },
      mode: 'Y/C', rank: 4, sog: false, power: true,
      cable: {
        en: 'Active Y/C adapter + RCA composite cable (same Y/C mode as S-Video).',
        es: 'Adaptador Y/C activo + cable RCA de vídeo compuesto (mismo modo Y/C que S-Video).'
      },
      setting: { en: 'Analogizer Video Out → Y/C NTSC', es: 'Analogizer Video Out → Y/C NTSC' },
      best: { en: 'Lowest quality, widest compatibility.', es: 'La de menor calidad, la más compatible.' }
    },
    vga: {
      label: { en: 'VGA / RGBHV monitor', es: 'Monitor VGA / RGBHV' },
      mode: 'RGBHV', rank: 5, sog: false, power: false,
      cable: { en: 'Straight VGA cable to the monitor.', es: 'Cable VGA directo al monitor.' },
      setting: { en: 'Analogizer Video Out → Scandoubler RGBHV', es: 'Analogizer Video Out → Scandoubler RGBHV' },
      best: { en: 'SVGA scandoubler output.', es: 'Salida SVGA con scandoubler.' }
    },
    jamma: {
      label: { en: 'Arcade monitor (JAMMA)', es: 'Monitor de arcade (JAMMA)' },
      mode: 'RGBS', rank: 1, sog: false, power: false,
      cable: {
        en: 'VGA cable (double female, or a gender changer) + a VGA → JAMMA adapter.',
        es: 'Cable VGA (doble hembra, o un cambiador de género) + adaptador VGA → JAMMA.'
      },
      setting: { en: 'Analogizer Video Out → RGBS', es: 'Analogizer Video Out → RGBS' },
      best: { en: 'The author cannot list every compatible arcade device.', es: 'El autor no puede detallar todos los dispositivos de arcade compatibles.' }
    },
    hdmi: {
      label: { en: 'HDMI-only TV', es: 'TV solo con HDMI' },
      mode: '—', rank: 9, sog: false, power: false,
      cable: {
        en: 'Analogizer is analog only. Use an analog → HDMI converter such as OSSC or RetroTINK (both named in the wiki) and pick the cable that matches the converter’s input.',
        es: 'Analogizer es solo analógico. Usa un conversor analógico → HDMI como OSSC o RetroTINK (ambos citados en la wiki) y elige el cable que corresponda a la entrada del conversor.'
      },
      setting: { en: 'Depends on the converter’s input', es: 'Depende de la entrada del conversor' },
      best: { en: '', es: '' }
    }
  };

  /* ---------- SNAC controllers ---------- */
  const controllers = {
    snes: {
      label: { en: 'SNES pad', es: 'Mando de SNES' }, snacType: 'SNES', players: '1–2',
      adapter: { en: 'SNES SNAC adapter (single, or split for two pads).', es: 'Adaptador SNAC de SNES (individual, o split para dos mandos).' },
      note: { en: 'The SNAC option “A,B<->X,Y” swaps the face buttons.', es: 'La opción SNAC “A,B<->X,Y” intercambia los botones.' }
    },
    nes: {
      label: { en: 'NES pad', es: 'Mando de NES' }, snacType: 'NES', players: '1–2',
      adapter: { en: 'NES SNAC adapter (single, or split for two pads).', es: 'Adaptador SNAC de NES (individual, o split para dos mandos).' },
      note: { en: '', es: '' }
    },
    db15: {
      label: { en: 'DB15 (Neo Geo / arcade stick)', es: 'DB15 (Neo Geo / arcade)' }, snacType: 'DB15 Normal / Fast', players: '1–2',
      adapter: { en: 'DB15 SNAC adapter, up to 6 action buttons.', es: 'Adaptador SNAC DB15, hasta 6 botones de acción.' },
      note: { en: '“Fast” uses faster sampling than “Normal”.', es: '“Fast” muestrea más rápido que “Normal”.' }
    },
    pce: {
      label: { en: 'PC Engine / TurboGrafx-16', es: 'PC Engine / TurboGrafx-16' }, snacType: 'PC Engine 2-btn / 6-btn / Multitap', players: '1 (Multitap: up to 4)',
      adapter: {
        en: 'PC Engine SNAC adapter plus a PC Engine cable harness that changes the wiring between the adapter and the SNAC port. Without the harness, PC Engine pads do not work.',
        es: 'Adaptador SNAC de PC Engine más un arnés PC Engine que modifica el cableado entre el adaptador y el puerto SNAC. Sin el arnés, los mandos PC Engine no funcionan.'
      },
      note: { en: 'Multitap supports 2-button pads only; the interface limits it to 4 players.', es: 'El Multitap solo admite mandos de 2 botones; la interfaz lo limita a 4 jugadores.' }
    },
    psx: {
      label: { en: 'PlayStation (DualShock / DS2)', es: 'PlayStation (DualShock / DS2)' }, snacType: 'PSX', players: '1–2',
      adapter: { en: 'Any PSX SNAC adapter works.', es: 'Sirve cualquier adaptador SNAC de PSX.' },
      note: { en: 'Support depends on the core — check its README.', es: 'El soporte depende del core: consulta su README.' }
    },
    n64: {
      label: { en: 'Nintendo 64 pad', es: 'Mando de Nintendo 64' }, snacType: 'N64 (Joybus)', players: 'up to 4',
      adapter: {
        en: 'N64 SNAC adapter plus an N64 cable harness between the adapter and the Analogizer.',
        es: 'Adaptador SNAC de N64 más un arnés de cable N64 entre el adaptador y el Analogizer.'
      },
      note: { en: 'Controller Pak, Rumble Pak and Transfer Pak are listed as in development.', es: 'Controller Pak, Rumble Pak y Transfer Pak figuran como en desarrollo.' }
    },
    genesis: {
      label: { en: 'Genesis / Mega Drive pad', es: 'Mando de Genesis / Mega Drive' }, snacType: 'SEGA SNAC', players: '1–2',
      adapter: {
        en: 'Supported in the SMS core, configured from its SEGA SNAC menu. The wiki does not name an adapter — check the SMS core README.',
        es: 'Soportado en el core SMS, desde su menú SEGA SNAC. La wiki no nombra un adaptador: consulta el README del core SMS.'
      },
      note: { en: '', es: '' }
    },
    ps2kb: {
      label: { en: 'PS/2 keyboard & mouse', es: 'Teclado y ratón PS/2' }, snacType: 'PS/2', players: '—',
      adapter: {
        en: 'Custom PS/2 SNAC adapter, meant to be used with the Blue212 voltage-level converter. Can run alongside a NES/SNES pad or two NeoGeo DB15 pads.',
        es: 'Adaptador SNAC PS/2 personalizado, pensado para usarse con el conversor de nivel Blue212. Puede convivir con un mando NES/SNES o dos DB15 de NeoGeo.'
      },
      note: { en: '', es: '' }
    },
    /* light guns — shown in their own section on snac.html (gun: true) */
    guncon: {
      gun: true, label: { en: 'GunCon / G-Con45 (Namco)', es: 'GunCon / G-Con45 (Namco)' }, snacType: 'PSX', players: '1',
      adapter: {
        en: 'PSX SNAC adapter, plus a sync cable from the Pocket’s link port (RCA) so the core can give the gun the sync signal it needs.',
        es: 'Adaptador SNAC de PSX, más un cable de sincronismo desde el puerto link de la Pocket (RCA) para que el core pueda darle a la pistola la señal de sincronismo que necesita.'
      },
      note: { en: 'PlayStation core.', es: 'Core PlayStation.' }
    },
    zapper: {
      gun: true, label: { en: 'NES Zapper', es: 'Zapper de NES' }, snacType: 'NES', players: '1',
      adapter: {
        en: 'NES SNAC adapter with the Zapper in its NES port; the wiki lists it as “NES/Zapper” in the NES core.',
        es: 'Adaptador SNAC de NES con el Zapper en su puerto NES; la wiki lo lista como “NES/Zapper” en el core NES.'
      },
      note: { en: 'NES core.', es: 'Core NES.' }
    },
    phaser: {
      gun: true, label: { en: 'Sega Light Phaser (Master System)', es: 'Sega Light Phaser (Master System)' }, snacType: 'SEGA SNAC', players: '1',
      adapter: {
        en: 'Set up from the SMS core’s SEGA SNAC menu. The wiki does not name an adapter — check the SMS core README.',
        es: 'Se configura desde el menú SEGA SNAC del core SMS. La wiki no nombra un adaptador: consulta el README del core SMS.'
      },
      note: { en: 'SMS core.', es: 'Core SMS.' }
    },
    justifier: {
      gun: true, label: { en: 'Konami Justifier (Mega Drive)', es: 'Konami Justifier (Mega Drive)' }, snacType: 'SEGA SNAC', players: '1',
      adapter: {
        en: 'Mega Drive / Genesis light-gun support sits next to the Genesis pads in the SMS core (SEGA SNAC menu). Not yet listed in the wiki; check the SMS core README.',
        es: 'El soporte de pistola para Mega Drive / Genesis va junto a los mandos Genesis en el core SMS (menú SEGA SNAC). Aún no figura en la wiki; consulta el README del core SMS.'
      },
      note: { en: 'Per the author. Menacer is not documented.', es: 'Según el autor. El Menacer no está documentado.' }
    }
  };

  /* ---------- light guns ---------- */
  const guns = [
    { id: 'guncon', label: { en: 'GunCon / G-Con45', es: 'GunCon / G-Con45' }, system: 'PlayStation', core: 'PlayStation', url: 'https://github.com/GuardianSoul/openfpga-PlayStation/releases/tag/v0.6.5',
      how: {
        en: 'Native PSX gun through a PSX SNAC adapter. Needs a sync cable from the Pocket’s link port (RCA): a light gun needs the sync signal to work out where it points, and the core puts it on that port.',
        es: 'Pistola PSX nativa con un adaptador SNAC de PSX. Necesita un cable de sincronismo desde el puerto link de la Pocket (RCA): una pistola de luz necesita la señal de sincronismo para saber dónde apunta, y el core la saca por ese puerto.'
      } },
    { id: 'zapper', label: { en: 'NES Zapper', es: 'Zapper de NES' }, system: 'NES', core: 'NES', url: 'https://github.com/RndMnkIII/openfpga-NES-Analogizer',
      how: { en: 'Listed as “NES/Zapper” in the NES core (1.1.0).', es: 'Figura como “NES/Zapper” en el core NES (1.1.0).' } },
    { id: 'phaser', label: { en: 'Sega Light Phaser', es: 'Sega Light Phaser' }, system: 'Master System', core: 'SMS', url: 'https://github.com/RndMnkIII/openfpga-SMS/releases/tag/1.5.0',
      how: { en: 'Part of the SMS core (1.5.0), set up in its SEGA SNAC menu.', es: 'Incluida en el core SMS (1.5.0), se ajusta en su menú SEGA SNAC.' } },
    { id: 'justifier', label: { en: 'Konami Justifier', es: 'Konami Justifier' }, system: 'Mega Drive / Genesis', core: 'SMS (SEGA SNAC)', url: 'https://github.com/RndMnkIII/openfpga-SMS/releases/tag/1.5.0',
      how: { en: 'Mega Drive light-gun support, next to the Genesis pads in the SMS core. Reported by the author; the wiki does not list it yet. Sega Menacer and Super Scope are not documented.', es: 'Soporte de pistola de Mega Drive, junto a los mandos Genesis en el core SMS. Indicado por el autor; la wiki aún no lo lista. El Sega Menacer y la Super Scope no están documentados.' } }
  ];

  /* ---------- news & press ----------
     date: YYYY-MM-DD, YYYY-MM or '' (unknown). kind: press | core | tool */
  const news = [
    { date: '2026-12-25', kind: 'core', src: 'GuardianSoul', title: 'PlayStation core 0.6.5 — set up with Analogizer Toolbox, real memory cards', url: 'https://github.com/GuardianSoul/openfpga-PlayStation/releases/tag/v0.6.5',
      sum: {
        en: 'The Analogizer video and SNAC controllers are now set up with Analogizer Toolbox, shared with the other cores. New Analogizer Options in the core menu: the real memory card or PocketStation in the adapter’s card slot (also without SNAC pads), and YPbPr 480p for 31 kHz displays. SNAC: digital pads, DualShock with rumble, NeGcon, mouse and the Multitap (four pads and card slots per port, up to eight players), plus the GunCon with the sync cable.',
        es: 'El vídeo Analogizer y los mandos SNAC se configuran ahora con Analogizer Toolbox, compartido con los demás cores. Nuevas Analogizer Options en el menú del core: la memory card real o PocketStation en la ranura del adaptador (también sin mandos SNAC), e YPbPr 480p para pantallas de 31 kHz. SNAC: mandos digitales, DualShock con vibración, NeGcon, ratón y Multitap (cuatro mandos y ranuras por puerto, hasta ocho jugadores), además de la GunCon con el cable de sincronismo.'
      } },
    { date: '2026-12-26', kind: 'core', src: 'RndMnkIII', title: 'Toaplan 68k Multicore 1.0.0 (Analogizer build)', url: 'https://github.com/RndMnkIII/Analogizer_BAZSET_Toaplan68K/releases/tag/1.0.0',
      sum: {
        en: 'Analogizer support for BAZSET’s Toaplan 68000 multicore (arcade core by RodimusFVC), as a separate core (Toaplan68K_Analogizer) that installs next to the original and reads the same ROMs. RGBS, RGsB, YPbPr, Y/C and SVGA scandoubler at the native refresh, 90° rotation in 480i, 480p and SVGA, and DB15, NES, SNES, PSX and N64 pads for two players; the N64 stick and the PSX left stick also work as the d-pad. First core built with the new modular Analogizer framework.',
        es: 'Soporte Analogizer para el multicore Toaplan 68000 de BAZSET (core arcade de RodimusFVC), como core independiente (Toaplan68K_Analogizer) que se instala junto al original y lee las mismas ROMs. RGBS, RGsB, YPbPr, Y/C y scandoubler SVGA a la frecuencia nativa, giro de 90° en 480i, 480p y SVGA, y mandos DB15, NES, SNES, PSX y N64 para dos jugadores; el stick de N64 y el izquierdo de PSX también funcionan como cruceta. Primer core hecho con el nuevo framework modular de Analogizer.'
      } },
    { date: '2026-12-26', kind: 'core', src: 'RndMnkIII', title: 'Game Boy / Game Boy Color 1.4.2 (Analogizer builds)', url: 'https://github.com/RndMnkIII/Analogizer_openfpga-GBC/releases/tag/1.4.2',
      sum: {
        en: 'budude2’s GB and GBC cores 1.4.0 with Analogizer support, as new cores (GB_Analogizer and GBC_Analogizer) that share the BIOS and ROM folders with the originals. The picture is sized for the CRT: 240p 1x, 1.5x and 5:3, 480i 3x and 480p / VGA 3x, with the palettes of the Pocket screen. DB15, NES, SNES, PSX and N64 pads, and the link port works between two Pockets. 1.4.2 stops the picture shaking after a scene or size change (tested in simulation only). No cartridge support in these builds.',
        es: 'Los cores GB y GBC 1.4.0 de budude2 con soporte Analogizer, como cores nuevos (GB_Analogizer y GBC_Analogizer) que comparten las carpetas de BIOS y ROMs con los originales. La imagen se ajusta al CRT: 240p 1x, 1,5x y 5:3, 480i 3x y 480p / VGA 3x, con las paletas de la pantalla de la Pocket. Mandos DB15, NES, SNES, PSX y N64, y el puerto link funciona entre dos Pockets. La 1.4.2 evita que la imagen tiemble tras un cambio de escena o de tamaño (probado solo en simulación). Sin soporte de cartuchos en estas versiones.'
      } },
    { date: '2026-12-26', kind: 'core', src: 'RndMnkIII', title: 'Ikari Warriors / Victory Road 1.2.1 for Analogue Pocket', url: 'https://github.com/RndMnkIII/IkariWarriors_Pocket/releases/tag/1.2.1',
      sum: {
        en: 'New core, a port of RndMnkIII’s own MiSTer core. Native Analogizer support configured with Analogizer Toolbox; the vertical game can be rotated 90° for a horizontal screen (RGBS, RGsB and Y/C 480i, YPbPr 480i or 480p, SVGA 640x480) with a Sharp or Smooth filter; ADPCM voices and effects (Y8950) in Victory Road and Dogou Souken; DB15, NES, SNES, PSX, N64 and PS/2 keyboard. 1.0 was tested on hardware; 1.2.0 adds rotation in Y/C and RGsB, and 1.2.1 fixes the two-player buttons and takes the player assignment from analogizer.bin only (not tested on hardware yet).',
        es: 'Core nuevo, port del core MiSTer del propio RndMnkIII. Soporte Analogizer nativo configurado con Analogizer Toolbox; el juego vertical se puede girar 90° para una pantalla horizontal (RGBS, RGsB e Y/C 480i, YPbPr 480i o 480p, SVGA 640x480) con filtro Sharp o Smooth; voces y efectos ADPCM (Y8950) en Victory Road y Dogou Souken; DB15, NES, SNES, PSX, N64 y teclado PS/2. La 1.0 se probó en hardware; la 1.2.0 añade el giro en Y/C y RGsB, y la 1.2.1 arregla los botones con dos jugadores y toma la asignación de jugadores solo de analogizer.bin (aún sin probar en hardware).'
      } },
    { date: '2026-12-26', kind: 'core', src: 'RndMnkIII', title: 'Alpha Mission / ASO 1.4', url: 'https://github.com/RndMnkIII/Analogizer-Pocket-Alpha-Mission/releases/tag/1.4',
      sum: {
        en: 'Two players: the second pad now plays the turn of player 2 (the board takes turns with one set of controls, so both pads work on both turns). The SNAC pads menu option is gone: players are assigned only in analogizer.bin, with Analogizer Toolbox. Not tested on hardware yet.',
        es: 'Dos jugadores: el segundo mando juega ahora el turno del jugador 2 (la placa alterna los turnos con un solo juego de controles, así que los dos mandos funcionan en ambos turnos). Desaparece la opción SNAC pads del menú: los jugadores se asignan solo en analogizer.bin, con Analogizer Toolbox. Aún sin probar en hardware.'
      } },
    { date: '2026-12-25', kind: 'core', src: 'RndMnkIII', title: 'Alpha Mission / ASO 1.3', url: 'https://github.com/RndMnkIII/Analogizer-Pocket-Alpha-Mission/releases/tag/1.3',
      sum: {
        en: '1.2 moves the core to analogizer.bin with more SNAC controllers (PSX, N64 and PS/2 keyboard, besides DB15, NES, SNES and PC Engine), 90° rotation of the analog output (RGBS 480i, YPbPr 480i or 480p, VGA 640x480) and a Game speed option (NTSC 59.94 Hz by default). 1.3 adds rotation in Y/C, a Sharp/Smooth filter for the rotated picture and standard Y/C colour burst.',
        es: 'La 1.2 pasa el core a analogizer.bin con más mandos SNAC (PSX, N64 y teclado PS/2, además de DB15, NES, SNES y PC Engine), giro de 90° de la salida analógica (RGBS 480i, YPbPr 480i o 480p, VGA 640x480) y opción de velocidad de juego (NTSC 59,94 Hz por defecto). La 1.3 añade el giro en Y/C, un filtro Sharp/Smooth para la imagen girada y burst de color Y/C estándar.'
      } },
    { date: '2026-12-25', kind: 'tool', src: 'RndMnkIII', title: 'Modular Analogizer framework for core developers', url: 'https://github.com/RndMnkIII/Analogizer/tree/main/framework',
      sum: {
        en: 'The code part of the Analogizer repository is replaced by a modular framework: SNAC controllers and video outputs (with rotation) are chosen in a TOML file, and a script generates the hooks and SystemVerilog for the core. Documented with examples, in English and Spanish. The player assignment comes from analogizer.bin, as Analogizer Toolbox writes it.',
        es: 'La parte de código del repositorio de Analogizer se sustituye por un framework modular: los mandos SNAC y las salidas de vídeo (con giro) se eligen en un archivo TOML, y un script genera los hooks y el SystemVerilog del core. Documentado con ejemplos, en inglés y en español. La asignación de jugadores viene de analogizer.bin, tal como la escribe Analogizer Toolbox.'
      } },
    { date: '2026-12-22', kind: 'core', src: 'RndMnkIII', title: 'Amiga 0.4.0 pre-releases — PS/2 keyboard and mouse, OSD on the CRT', url: 'https://github.com/RndMnkIII/Analogizer-Amiga/releases',
      sum: {
        en: 'A new Analogizer port of the latest upstream Amiga core (0.2.4). PS/2 keyboard and mouse on the SNAC port, with a NES, SNES or DB15 pad on the pass-through; Caps Lock and keyboard LEDs; the OSD (menu and virtual keyboard) also on the CRT; RGBS, RGsB, YPbPr and an SVGA output that passes native 31 kHz Amiga modes through. Pre-releases 0.4.0-pre1 to pre6, not tested on hardware yet except the mouse and pad.',
        es: 'Nuevo port Analogizer del core Amiga más reciente (0.2.4). Teclado y ratón PS/2 por el puerto SNAC, con un mando NES, SNES o DB15 en el pass-through; Bloq Mayús y LEDs del teclado; el OSD (menú y teclado virtual) también en el CRT; RGBS, RGsB, YPbPr y una salida SVGA que deja pasar tal cual los modos Amiga de 31 kHz. Pre-releases 0.4.0-pre1 a pre6, aún sin probar en hardware salvo el ratón y el mando.'
      } },
    { date: '2026-12-21', kind: 'core', src: 'RndMnkIII', title: 'Mortal Kombat II (Analogizer build) — pre-release', url: 'https://github.com/RndMnkIII/openfpga-mortalkombat2/releases/tag/v0.1.0-analogizer.3',
      sum: {
        en: 'Unofficial Analogizer build of EmDav’s Mortal Kombat II core, as a separate core (MK2_Analogizer). RGBS, RGsB, YPbPr, Y/C and SVGA scandoubler at the native 15.8 kHz, a Video Timing option (native 54.7 Hz or CRT 57.1 Hz), and NES, SNES, DB15, PC Engine, PlayStation and N64 pads for two players. Pre-release, not tested on hardware.',
        es: 'Versión Analogizer no oficial del core Mortal Kombat II de EmDav, como core independiente (MK2_Analogizer). RGBS, RGsB, YPbPr, Y/C y scandoubler SVGA a los 15,8 kHz nativos, opción Video Timing (nativo 54,7 Hz o CRT 57,1 Hz) y mandos NES, SNES, DB15, PC Engine, PlayStation y N64 para dos jugadores. Pre-release, sin probar en hardware.'
      } },
    { date: '2026-12-20', kind: 'core', src: 'RndMnkIII', title: 'Xain’d Sleena 0.2.1 — 480i/480p for YPbPr TVs', url: 'https://github.com/RndMnkIII/Analogizer_openFPGA-XaindSleena/releases/latest',
      sum: {
        en: 'New option that outputs standard NTSC 480i or 480p (59.94 Hz) over RGBS, RGsB or YPbPr, so component TVs and HDTVs lock to the picture much more often. Not tested on real hardware yet.',
        es: 'Nueva opción que saca 480i o 480p NTSC estándar (59,94 Hz) por RGBS, RGsB o YPbPr, para que los televisores de componentes y las HDTV enganchen la imagen con mucha más frecuencia. Aún sin probar en hardware real.'
      } },
    { date: '2026-12-20', kind: 'core', src: 'RndMnkIII', title: 'World Rally 2 1.0.0 (Analogizer build)', url: 'https://github.com/RndMnkIII/World-Rally-2-Pocket/releases/tag/v1.0.0-analogizer.1',
      sum: {
        en: 'Analogizer support for World Rally 2, as a separate core that installs next to the original. Every video output, and DB15, NES, SNES, PC Engine, PlayStation and N64 pads for one or two players. Tested on hardware by the author.',
        es: 'Soporte Analogizer para World Rally 2, como core independiente que se instala junto al original. Todas las salidas de vídeo y mandos DB15, NES, SNES, PC Engine, PlayStation y N64 para uno o dos jugadores. Probado en hardware por el autor.'
      } },
    { date: '2026-12-20', kind: 'core', src: 'RndMnkIII', title: 'World Rally 1.0.1 (Analogizer build)', url: 'https://github.com/RndMnkIII/World-Rally-Pocket/releases/tag/v1.0.1-analogizer.1',
      sum: {
        en: 'Analogizer support for World Rally, with the same video outputs and SNAC pads as World Rally 2; the gear button works with a SNAC pad. Separate core, installs next to the original. Tested on hardware by the author.',
        es: 'Soporte Analogizer para World Rally, con las mismas salidas de vídeo y mandos SNAC que World Rally 2; el botón de marcha funciona con un mando SNAC. Core independiente, se instala junto al original. Probado en hardware por el autor.'
      } },
    { date: '2026-12-19', kind: 'core', src: 'RndMnkIII', title: 'SpaceFish (Taito F3) 1.2.1 — Analogizer build', url: 'https://github.com/RndMnkIII/SpaceFish/releases/tag/v1.2.1-analogizer.3',
      sum: {
        en: 'Analogizer support for the Taito F3 core: RGBS and RGsB video, and DB15, NES, SNES and PlayStation pads for one or two players. Separate core (SpaceFish_Analogizer). The core’s debug overlay was removed to make it fit. Tested on hardware by the author.',
        es: 'Soporte Analogizer para el core Taito F3: vídeo RGBS y RGsB, y mandos DB15, NES, SNES y PlayStation para uno o dos jugadores. Core independiente (SpaceFish_Analogizer). Se quitó el overlay de depuración del core para que cupiera. Probado en hardware por el autor.'
      } },
    { date: '2026-12-19', kind: 'tool', src: 'RndMnkIII', title: 'Analogizer Toolbox 1.0.6', url: 'https://github.com/RndMnkIII/AnalogizerToolbox/releases/tag/v1.0.6',
      sum: {
        en: 'Since 1.0.0: Analogizer Jr., the help assistant (hold SELECT on any option), a sprite test for the CRT that works in RGBS, RGsB, YPbPr, Y/C and scandoubler, and a warning window when a video mode moves the SOG switch.',
        es: 'Desde la 1.0.0: Analogizer Jr., el asistente de ayuda (mantén SELECT sobre cualquier opción), una prueba de sprites para el CRT que funciona en RGBS, RGsB, YPbPr, Y/C y scandoubler, y una ventana de aviso cuando un modo de vídeo cambia el interruptor SOG.'
      } },
    { date: '2026-12-16', kind: 'core', src: 'RndMnkIII', title: 'Sega X Board 0.1.2 (Analogizer build)', url: 'https://github.com/RndMnkIII/openFPGA-SegaXBoard/releases/tag/v0.1.2-analogizer.1',
      sum: {
        en: 'Analogizer support for the EmDav Sega X Board collection (After Burner, Line of Fire, Thunder Blade and more): every video output, DB15, NES, SNES, PC Engine, PlayStation and N64 pads with analog sticks, and one or two GunCon guns in Line of Fire.',
        es: 'Soporte Analogizer para la colección Sega X Board de EmDav (After Burner, Line of Fire, Thunder Blade y más): todas las salidas de vídeo, mandos DB15, NES, SNES, PC Engine, PlayStation y N64 con sticks analógicos, y una o dos pistolas GunCon en Line of Fire.'
      } },
    { date: '2026-12-14', kind: 'press', src: 'RetroRGB · Bob', title: 'Analogue Dock + DAC Lag Analysis', url: 'https://retrorgb.com/analogue-dock-dac-lag-analysis.html',
      sum: {
        en: 'Bob goes through latency tests of the Pocket’s video outputs and points to Analogizer as the zero-lag analog option. He also stresses that it works with light guns and mentions the new Toolbox.',
        es: 'Bob repasa unas pruebas de latencia de las salidas de vídeo de la Pocket y señala al Analogizer como la opción analógica sin retraso. Destaca también que funciona con pistolas de luz y menciona el nuevo Toolbox.'
      } },
    { date: '2026-12-13', kind: 'core', src: 'RndMnkIII', title: 'Analogizer Toolbox 1.0.0', url: 'https://github.com/RndMnkIII/AnalogizerToolbox',
      sum: {
        en: 'Configure Analogizer from the Pocket itself — no computer — and test controllers, video output and the G-Con45 light gun. Listed in the openFPGA Library as 1.0.0, 13 Dec 2026.',
        es: 'Configura el Analogizer desde la propia Pocket, sin ordenador, y prueba mandos, salida de vídeo y la pistola G-Con45. Figura en la openFPGA Library como 1.0.0, 13 dic 2026.'
      } },
    { date: '2026-12-05', kind: 'core', src: 'GuardianSoul', title: 'PlayStation core 0.6.2 — Analogizer output, real pads, GunCon', url: 'https://github.com/GuardianSoul/openfpga-PlayStation/releases/tag/v0.6.2',
      sum: {
        en: 'First PlayStation release with Analogizer support: CRT video out and native PSX controllers over SNAC, with the G-Con45 on a sync cable.',
        es: 'Primera versión del core PlayStation con soporte Analogizer: salida de vídeo para CRT y mandos PSX nativos por SNAC, con la G-Con45 mediante cable de sincronismo.'
      } },
    { date: '2026-12', kind: 'press', src: 'Cart & Pixel', title: 'Analogue Pocket PlayStation Core 0.6.2 Adds Analogizer CRT Output and Real Controllers', url: 'https://cartandpixel.com/news/analogue-pocket-playstation-core-0-6-2-analogizer/',
      sum: {
        en: 'News write-up of the 0.6.2 release: DualShocks with rumble, memory cards, NeGcon, GunCon and Multitap on real hardware, and why the GunCon needs the sync signal on the link port.',
        es: 'Crónica de la versión 0.6.2: DualShock con vibración, memory cards, NeGcon, GunCon y Multitap reales, y por qué la GunCon necesita la señal de sincronismo en el puerto link.'
      } },
    { date: '2026-12-04', kind: 'tool', src: 'RndMnkIII', title: 'GCON45 TEST 1.2', url: 'https://github.com/RndMnkIII/Gcon45test',
      sum: {
        en: 'A PlayStation disc that diagnoses the Namco G-Con45 on a real console, an FPGA core or an emulator. Version 1.0 was tried on the PlayStation core with Analogizer, on a CRT.',
        es: 'Un disco de PlayStation que diagnostica la G-Con45 de Namco en consola real, core FPGA o emulador. La versión 1.0 se probó con el core PlayStation y Analogizer, en un CRT.'
      } },
    { date: '2024-06-09', kind: 'press', src: 'RetroRGB · Lu', title: 'Analogue Pocket on a CRT', url: 'https://retrorgb.com/analogue-pocket-on-a-crt.html',
      sum: { en: 'A walkthrough of playing the Pocket on CRT TVs with Analogizer as the centrepiece.', es: 'Guía para jugar con la Pocket en televisores CRT con el Analogizer como protagonista.' } },
    { date: '', kind: 'press', src: 'RetroRGB · Marco', title: 'The Analogizer-FPGA DAC for the Analogue Pocket', url: 'https://retrorgb.com/the-anaglogizer-fpga-dac-for-the-analogue-pocket.html',
      sum: { en: 'An early hands-on introduction to Analogizer, from when only a handful of cores supported it.', es: 'Una de las primeras presentaciones del Analogizer, de cuando solo un puñado de cores lo soportaban.' } }
  ];

  /* ---------- cores (snapshot of the wiki table) ----------
     c: 'pocket' = settings in the Pocket menu · 'file' = analogizer.bin · 'jt' = crtcfg.bin
     s: SNAC controller ids supported                                                        */
  const D5 = ['db15', 'nes', 'snes', 'pce', 'psx'];
  const D4 = ['db15', 'nes', 'snes', 'pce'];
  const cores = [
    { n: 'PlayStation', v: '0.6.5', c: 'file', s: ['psx', 'guncon'], u: 'https://github.com/GuardianSoul/openfpga-PlayStation/releases/tag/v0.6.5', note: { en: 'Native SNAC support: digital pads, DualShock (rumble), NeGcon, mouse and Multitap (up to 8 players), and the G-Con45 (needs a sync cable). Since 0.6.5 it is set up with Analogizer Toolbox; the core menu adds Analogizer Options: real memory cards or PocketStation in the adapter’s card slot, and YPbPr 480p. Wheels and the Justifier should work but are untested.', es: 'Soporte SNAC nativo: mandos digitales, DualShock (con vibración), NeGcon, ratón y Multitap (hasta 8 jugadores), y la G-Con45 (necesita cable de sincronismo). Desde la 0.6.5 se configura con Analogizer Toolbox; el menú del core añade Analogizer Options: memory cards reales o PocketStation en la ranura del adaptador, e YPbPr 480p. Volantes y la Justifier deberían funcionar, pero no se han probado.' } },
    { n: 'MIRLO64', v: '1.0.2', c: 'pocket', s: ['n64'], u: 'https://github.com/tortugaveloz/MIRLO64/releases', note: { en: 'Native SNAC support for N64 pads, with cable harness. Since 1.0.2, Analogizer video also works in Mirlo64 Enhanced.', es: 'Soporte SNAC nativo para mandos N64, con arnés de cable. Desde la 1.0.2 el vídeo Analogizer funciona también en Mirlo64 Enhanced.' } },
    { n: 'Ikari Warriors / Victory Road', v: '1.2.1', c: 'file', s: ['ps2kb', 'db15', 'nes', 'snes', 'psx', 'n64'], u: 'https://github.com/RndMnkIII/IkariWarriors_Pocket/releases/latest', note: { en: 'Port of RndMnkIII’s MiSTer core. Every video output; 90° rotation in 480i (RGBS, RGsB, Y/C), 480i/480p (YPbPr) and SVGA 640x480, with Sharp/Smooth filter. ADPCM (Y8950) in Victory Road and Dogou Souken. NES/SNES: two pads, or one (player 1) with the PS/2 keyboard.', es: 'Port del core MiSTer de RndMnkIII. Todas las salidas de vídeo; giro de 90° en 480i (RGBS, RGsB, Y/C), 480i/480p (YPbPr) y SVGA 640x480, con filtro Sharp/Smooth. ADPCM (Y8950) en Victory Road y Dogou Souken. NES/SNES: dos mandos, o uno (jugador 1) con el teclado PS/2.' } },
    { n: 'Toaplan 68k Multicore', v: '1.0.0', c: 'file', s: ['db15', 'nes', 'snes', 'psx', 'n64'], u: 'https://github.com/RndMnkIII/Analogizer_BAZSET_Toaplan68K/releases/tag/1.0.0', note: { en: 'Separate core (Toaplan68K_Analogizer), same ROMs as BAZSET’s original. Every video output at the native refresh; 90° rotation in 480i, 480p and SVGA. N64 and PSX sticks also work as the d-pad. No PS/2 or GunCon.', es: 'Core independiente (Toaplan68K_Analogizer), mismas ROMs que el original de BAZSET. Todas las salidas de vídeo a la frecuencia nativa; giro de 90° en 480i, 480p y SVGA. Los sticks de N64 y PSX también funcionan como cruceta. Sin PS/2 ni GunCon.' } },
    { n: 'Mortal Kombat II', v: '0.1.0-analogizer.3', c: 'file', s: [...D5, 'n64'], u: 'https://github.com/RndMnkIII/openfpga-mortalkombat2/releases/tag/v0.1.0-analogizer.3', note: { en: 'Pre-release, not tested on hardware. Separate core (MK2_Analogizer). RGBS, RGsB, YPbPr, Y/C and SVGA scandoubler; Video Timing native 54.7 Hz or CRT 57.1 Hz.', es: 'Pre-release, sin probar en hardware. Core independiente (MK2_Analogizer). RGBS, RGsB, YPbPr, Y/C y scandoubler SVGA; Video Timing nativo 54,7 Hz o CRT 57,1 Hz.' } },
    { n: 'MiraxPocket', v: '0.1', c: 'file', s: ['ps2kb', ...D5, 'n64'], u: 'https://github.com/RndMnkIII/MiraxPocket/releases', note: { en: '', es: '' } },
    { n: 'MSX2', v: '0.5.5', c: 'file', s: ['ps2kb', ...D5], u: 'https://github.com/plasticbugs/analogue-pocket-msx2/releases/tag/v0.5.5', note: { en: '', es: '' } },
    { n: 'computer-msx', v: '0.9.1', c: 'file', s: ['ps2kb', ...D5], u: 'https://github.com/RndMnkIII/computer-msx/releases/tag/0.9.1', note: { en: '', es: '' } },
    { n: 'RallyX', v: '1.5.4', c: 'file', s: D5, u: 'https://github.com/vieira-fpga/openFPGA-RallyX/releases/tag/v1.5.4', note: { en: '', es: '' } },
    { n: 'SMS', v: '1.5.0', c: 'file', s: ['genesis', 'phaser', 'justifier'], u: 'https://github.com/RndMnkIII/openfpga-SMS/releases/tag/1.5.0', note: { en: 'Native SNAC support for SMS pads and the Light Phaser; also includes Genesis. Set up in the SEGA SNAC menu. Mega Drive light gun per the author (not yet in the wiki).', es: 'Soporte SNAC nativo para mandos SMS y la Light Phaser; incluye también Genesis. Se ajusta en el menú SEGA SNAC. Pistola de Mega Drive según el autor (aún no está en la wiki).' } },
    { n: 'ScummVM', v: '1.0.5', c: 'pocket', s: ['psx'], u: 'https://github.com/openfpgaOS/ScummVM/releases', note: { en: 'RGBHV output only.', es: 'Solo salida RGBHV.' } },
    { n: 'PocketTyrian', v: '0.9.1', c: 'pocket', s: ['snes', 'psx'], u: 'https://github.com/obsidian-dot-dev/PocketTyrian/releases', note: { en: '', es: '' } },
    { n: 'PocketDoom', v: '1.0.11', c: 'pocket', s: ['snes', 'psx'], u: 'https://github.com/thinkelastic/PocketDoom/releases', note: { en: '', es: '' } },
    { n: 'PocketQuake', v: '2.0.0', c: 'pocket', s: ['snes', 'psx'], u: 'https://github.com/thinkelastic/PocketQuake/releases', note: { en: '', es: '' } },
    { n: 'XaindSleena', v: '0.2.1', c: 'file', s: ['ps2kb', ...D5, 'n64'], u: 'https://github.com/RndMnkIII/Analogizer_openFPGA-XaindSleena/releases/latest', note: { en: 'RGBS, RGsB, YPbPr, Y/C and scandoubler. 0.2.1 adds 480i/480p NTSC for YPbPr TVs. PS/2 keyboard types 0x0C–0x0F. N64 not tested with real pads in this core yet.', es: 'RGBS, RGsB, YPbPr, Y/C y scandoubler. La 0.2.1 añade 480i/480p NTSC para televisores YPbPr. Tipos de teclado PS/2 0x0C–0x0F. N64 aún sin probar con mandos reales en este core.' } },
    { n: 'Sega X Board', v: '0.1.2-analogizer.1', c: 'file', s: [...D5, 'n64', 'guncon'], u: 'https://github.com/RndMnkIII/openFPGA-SegaXBoard/releases/tag/v0.1.2-analogizer.1', note: { en: 'RGBS, RGsB, YPbPr, Y/C and scandoubler. PlayStation analog and N64 sticks work as analog axes. One or two GunCon in Line of Fire (PSX adapter plus link-port sync cable, 15 kHz CRT). Line of Fire is the only two-player game.', es: 'RGBS, RGsB, YPbPr, Y/C y scandoubler. Los sticks analógicos de PlayStation y N64 funcionan como ejes analógicos. Una o dos GunCon en Line of Fire (adaptador PSX más cable de sincronismo en el puerto link, CRT a 15 kHz). Line of Fire es el único juego de dos jugadores.' } },
    { n: 'SpaceFish (Taito F3)', v: '1.2.1-analogizer.3', c: 'file', s: ['db15', 'nes', 'snes', 'psx'], u: 'https://github.com/RndMnkIII/SpaceFish/releases/tag/v1.2.1-analogizer.3', note: { en: 'Video: RGBS and RGsB only (15 kHz); Y/C, YPbPr and scandoubler are not in this build. One or two SNAC pads. PlayStation pads are read digitally (no analog sticks); no PC Engine, N64 or GunCon. Vertical games are not rotated on the analog output.', es: 'Vídeo: solo RGBS y RGsB (15 kHz); Y/C, YPbPr y scandoubler no están en esta versión. Uno o dos mandos SNAC. Los mandos PlayStation se leen en digital (sin sticks analógicos); sin PC Engine, N64 ni GunCon. Los juegos verticales no se giran en la salida analógica.' } },
    { n: 'World Rally', v: '1.0.1-analogizer.1', c: 'file', s: [...D5, 'n64'], u: 'https://github.com/RndMnkIII/World-Rally-Pocket/releases/tag/v1.0.1-analogizer.1', note: { en: 'RGBS, RGsB, YPbPr, Y/C and scandoubler. Two players (SNAC P1/P2); PlayStation and N64 sticks steer as a D-pad. Tested on hardware by the author.', es: 'RGBS, RGsB, YPbPr, Y/C y scandoubler. Dos jugadores (SNAC P1/P2); los sticks de PlayStation y N64 giran como una cruceta. Probado en hardware por el autor.' } },
    { n: 'World Rally 2', v: '1.0.0-analogizer.1', c: 'file', s: [...D5, 'n64'], u: 'https://github.com/RndMnkIII/World-Rally-2-Pocket/releases/tag/v1.0.0-analogizer.1', note: { en: 'RGBS, RGsB, YPbPr, Y/C and scandoubler. Two players (SNAC P1/P2); no gear button (joystick mode). The arcade’s second monitor is not output. Tested on hardware by the author.', es: 'RGBS, RGsB, YPbPr, Y/C y scandoubler. Dos jugadores (SNAC P1/P2); sin botón de marcha (modo joystick). No se saca el segundo monitor del arcade. Probado en hardware por el autor.' } },
    { n: 'JT cores (jtcores)', v: 'check online', c: 'jt', s: D4, u: 'https://github.com/jotego/jtcores', note: { en: 'Configured with crtcfg.bin.', es: 'Se configuran con crtcfg.bin.' } },
    { n: 'irem_m72', v: '0.2.6', c: 'file', s: D5, u: 'https://github.com/RndMnkIII/arcade-irem_m72_Analogizer/releases', note: { en: '', es: '' } },
    { n: 'Tecmo', v: '2.1', c: 'file', s: D5, u: 'https://github.com/RndMnkIII/Analogizer_openfpga-tecmo/releases', note: { en: '', es: '' } },
    { n: 'NES', v: '1.1.0', c: 'file', s: [...D5, 'zapper'], u: 'https://github.com/RndMnkIII/openfpga-NES-Analogizer', note: { en: 'Zapper with native SNAC support.', es: 'Zapper con soporte SNAC nativo.' } },
    { n: 'Amiga', v: '0.4.0-pre6', c: 'file', s: ['ps2kb', ...D4], u: 'https://github.com/RndMnkIII/Analogizer-Amiga/releases', note: { en: 'Pre-release from the latest upstream core. PS/2 keyboard and mouse with a NES, SNES or DB15 pad on the pass-through. RGBS, RGsB, YPbPr and SVGA (native 31 kHz modes passed through); no Y/C. OSD also on the CRT.', es: 'Pre-release a partir del core upstream más reciente. Teclado y ratón PS/2 con un mando NES, SNES o DB15 en el pass-through. RGBS, RGsB, YPbPr y SVGA (los modos nativos de 31 kHz pasan tal cual); sin Y/C. OSD también en el CRT.' } },
    { n: 'Neo Geo', v: '1.1.3', c: 'file', s: D5, u: 'https://github.com/RndMnkIII/Analogizer_Mazamars312_Neogeo_0.8.1/releases', note: { en: '', es: '' } },
    { n: 'Genesis', v: '1.0.3', c: 'pocket', s: D5, u: 'https://github.com/RndMnkIII/Analogizer_openFPGA-Genesis', note: { en: '', es: '' } },
    { n: 'PC Engine CD', v: '1.0.3', c: 'pocket', s: D5, u: 'https://github.com/RndMnkIII/openfpga-pcengine-cd_Analogizer/releases', note: { en: '', es: '' } },
    { n: 'PC Engine', v: '1.1.1', c: 'pocket', s: D5, u: 'https://github.com/RndMnkIII/Analogizer_openfpga-pcengine/releases', note: { en: '', es: '' } },
    { n: 'SNES', v: '1.0.2', c: 'pocket', s: D5, u: 'https://github.com/RndMnkIII/openfpga-SNES-Analogizer/releases', note: { en: '', es: '' } },
    { n: 'Atari Lynx', v: '1.0.1', c: 'pocket', s: D5, u: 'https://github.com/RndMnkIII/Analogizer-openfpga-AtariLynx/releases', note: { en: '', es: '' } },
    { n: 'Game Boy / Game Boy Color', v: '1.4.2', c: 'file', s: ['db15', 'nes', 'snes', 'psx', 'n64', 'pce'], u: 'https://github.com/RndMnkIII/Analogizer_openfpga-GBC/releases/tag/1.4.2', note: { en: 'Based on budude2’s 1.4.0, as new cores GB_Analogizer and GBC_Analogizer. CRT picture 240p 1x / 1.5x / 5:3, 480i 3x, 480p / VGA 3x. Link port works between Pockets. PC Engine only with a multitap, for SGB games. No cartridge support.', es: 'Basado en la 1.4.0 de budude2, como cores nuevos GB_Analogizer y GBC_Analogizer. Imagen en CRT 240p 1x / 1,5x / 5:3, 480i 3x, 480p / VGA 3x. El puerto link funciona entre Pockets. PC Engine solo con multitap, para juegos SGB. Sin soporte de cartuchos.' } },
    { n: 'Slapfight', v: '1.0.1', c: 'pocket', s: D5, u: 'https://github.com/RndMnkIII/Analogizer_arcade-slapfight/releases', note: { en: '', es: '' } },
    { n: 'Atari System 1', v: '1.0.1', c: 'pocket', s: D4, u: 'https://github.com/RndMnkIII/Analogizer-openFPGA-AtariSystem1/releases', note: { en: 'No PSX pads.', es: 'Sin mandos PSX.' } },
    { n: 'Gauntlet', v: '1.0.2', c: 'pocket', s: D4, u: 'https://github.com/RndMnkIII/Analogizer_openFPGA-Gauntlet/releases', note: { en: 'No PSX pads.', es: 'Sin mandos PSX.' } },
    { n: 'irem_m92', v: '1.0.2', c: 'pocket', s: D4, u: 'https://github.com/RndMnkIII/arcade-irem_m92_Analogizer/releases', note: { en: 'YPbPr is marked with an asterisk in the wiki, without explanation.', es: 'YPbPr aparece con asterisco en la wiki, sin explicación.' } },
    { n: 'Alpha Mission', v: '1.4', c: 'file', s: ['ps2kb', ...D5, 'n64'], u: 'https://github.com/RndMnkIII/Analogizer-Pocket-Alpha-Mission/releases/tag/1.4', note: { en: 'Every video output; 90° rotation in 480i (RGBS, Y/C), 480i/480p (YPbPr) and VGA 640x480, with Sharp/Smooth filter. Game speed NTSC 59.94 Hz or native. Players assigned in analogizer.bin; the second pad plays player 2’s turn.', es: 'Todas las salidas de vídeo; giro de 90° en 480i (RGBS, Y/C), 480i/480p (YPbPr) y VGA 640x480, con filtro Sharp/Smooth. Velocidad de juego NTSC 59,94 Hz o nativa. Jugadores asignados en analogizer.bin; el segundo mando juega el turno del jugador 2.' } }
  ];

  const configLabel = {
    pocket: { en: 'Pocket menu', es: 'Menú de la Pocket' },
    file: { en: 'analogizer.bin', es: 'analogizer.bin' },
    jt: { en: 'crtcfg.bin', es: 'crtcfg.bin' }
  };

  /* ---------- FAQ for the assistant ----------
     k: keywords/phrases (accent-free, lowercase, ES + EN). a: answer. go: page to open. */
  const faq = [
    {
      id: 'what', k: ['what is analogizer', 'que es analogizer', 'what does analogizer do', 'para que sirve', 'what is it', 'que hace'],
      q: { en: 'What is Analogizer?', es: '¿Qué es Analogizer?' },
      a: {
        en: 'Analogizer is an adapter that plugs into the Analogue Pocket’s cartridge slot and outputs 18-bit analog RGB through a VGA connector (ADV7123 DAC). It also lets you connect native controllers (DB15, NES, SNES, PC Engine and more) through its SNAC port.',
        es: 'Analogizer es un adaptador que se inserta en el puerto de cartucho de la Analogue Pocket y saca RGB analógico de 18 bits por un conector VGA (DAC ADV7123). También permite conectar mandos nativos (DB15, NES, SNES, PC Engine y más) mediante su puerto SNAC.'
      },
      go: 'index.html'
    },
    {
      id: 'sog', k: ['sog', 'sync on green', 'sincronismo en verde', 'switch sog', 'interruptor sog', 'rgsb'],
      q: { en: 'What is SOG and when do I need it?', es: '¿Qué es SOG y cuándo lo necesito?' },
      a: {
        en: 'SOG (Sync On Green) is a switch present on Analogizer R2 and later. It must be ON for RGsB and YPbPr output; RGBS, Y/C and VGA do not need it.',
        es: 'SOG (Sync On Green) es un interruptor presente en Analogizer R2 y posteriores. Debe estar en ON para la salida RGsB y YPbPr; RGBS, Y/C y VGA no lo necesitan.'
      },
      go: 'video.html'
    },
    {
      id: 'rev', k: ['r2', 'r3', 'r1', 'revision', 'revisions', 'revisiones', 'which version', 'que version', 'difference between r2', 'diferencia r2'],
      q: { en: 'What changed between R2 and R3?', es: '¿Qué cambió entre R2 y R3?' },
      a: {
        en: 'R2 added the SOG switch (needed for RGsB and YPbPr) and a new case with two tab options. R3 looks the same outside; the board has better routing of the digital signals to the video DAC, which only shows if the video signal uses 6 bits per colour channel. The wiki does not describe R1 beyond “base version: RGBS, Y/C and RGBHV, no SOG”.',
        es: 'R2 añadió el interruptor SOG (necesario para RGsB y YPbPr) y una carcasa nueva con dos opciones de pestaña. R3 es igual por fuera; la placa mejora el enrutado de las señales digitales hacia el DAC de vídeo, algo que solo se nota si la señal usa 6 bits por canal de color. La wiki no describe el R1 más allá de “versión base: RGBS, Y/C y RGBHV, sin SOG”.'
      },
      go: 'hardware.html'
    },
    {
      id: 'power', k: ['power', 'alimentacion', 'usb-c', 'usb c', 'charger', 'cargador', 'powered', 'enchufar', '5v', '5 v'],
      q: { en: 'How do I power it?', es: '¿Cómo se alimenta?' },
      a: {
        en: 'With a 5 V USB-C supply on the side connector — any modern phone charger, or the one that comes with the Pocket. External power is needed for the active Y/C adapter, for RGB on SCART and for native controllers.',
        es: 'Con una fuente USB-C de 5 V en el conector lateral: vale cualquier cargador de móvil moderno o el que trae la Pocket. La alimentación externa es necesaria para el adaptador Y/C activo, para RGB por SCART y para los mandos nativos.'
      },
      go: 'start.html'
    },
    {
      id: 'audio', k: ['audio', 'sound', 'sonido', 'headphone', 'auriculares', 'jack', 'altavoz'],
      q: { en: 'How do I get sound on the TV?', es: '¿Cómo saco el sonido por la TV?' },
      a: {
        en: 'Audio comes from the Pocket’s 3.5 mm headphone jack. Use an audio cable from that jack to your TV; some VGA → SCART cables include the 3.5 mm plug for exactly this.',
        es: 'El audio sale por el jack de auriculares de 3,5 mm de la Pocket. Usa un cable de audio desde ese jack a la TV; algunos cables VGA → SCART incluyen el conector de 3,5 mm para eso.'
      },
      go: 'start.html'
    },
    {
      id: 'scart', k: ['scart cable', 'cable scart', 'euroconector', 'vga to scart', 'vga a scart', 'which cable scart', 'que cable scart'],
      q: { en: 'Which VGA → SCART cable?', es: '¿Qué cable VGA → SCART?' },
      a: {
        en: 'The recommended one takes +5 V from VGA pin 9 to SCART pin 16 and has a 470 Ω resistor on CSYNC. The wiki also suggests reading the RetroRGB article on SCART cables before buying.',
        es: 'El recomendado lleva +5 V del pin 9 del VGA al pin 16 del SCART y tiene una resistencia de 470 Ω en CSYNC. La wiki también aconseja leer el artículo de RetroRGB sobre cables SCART antes de comprar.'
      },
      go: 'video.html'
    },
    {
      id: 'yc', k: ['y/c adapter', 'adaptador y/c', 'chroma', 'phase', 'fase', 'color wrong', 'colores raros', 'mike simone', 'ntsc pal'],
      q: { en: 'How do S-Video and composite work?', es: '¿Cómo funcionan S-Video y compuesto?' },
      a: {
        en: 'Both use the same Y/C mode: choose Analogizer Video Out → Y/C NTSC and use an active Y/C adapter (powered from VGA pin 9). Only Mike Simone’s active adapter designs are officially supported. If colours look off, the Chroma Add and Chroma Multiply sliders (0–31) adjust the phase, though you normally do not need to touch them.',
        es: 'Ambos usan el mismo modo Y/C: elige Analogizer Video Out → Y/C NTSC y un adaptador Y/C activo (alimentado desde el pin 9 del VGA). Solo los diseños activos de Mike Simone tienen soporte oficial. Si los colores no cuadran, los deslizadores Chroma Add y Chroma Multiply (0–31) ajustan la fase, aunque normalmente no hace falta tocarlos.'
      },
      go: 'video.html'
    },
    {
      id: 'quality', k: ['best quality', 'mejor calidad', 'which output', 'que salida', 'recommended output', 'mejor salida', 'quality order', 'orden de calidad'],
      q: { en: 'Which output looks best on a CRT?', es: '¿Qué salida se ve mejor en un CRT?' },
      a: {
        en: 'The recommended order on a CRT is: SCART RGB, then YPbPr, then Y/C S-Video, then Y/C composite, then SVGA.',
        es: 'El orden recomendado en un CRT es: SCART RGB, después YPbPr, luego Y/C S-Video, luego Y/C compuesto y por último SVGA.'
      },
      go: 'video.html'
    },
    {
      id: 'pocketoff', k: ['pocket off', 'screen off', 'apagar pantalla', 'turn off pocket screen', 'pantalla de la pocket'],
      q: { en: 'Can I switch the Pocket’s own screen off?', es: '¿Puedo apagar la pantalla de la Pocket?' },
      a: {
        en: 'Yes: every video type has a “Pocket OFF” variant (for example “RGBS, Pocket OFF”) that turns the Pocket’s screen off while the Analogizer is outputting.',
        es: 'Sí: cada tipo de vídeo tiene una variante “Pocket OFF” (por ejemplo “RGBS, Pocket OFF”) que apaga la pantalla de la Pocket mientras el Analogizer da salida.'
      },
      go: 'video.html'
    },
    {
      id: 'snac', k: ['snac', 'native controller', 'mando nativo', 'mandos nativos', 'which controllers', 'que mandos', 'supported controllers', 'controllers supported', 'ab switch', 'interruptor a/b', 'usb 3 cable', 'cable usb'],
      q: { en: 'Which controllers work and what cable do I need?', es: '¿Qué mandos funcionan y qué cable necesito?' },
      a: {
        en: 'SNAC supports DB15 (Neo Geo / arcade), NES, SNES, PC Engine (2-button, 6-button, Multitap), PSX, N64 and PS/2 keyboard/mouse, depending on the core. Use a SNAC adapter on the SNAC port — single or split for two pads — and keep the SNAC A/B switch on A. ' + USB3_RULE.en + ' ' + SNAC_WARN.en,
        es: 'SNAC admite DB15 (Neo Geo / arcade), NES, SNES, PC Engine (2 botones, 6 botones, Multitap), PSX, N64 y teclado/ratón PS/2, según el core. Usa un adaptador SNAC en el puerto SNAC (individual o split para dos mandos) y deja el interruptor SNAC A/B en A. ' + USB3_RULE.es + ' ' + SNAC_WARN.es
      },
      go: 'snac.html'
    },
    {
      id: 'config', k: ['configure', 'configurar', 'configuration', 'configuracion', 'analogizer.bin', 'crtcfg', 'pupdate', 'configurator', 'settings', 'ajustes', 'interact.json', 'menu de la pocket', 'pocket menu'],
      q: { en: 'How do I configure Analogizer?', es: '¿Cómo configuro Analogizer?' },
      a: {
        en: 'Three ways: (1) the core’s own Pocket menu, saved by Analogue’s firmware per core or per game; (2) analogizer.bin in Assets/analogizer/common, shared by all non-JT cores that do not use the Pocket menu for their configuration; (3) crtcfg.bin in Assets/jtpatreon/common, shared by all JT cores. The preferred way to generate the files is the Analogizer Toolbox core on the Pocket itself; Pupdate and the AnalogizerConfigurator app also make them.',
        es: 'Tres vías: (1) el menú propio del core en la Pocket, que el firmware de Analogue guarda por core o por juego; (2) analogizer.bin en Assets/analogizer/common, compartido por todos los cores que no son JT y que no utilizan el menú de la Pocket para su configuración; (3) crtcfg.bin en Assets/jtpatreon/common, compartido por los cores JT. La vía preferida para generar los ficheros es el core Analogizer Toolbox en la propia Pocket; Pupdate y la app AnalogizerConfigurator también los crean.'
      },
      go: 'setup.html'
    },
    {
      id: 'toolbox', k: ['toolbox', 'analogizer toolbox', 'configure from pocket', 'sin ordenador', 'without a computer', 'gun test', 'test de pistola', 'probar mandos', 'test controllers'],
      q: { en: 'What is Analogizer Toolbox?', es: '¿Qué es Analogizer Toolbox?' },
      a: {
        en: 'Analogizer Toolbox is an openFPGA core that configures Analogizer from the Pocket itself — no computer needed. It writes analogizer.bin and crtcfg.bin, and lets you test controllers, light guns and the video output.',
        es: 'Analogizer Toolbox es un core openFPGA que configura el Analogizer desde la propia Pocket, sin ordenador. Escribe analogizer.bin y crtcfg.bin, y permite probar mandos, pistolas y la salida de vídeo.'
      },
      go: 'setup.html'
    },
    {
      id: 'hdmi', k: ['hdmi', 'modern tv', 'tv moderna', 'lcd', 'oled', 'led tv', 'ossc', 'retrotink', 'upscaler', 'scaler'],
      q: { en: 'Can I use it with an HDMI TV?', es: '¿Puedo usarlo con una TV HDMI?' },
      a: {
        en: 'Not directly — Analogizer outputs analog video only. The wiki points to converters such as OSSC or RetroTINK; pick the cable that matches the converter’s input.',
        es: 'No directamente: Analogizer solo da vídeo analógico. La wiki cita conversores como OSSC o RetroTINK; elige el cable que corresponda a la entrada del conversor.'
      },
      go: 'video.html'
    },
    {
      id: 'case', k: ['case', 'carcasa', 'screen protector', 'protector de pantalla', 'tempered glass', 'cristal templado', 'does not fit', 'no encaja'],
      q: { en: 'Does it fit with a screen protector?', es: '¿Encaja con protector de pantalla?' },
      a: {
        en: 'The R2 case comes in two tab options: one for a Pocket without a tempered-glass screen protector and one for a Pocket with it. Protectors of a different thickness can stop the adapter from seating fully.',
        es: 'La carcasa R2 tiene dos opciones de pestaña: una para Pocket sin protector de cristal templado y otra para Pocket con él. Los protectores de otro grosor pueden impedir que el adaptador encaje del todo.'
      },
      go: 'hardware.html'
    },
    {
      id: 'buy', k: ['buy', 'comprar', 'store', 'tienda', 'where to buy', 'donde comprar', 'price', 'precio'],
      q: { en: 'Where can I buy it?', es: '¿Dónde lo compro?' },
      a: {
        en: 'The online store is analogizer-fpga.com. I cannot see current stock or prices from here, so check the store directly.',
        es: 'La tienda online es analogizer-fpga.com. Desde aquí no veo existencias ni precios actuales, así que consúltalos directamente en la tienda.'
      },
      go: 'index.html'
    },
    {
      id: 'snackinds', k: ['native support', 'soporte nativo', 'generic support', 'soporte generico', 'kinds of snac', 'tipos de soporte', 'extra buttons', 'botones extra', 'mapping', 'mapeo'],
      q: { en: 'What kinds of SNAC support are there?', es: '¿Qué tipos de soporte SNAC hay?' },
      a: {
        en: 'Two. Generic support tries to map the controls of each SNAC pad type to what a core expects from a controller through Analogue’s openFPGA; not every pad has enough buttons for all the controls, and some (the N64 pads, for example) have extra buttons that can be mapped in different ways depending on the core. Native support is when the core talks to the peripheral directly through the SNAC port, with no conversion in between: the Zapper in the NES core, SMS pads and the Light Phaser in the SMS core, and everything in MIRLO64 and in the PlayStation core.',
        es: 'Dos. El soporte genérico intenta asignar los controles de cada tipo de mando SNAC a lo que un core espera de un mando a través de openFPGA de Analogue; no todos los mandos tienen botones para todos los controles, y algunos (los de N64, por ejemplo) tienen botones extra que se pueden asignar de distintas maneras según el core. El soporte nativo es cuando el core habla directamente con el periférico por el puerto SNAC, sin conversiones intermedias: el Zapper en el core NES, los mandos SMS y la Light Phaser en el core SMS, y todo en MIRLO64 y en el core PlayStation.'
      },
      go: 'snac.html'
    },
    {
      id: 'snacusb', k: ['usb 3 port', 'usb3 port', 'usb port', 'puerto usb', 'usb 3 device', 'usb 3 devices', 'dispositivo usb', 'dispositivos usb', 'dispositivo usb 3', 'usb drive', 'usb stick', 'pendrive', 'plug usb', 'conectar usb', 'is snac usb'],
      q: { en: 'Is the SNAC port a USB 3 port?', es: '¿El puerto SNAC es un puerto USB 3?' },
      a: {
        en: 'No. It looks like a USB 3 type-A port, but electrically it has nothing to do with USB. Never connect USB 3 devices to it: you can damage the Pocket and the device you connect, and that is the user’s responsibility. Only SNAC adapters go there, joined with the USB 3 cable they need.',
        es: 'No. Se parece a un USB 3 tipo A, pero eléctricamente no tiene nada que ver con USB. No conectes nunca dispositivos USB 3: puedes dañar la Pocket y el propio dispositivo que conectes, y es responsabilidad del usuario. Ahí solo van adaptadores SNAC, unidos con el cable USB 3 que necesiten.'
      },
      go: 'snac.html'
    },
    {
      id: 'usbpad', k: ['usb gamepad', 'xbox', '8bitdo', 'bluetooth', 'wireless pad', 'mando usb', 'mando inalambrico', 'dualsense', 'switch pro'],
      q: { en: 'Can I use USB or Bluetooth gamepads?', es: '¿Puedo usar mandos USB o Bluetooth?' },
      a: {
        en: 'The wiki only documents native controllers over SNAC. It does not say anything about USB or Bluetooth pads with Analogizer, so I cannot confirm it — ask in the community or check the device-compatibility sheet the author maintains.',
        es: 'La wiki solo documenta mandos nativos por SNAC. No dice nada de mandos USB o Bluetooth con Analogizer, así que no puedo confirmarlo: pregunta en la comunidad o consulta la hoja de compatibilidad de dispositivos que mantiene el autor.'
      },
      go: 'snac.html'
    },
    {
      id: 'vga', k: ['scandoubler', 'rgbhv', 'vga monitor', 'monitor vga', 'svga', 'pc monitor', 'monitor de pc'],
      q: { en: 'Can I use a VGA monitor?', es: '¿Puedo usar un monitor VGA?' },
      a: {
        en: 'Yes: choose Analogizer Video Out → Scandoubler RGBHV and connect a straight VGA cable. It is the last option on the CRT quality ladder, but it works on a PC monitor.',
        es: 'Sí: elige Analogizer Video Out → Scandoubler RGBHV y conecta un cable VGA directo. Es la última opción de la escala de calidad en CRT, pero funciona en un monitor de PC.'
      },
      go: 'video.html'
    },
    {
      id: 'lightguns', k: ['light gun', 'light guns', 'lightgun', 'lightguns', 'pistola de luz', 'pistolas de luz', 'pistola', 'pistolas', 'menacer', 'super scope', 'superscope'],
      q: { en: 'Which light guns work?', es: '¿Qué pistolas de luz funcionan?' },
      a: {
        en: 'Documented: GunCon / G-Con45 in the PlayStation core (it needs a sync cable from the Pocket’s link port), the NES Zapper in the NES core, and the Sega Light Phaser in the SMS core (SEGA SNAC menu). The author also reports Mega Drive light-gun support next to the Genesis pads in the SMS core, but the wiki does not list it yet. The Sega Menacer and the SNES Super Scope are not documented.',
        es: 'Documentadas: GunCon / G-Con45 en el core PlayStation (necesita un cable de sincronismo desde el puerto link de la Pocket), el Zapper de NES en el core NES y la Sega Light Phaser en el core SMS (menú SEGA SNAC). El autor también indica soporte de pistola de Mega Drive junto a los mandos Genesis en el core SMS, pero la wiki aún no lo lista. El Sega Menacer y la Super Scope de SNES no están documentados.'
      },
      go: 'snac.html#guns'
    },
    {
      id: 'guncon', k: ['sync cable', 'cable de sincronismo', 'cable sync', 'cable de sync', 'gcon45 test', 'gcon45test', 'calibrate gun', 'calibrar pistola'],
      q: { en: 'What does the GunCon sync cable do?', es: '¿Para qué sirve el cable de sincronismo de la GunCon?' },
      a: {
        en: 'A light gun works out where it points from the console’s sync signal. The PlayStation core puts that signal on the Pocket’s link port, and the sync cable (link port → RCA) carries it to the gun side. To check the gun, use the G-Con45 test in Analogizer Toolbox or the GCON45 TEST disc.',
        es: 'Una pistola de luz calcula a dónde apunta a partir de la señal de sincronismo de la consola. El core PlayStation saca esa señal por el puerto link de la Pocket y el cable de sincronismo (puerto link → RCA) la lleva hasta el lado de la pistola. Para comprobarla, usa el test de G-Con45 del Analogizer Toolbox o el disco GCON45 TEST.'
      },
      go: 'snac.html#guns'
    },
    {
      id: 'lag', k: ['lag', 'latency', 'latencia', 'input lag', 'delay', 'retraso', 'zero lag', 'sin lag'],
      q: { en: 'Does Analogizer add lag?', es: '¿Añade lag el Analogizer?' },
      a: {
        en: 'RetroRGB’s Bob says in his 14 Dec 2026 lag analysis that Analogizer can output with zero lag on the Pocket. In the tests he discusses, the Dock’s HDMI output adds over two frames, and the Pocket’s own screen adds about one.',
        es: 'Bob, de RetroRGB, dice en su análisis de lag del 14 dic 2026 que el Analogizer puede dar salida sin retraso en la Pocket. En las pruebas que comenta, la salida HDMI del Dock añade más de dos fotogramas y la pantalla de la propia Pocket, cerca de uno.'
      },
      go: 'news.html'
    },
    {
      id: 'news', k: ['news', 'novedades', 'latest', 'what is new', 'whats new', 'what s new', 'anything new', 'que hay de nuevo', 'que hay nuevo', 'lo ultimo', 'retrorgb', 'article', 'articles', 'articulo', 'articulos', 'review', 'reviews', 'press', 'prensa', 'new cores', 'cores nuevos', 'nuevos cores'],
      q: { en: 'What is new?', es: '¿Qué hay de nuevo?' },
      a: {
        en: 'Latest: Ikari Warriors / Victory Road 1.2.1, Toaplan 68k Multicore 1.0.0, Game Boy / Game Boy Color 1.4.2 and Alpha Mission 1.4 (26 Dec 2026), PlayStation 0.6.5 with real memory cards and the modular Analogizer framework (25 Dec), the Amiga 0.4.0 pre-releases with PS/2 keyboard and mouse (20–22 Dec), Mortal Kombat II pre-release (21 Dec), Xain’d Sleena 0.2.1, World Rally and World Rally 2 (20 Dec) and Analogizer Toolbox 1.0.6 (19 Dec). The News page has the links.',
        es: 'Lo último: Ikari Warriors / Victory Road 1.2.1, Toaplan 68k Multicore 1.0.0, Game Boy / Game Boy Color 1.4.2 y Alpha Mission 1.4 (26 dic 2026), PlayStation 0.6.5 con memory cards reales y el framework modular de Analogizer (25 dic), las pre-releases 0.4.0 de Amiga con teclado y ratón PS/2 (20–22 dic), la pre-release de Mortal Kombat II (21 dic), Xain’d Sleena 0.2.1, World Rally y World Rally 2 (20 dic) y Analogizer Toolbox 1.0.6 (19 dic). En la página Novedades están los enlaces.'
      },
      go: 'news.html'
    }
  ];

  return { USB3_RULE, SNAC_WARN, displays, controllers, guns, news, cores, configLabel, faq };
})();
