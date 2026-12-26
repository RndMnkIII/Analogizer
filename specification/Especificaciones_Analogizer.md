# Especificaciones de Analogizer
## Hardware
* Basado en el DAC RGB ADV7123. Utiliza 6 bits por componente de color. Puede generar salida con SOG.Admite frecuencias de video de hasta 140MHz.
* Salida de video RGBS,RGsB,YPbPr,Y/C,RGBHV a través de conector VGA.
* Conector USB 3 para adaptores SNAC7 que permite conectar mandos de juegos nativos.
* Se conecta a la Analogue Pocket Utilizando el puerto de cartuchos.
* Alimentación externa de 5V utilizando puerto USB3 C. Necesaria para alimentacion de adaptador activo Y/C, activación de modo RGB en TV con SCART y alimentación de mandos de juegos nativos.
* Interruptor A/B para alternar disposicion de señales para dispositivos SNAC.
* Interruptor SOG (Analogizer R2) para activar funcionalidad Sync On Green.

## Fundamentos
 El fundamento del adaptador Analogizer es ampliar las posibilidades de la consola portatil Pocket de Analogue en dos aspectos fundamentales. Por un lado
 permitir obtener una salida de video analógica a partir de las señales de video que genera el core antes de ser adaptadas a las características
 de visualización de la Pocket. Esto implica usar la resolución, frecuencias de refresco, señales de sincronismo, etc del core original tal como fue
 implementado para replicar el sistema original. Por defecto no se aplica preprocesado más allá de adaptar ciertas señales para poder generar las
 diferentes salidas de video (RGBS,RGsB,YPbPr, Y/C,RGBHV). Esta señal de video será compatible con diferentes tipos de pantalla, el objetivo principal
 pantallas CRT con una frecuencia de funcionamiento de 15KHz y con diferentes tipos de entrada de video: SCART RGB, SCART SVideo, SCART Composite, video
 por componentes con YPbPr, SVideo, video compuesto. Además utilizando un módulo scandoubler se habre la posibilidad de visualizar el video utilizando
 monitores SVGA. Por otro lado se quiere añadir la posibilidad de utilizar mandos de juegos nativos con los cores de la Pocket. Esto se logra utilizando
 la base ya establecida de adaptadores SNAC oficiales para MiSTEr que utilizan el protocolo SNAC7 y conector USB 3 del tipo A. Analogizer en la actualidad
 ofrece soporte SNAC para mandos NeoGeo DB15, NES y SNES, PC Engine (incluido el multitap de 5 jugadores),
 Sega Master System, PlayStation (con multitap y GunCon), Nintendo 64 y teclado y ratón PS/2.
 Para los mandos de tipo PCEngine y el multitap NEC
 es necesario utilizar un arnés de cableado entre el adaptador SNAC y el Analogizer debido a ciertas limitaciones del adaptador Analogizer (no tiene libertad
 para configurar las señales SNAC como de entrada o salida a nivel individual y ciertas señales tienen un configuración fija de salida o entrada) debidas a como
 funciona el puerto de expansión de cartuchos de la Pocket. El adaptador dispone de un switch lateral marcado con A/B, siendo la posición por defecto la A. Esto
 afecta a la disposicion de las señales para el puerto SNAC. Con la configuración A se da soporte a los tipos de mandos antes enumerados. La B se usa para los mandos PSX. Toda esta funcionalidad consume recursos lógicos directamente de la FPGA Cyclone V de la Pocket
 que deben ser compartidos con la implementación del core en cuestión al que se le quiere añadir soporte.

## Señales de salida de video
 La principal utilidad de Analogizer es que permite obtener diferentes tipos de señales de video analógicas. Es fundamental implementar todas ellas, especialmente
 la salida Y/C para SVideo y video compuesto, teniendo en cuenta que la mayor parte de los dispositivos CRT TV de los que disponen los usuarios solo dispone de esta
 entradas de video, seguidos por los usuarios con TV con entrada de video por componentes y TV con entrada SCART. La salida SVGA se considera accesoria para usuarios
 que no disponen de pantallas de TV CRT pero si disponen de monitores de video SVGA.
 Por orden de calidad de salida de video en CRT se recomiendan: 

 * SCART RGB
 * Video por componentes YPbpr (requiere versión R2 de Analogizer con SOG)
 * Y/C SVideo
 * Y/C video compuesto
 * SVGA
  
 En esta tabla se establece el tipo de cable y/o adaptador necesario en función del tipo de salida de video:
 
 | SEÑAL DE VIDEO  | CABLE Y/O ADAPTADOR                | COMENTARIOS                                                                                                                           |
 | :-------------: | :--------------------------------: | :-----------------------------------------------------------------------------------------------------------------------------------: |
 | RGBS            | VGA TO SCART                       | Hay modelos especificos que incorporan tambien el conector de audio de tipo jack. Ver repositorio principal para mas información.     |
 | RGBS            | VGA TO BNC                         | Para modelos de CRT con entradas de tipo BNC. Normalmente se trata de pantallas de gama profesional de tipo PVM.                      |
 | RGsB            | VGA TO SCART                       | Parecido a YPbPr pero usa canales RGB con el sync en el canal G. Necesita Analogizer R2 con interruptor SOG (posicion ON)             | 
 | RGsB            | VGA TO component                   | Parecido a YPbPr pero usa canales RGB con el sync en el canal G. Necesita Analogizer R2 con interruptor SOG (posicion ON)             | 
 | YPbPr           | VGA TO component                   | esta cable tiene 3 cables RCA en el otro extremo. Requiere el uso de Analogizer R2 con interruptor SOG (posicion ON)                  |
 | Y/C             | Active Y/C adapter + cable         | Cable SVideo con conector MiniDIN4 o cable de video compuesto con conector RCA.                                                       |
 | RGBHV           | VGA                                | Cable VGA para conectar directamente a un monitor de este tipo.                                                                       |




  
## Adaptores SNAC para mandos
 La segunda funcionalidad en importancia que ofrece Analogizer es que permite usar adaptadores SNAC7 con conector USB 3 (tipo A) ya existentes en Analogizer con ciertas limitaciones.
 Este se traduce en que en la actualidad puedes utilizar mandos nativos que usen conectores Neogeo DB15, NES, SNES y PCEngine de 2 y 6 botones y el adaptador MultiTap NEC de 5 jugadores. Dicho esto existen una infinidad de diseños que en la mayoría de los casos funcionarán sin problemas. En el README del repositorio principal de Analogizer se irán añadiendo los diferentes tipos de adaptadores compatibles con Analogizer, existen versiones tanto para 1 mando como para 2 mandos (DB15,NES,SNES). Para los mandos del tipo
 PCEngine se requiere además de un arnés de cableado especificamente creado para analogizer (está disponible a la venta en la tienda online de Analogizer y además el diseño del pcb es público para los usuarios interesados en construirlo ellos mismos). En un extremo se conecta al adaptador SNAC por un conector USB 3 hembra de tipo A y por el otro extremo se
 conecta a Analogizer con un conector USB 3 macho de tipo A. Se pueden usar cables extensores USB 3 hembra-macho a conveniencia de los usuarios y es el método de conexión recomendado para evitar
 excsivo estress de los conectores si se conectan todos estos adaptadores entre sí directamente.
 Hay que tener en cuenta que los adaptadores SNAC de tipo Blue212 usa dos placas (una de ellas es especifica del mando nativo y tiene el conector nativo pero no posee circuiteria propia). La otra placa es un diseño común para todos los mandos y se conecta directamente a la anterior, esta provee toda la electrónica para hacer la conversión de niveles de voltage entre las señales de los mandos
 y Analogizer. 

## Framework de Analogizer (desarrollo)

Los cores añaden el soporte Analogizer con el framework modular de [`framework/`](../framework/README.es.md). Se describe
el juego en un fichero TOML y un script genera el módulo SystemVerilog, el `.qip`, el fragmento de `core_top` y las
entradas JSON de APF:

```sh
python3 framework/tools/analogizer_gen.py mi_core.toml -o framework/gen/mi_core
```

Puerto de cartuchos: en `core.json` hay que poner `"cartridge_adapter": 0`. El módulo generado gobierna todo el puerto.

| Señales del DAC | Puerto de cartuchos |
|---|---|
| R[5:0], HSync, VSync | `cart_tran_bank3` |
| B[0], BLANKn, G[5:0] | `cart_tran_bank2` |
| SNAC OUT2, OUT1, reloj de vídeo, B[5:1] | `cart_tran_bank1` |

![Puerto de cartuchos con Analogizer](../framework/docs/img/cartridge-port-es.svg)

![SNAC](../framework/docs/img/snac-lines-es.svg)

La dirección se cambia por banco entero, no por patilla.

Los ajustes se leen de `analogizer.bin` (4 bytes, little endian) en la dirección `0xF7000000` del bridge:

| Bits | Campo |
|---|---|
| 4:0 | Mando SNAC |
| 5 | Analogizer activado |
| 9:6 | Asignación de jugadores (puerto SNAC → jugador): 0 1→J1, 1 1→J2, 2 1,2→J1,J2, 3 1,2→J2,J1, 4 1,2→J3,J4, 5 1-4→J1-J4 |
| 13:10 | Vídeo: 0 RGBS, 1 RGsB, 2 YPbPr, 3 Y/C NTSC, 4 Y/C PAL, 5-9 SVGA scandoubler |
| 14 | Apagar la pantalla de la Pocket |
| 15 | OSD del core en Analogizer (el framework no lo dibuja) |
| 18:16 | Región (el framework no la usa) |

El fichero se crea desde la Pocket con [Analogizer Toolbox](https://github.com/RndMnkIII/AnalogizerToolbox):

![Analogizer Toolbox escribe analogizer.bin y el core lo lee al arrancar](../framework/docs/img/toolbox-flow-es.svg)

Los cores publicados antes de este framework conservan sus propios menús y ajustes.
