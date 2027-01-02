# escritorio-niri

Escritorio completo para [niri](https://github.com/YaLTeR/niri) hecho con [Quickshell](https://quickshell.org), con el
estilo de [osu!](https://osu.ppy.sh): barra, menú de aplicaciones, ajustes, notificaciones, capturas, portapapeles y
bloqueo. Va por módulos: cada quien activa solo lo que quiere.

![Ajustes](capturas/ajustes.png)
![Reproductor de la barra](capturas/barra.png)

Es un proyecto personal en desarrollo. Está en español y solo se ha probado en Arch Linux con niri 26.12 y Quickshell 0.3.2.
No está afiliado a osu! ni a ppy Pty Ltd.

```
shell.qml          carga los módulos activos
modulos.json       { "pantallas": true, ... }
nucleo/            tema y componentes compartidos: todo el estilo vive aquí
                   (Tema, Forma, Tarjeta, Ficha, Texto, Icono, Boton, Chip, Opcion,
                    Campo, Seccion, Aviso, Selector, Segmentos, Interruptor,
                    Buscador, Pestanas, Dato, Insignia, Globo,
                    Hexagono, Ajuste, BotonAjuste, Rotulo, Perilla, Asomo, Tramo, Cascada, Contador, Apriete, Entrada, Rango, BotonBarra, BotonPie, BotonVolver, Reloj, Tira, TarjetaImagen, TarjetaGrupo, Subtarjeta, Letra, Cuna, Estadistica, DatoCuna, FilaPuesto, Triangulos (fondo), Sistema (singleton: datos del equipo), Info, Medidor, BarraSegmentada, Histograma,
                    Panel, Lanzador, Paneles)
                   Regla: los módulos no usan Rectangle/Text ni colores propios.
modulos/<nombre>/  un módulo; no importa a otros módulos, solo qs.nucleo
                   modulo.json describe qué necesita y cómo se abre
```

## Instalar

1. Instala niri, Quickshell, PipeWire y una letra Nerd Font (los iconos). Lo que pide cada módulo está en su `modulo.json`.
2. Clona el repositorio y enlázalo:

   ```sh
   git clone https://github.com/JoKradept/escritorio-niri
   ln -s "$PWD/escritorio-niri" ~/.config/quickshell/escritorio
   ```
3. Apaga en `modulos.json` lo que no quieras (`false`).
4. Arranca con `qs -c escritorio`. Para que abra solo, agrega a `~/.config/niri/config.kdl`:

   ```kdl
   spawn-at-startup "qs" "-c" "escritorio"
   binds {
       Mod+O { spawn "~/.config/quickshell/escritorio/atajo" "ajustes" "alternar"; }
       Mod+Space { spawn "~/.config/quickshell/escritorio/atajo" "aplicaciones" "alternar"; }
       Mod { release { spawn "~/.config/quickshell/escritorio/atajo" "barra" "asomar"; }; }   // Super sola: la barra, 3 s
   }
   ```
5. El menú y el portapapeles difuminan lo de atrás. Para que incluya las ventanas, y no solo el fondo de pantalla, agrega también:

   ```kdl
   layer-rule {
       match namespace="^escritorio-(aplicaciones|portapapeles)$"
       background-effect { xray false; }
   }
   ```
6. Para que los ajustes de ventanas, teclado y aspecto tengan efecto, agrega al final del mismo archivo:

   ```kdl
   include optional=true "escritorio-aspecto.kdl"
   include optional=true "escritorio-ventanas.kdl"
   include optional=true "escritorio-entrada.kdl"
   ```

El atajo sugerido de cada módulo está en su `modulo.json`. Lo que se elige en los ajustes se guarda en
`~/.config/escritorio/ajustes.json`.

Para que gaste menos memoria, arráncalo con `MALLOC_CONF="narenas:2,dirty_decay_ms:500,muzzy_decay_ms:0,background_thread:true,thp:never"`
en el entorno: en reposo baja de unos 220 a unos 160 MB (medido con dos pantallas de 1080p y NVIDIA).

## Módulos

| Módulo | Qué hace | Necesita |
|---|---|---|
| ajustes | barra lateral con buscador y las secciones de los demás módulos (Super+O) | — |
| pantallas | sección de ajustes para acomodar monitores (Super+P) | su servicio, abajo; wl-mirror para duplicar |
| audio | perillas de volumen, micrófono, brillo y batería (Super+A); el engrane abre su sección en los ajustes, con ecualizador de 10 bandas y varias salidas a la vez; las mismas perillas salen al llevar el ratón a la orilla y al cambiar volumen, micrófono o brillo con las teclas, y se pueden mover (`qs -c escritorio ipc call brillo subir\|bajar` y `volumen subir\|bajar`) | PipeWire |
| fondo | fondo de triángulos en cada pantalla | — |
| permisos | contraseñas (administrador, rbw, llavero), qué pantalla compartir y elegir archivos (con yazi) | servicios D-Bus y portal, abajo |
| entrada | pantalla de inicio de sesión; se instala aparte: `sudo modulos/entrada/sistema/instalar.sh` (y `quitar`) | greetd |
| grabar | video (Super+S; otra vez detiene) o foto (Super+Shift+S) de una pantalla, ventana o sección | gpu-screen-recorder, ffmpeg, slurp, jq |
| barra | barra de tareas: espacios, ventanas, bandeja, canasta (capturar, grabar, lo último copiado y lo que arrastres o pegues, para llevarlo a otra app o al teléfono), red, Bluetooth, teléfono (enviarle archivos, ver los suyos y su pantalla), USB, micrófono, audio (abre el reproductor), energía y notificaciones (con las actualizaciones pendientes de pacman y del AUR), qué app usa la cámara o el micrófono, y avisos cortos (mayúsculas, cargador) | PipeWire, BlueZ (y `mpris-proxy`, de bluez-utils, para la música del teléfono), udisks2; para el teléfono, kdeconnect, sshfs, scrcpy y qrencode |
| aplicaciones | menú de aplicaciones como la selección de canciones de osu! (Super+Espacio); cada app puede llevar sus fondos y su canción (opcional) | — |
| portapapeles | historial de lo que copias (Super+Alt+V) | wl-clipboard, jq |
| bloqueo | pantalla de bloqueo; corre aparte de la UI | PAM |
| hora | panel que sube con olas al tocar la hora: calendario, clima, temporizador y alarmas | wl-clipboard; el clima, de [Open-Meteo](https://open-meteo.com) |
| apagar | menú de apagar, suspender y cerrar sesión | systemd |
| aspecto, ventanas, dispositivos, energia, sistema | secciones de ajustes: tamaño, letra, cursor, ventanas de niri, teclado, ratón, energía, hora, respaldo | — |
| animaciones | muestras de animación para comparar | — |
| paleta | muestra todos los componentes de nucleo/ (`qs -c escritorio ipc call paleta alternar`) | — |

`permisos` necesita, fuera del proyecto: `~/.local/share/dbus-1/services/` (`org.gnome.keyring.SystemPrompter`
y `org.freedesktop.impl.portal.desktop.escritorio`), `~/.local/share/xdg-desktop-portal/portals/escritorio.portal`
y `~/.config/xdg-desktop-portal/niri-portals.conf`. Borrarlos regresa a los diálogos de GNOME/GTK.
`barra` maneja el WiFi con iwd (y el cable con systemd-networkd) o con NetworkManager: usa el que esté corriendo. Con iwd, el
hotspot se prepara una vez con `sudo modulos/barra/sistema/instalar-hotspot.sh`.

`pantallas` recuerda cada combinación de monitores con un servicio de usuario. Él escribe las pantallas de niri: quita antes
tus bloques `output` y no uses kanshi a la vez.

```sh
install -Dm755 modulos/pantallas/servicio/pantallas ~/.local/bin/pantallas
install -Dm644 modulos/pantallas/servicio/pantallas.service ~/.config/systemd/user/pantallas.service
echo 'include optional=true "pantallas.kdl"' >> ~/.config/niri/config.kdl
systemctl --user enable --now pantallas
```

Si se cambia `nucleo/` o `entrada/`, hay que volver a correr su `instalar.sh`: usa una copia.

## Nombres

Para pedir un cambio basta con decir el componente y el tipo: "Selector flotante". Son los
mismos nombres que salen debajo de cada muestra en la paleta (Super + Shift + C).

| Componente | Tipos (y como se escribe en el codigo) |
|---|---|
| Boton | normal · primario (`primario`) · relieve (`relieve`) · alternable (`alternable`) · peligro (`peligro`) |
| Chip | normal · relleno (`relleno`) |
| Aviso | normal · orilla (`orilla`) |
| Segmentos | normal · relieve (`relieve`) |
| Selector | boton: normal · relieve (`relieve`). Lista: caja · flotante (`listaSinFondo`) · tarjeta (`etiqueta`: como la fila de Ajuste, con contorno morado) · recta (`listaRecta`, baja alineada; se combina con las otras). Seleccion: suave (gris) · llena (`seleccion: "llena"`) |
| Ficha | inclinada · recta (`inclinacion: 0`) |
| Grafica | barras (`BarraSegmentada`) · histograma (`Histograma`) |
| Reloj | hora con la fecha · solo hora (`conFecha: false`) · algo mas junto a la fecha (`extra`) |
| Tira (pildoritas de color) | normal · con icono (`icono`) |
| Entrada (envuelve a cualquiera: `Entrada { Boton {} }`) | derecha · izquierda (`desde: "izquierda"`) |

Opcion ya entra desde la derecha; `conEntrada: false` lo apaga.

Sin tipos: Logo (la galleta de osu! con Arch), FondoTriangulos, Dialogo (pregunta al centro con dos `BotonDialogo`), CampoClave (contraseña con ojo), Tarjeta con imagen (`TarjetaImagen`), Tarjeta de grupo (`TarjetaGrupo`), Triangulos (rellenos; `relleno: false` = solo la orilla, para lo de la seleccion de canciones), Subtarjeta (el renglon que sale debajo, como una dificultad), Cuña (`Cuna`, fondo inclinado pegado a una orilla), Dato de cuña (`DatoCuna`, icono y valor), Estadística (`Estadistica`, rayita, nombre y valor), Fila de puesto (`FilaPuesto`, renglon de la clasificacion), Letra (`Letra`, texto con los tamaños de osu!), Boton de barra (`BotonBarra`), Boton de arriba (`BotonArriba`), Modos (`Modos`), Usuario (`Usuario`) y Fondo de barra (`FondoBarra`): las piezas de la barra superior de osu!, 42 de alto en unidades del juego (`Tema.altoBarra`); con el menu de aplicaciones abierto la barra de tareas se queda arriba y muestra las categorias (`Paneles.bajoBarra`, `modos`, `modo`), Boton de pie (`BotonPie`; `orilla: "arriba"` lo voltea para un panel superior), Boton volver (`BotonVolver`), Grafica (historial de lineas chiquito, hasta dos series), Insignia, Globo, Pestanas, Buscador, Rango (dos agarraderas sobre un degradado), Ajuste (la barra morada), Tramo (sección en paralelogramo con la orilla de arriba fija), Cascada (pila de Tramos por una sola diagonal, se destapan al abrir), Notificacion (como las de osu!: icono en su cuadro, app, texto y botones, y la franja que la borra; clic va a la app, clic derecho o ⋯ abre Detalles en un panel lateral; `flotante` = la de la esquina, con la línea del tiempo que le queda), AccionNota (botón de una notificación), BotonChico (botón redondo de 24 px, con anillo opcional), BotonAviso (acción de una notificación), Cajon (contenido de una ventanita de la barra, como los paneles de la barra de osu!: `forma` panel, lateral o suelta; `cabeza` fija), Aparece (despliega y recoge su contenido en lugar de `visible`), Vivos (Repeater cuyas filas entran, salen y cambian de lugar con animación), TarjetaEstado (lo más importante de un panel, en grande: los detalles de un aviso), Franja (opciones pegadas, una elegida), Rubro (sección de un Cajon con su título: se pliega, o con `interruptor` se prende y apaga; con `confirmar` pregunta antes), Riel (la barra morada sola), Renglon (fila con icono, lucecita de elegida o interruptor), RenglonBarra (la barra de los ajustes de osu!, con silenciar), FondoRenglon (el fondo de esas dos), Enfoque (el marco del control que tiene el foco del teclado; con `Tema.tecla` Tab, flechas, Enter y Espacio), Asomo (el ↺ que restablece), Perilla, Campo, Opcion (la fila
grande con icono), Hexagono, Info, Dato, Medidor, Contador, Texto, Seccion (columna), Panel (ventana).

## Tamano

La escala de toda la UI se elige en Super+O > Aspecto > Tamaño (fabrica: `QT_SCALE_FACTOR=1.2`). Hay que
reiniciar `qs` (hay un boton ahi mismo). En 1080p el maximo es 1.3: arriba de eso la paleta ya no cabe.

## Movimiento y piezas reutilizables

Lo comun sale de estas piezas de `nucleo/`. Para cambiar el
caracter de **toda** la UI (las duraciones de osu!) se edita solo `Movimiento.qml`.

| Pieza | Para que |
|---|---|
| `Movimiento` | Los tipos de movimiento: vivo, agil, suave, seco, amplio, largo |
| `Resorte` | Un numero que va a su `meta` en OutQuint, como en osu!; con `fisico` es un resorte (rueda, arrastres, sacudidas) |
| `ResorteLento` | Lo mismo a 60 pasos por segundo, para detalles chicos que se mueven solos (el tic del reloj) |
| `Ritmo` | `t` en ms, 30 veces por segundo, solo mientras `activo`. Para lo que se mueve sin parar: una animacion con `loops: Infinite` redibuja la ventana entera en cada refresco |
| `Tinte`, `Fundido` | Cambios de color y de transparencia (`Behavior on color { Tinte {} }`) |
| `Apriete` | Encoger al presionar y rebotar; `brincar()` |
| `Llegada` | Entrada deslizante |
| `Presencia` | Entrar **y salir** con animacion, cerrando su hueco (Aviso) |
| `Orillas` | Indicador que cambia de lugar y de ancho (Segmentos, Pestanas) |
| `Recorrido` | Scroll con rueda o touchpad (Seccion, aplicaciones) |
| `Menu` | Menu contextual de osu! (`OsuContextMenu`), para los menus del sistema (bandeja); los submenus se abren a un lado |
| `Ola` | Barras que suben juntas |
| `Salientes` · `Traslado` | Tarjetas de un carrusel que nacen de la de arriba y se van de lado |
| `Sacudida` | Negacion: 8 px a cada lado |
| `Senalado` | Luz bajo el raton en la barra |
| `Portada` | Imagen que al cambiar entra de lado (reproductor) |
| `Relieve` | Capa de afuera del relieve |
| `BarraScroll` | Barra de scroll inclinada (Seccion, Selector) |
| `Hoja` | Panel de pantalla completa dentro de un Lanzador, en lugar de `PanelWindow`: vive en la ventana de su pantalla que ya existe (`Lienzos`). Crear una ventana detiene la UI unos 30 ms en NVIDIA |
| `Lateral` | Barra lateral de alto completo desde la izquierda, como la configuracion de osu! (va en un Lanzador, igual que Panel) |
| `Subtitulo` | Titulo de un grupo de controles dentro de un Apartado |
| `Secciones` · `Bloque` | Un modulo aporta sus Apartados a los ajustes sin que nadie lo importe |
| `AjusteInterruptor` | Fila de si o no: etiqueta e interruptor |
| `BotonAncho` · `Lamina` | Boton a todo lo ancho con triangulos (`Lamina` es su fondo) |
| `Nota` | Recuadro solido: morado informa, `alerta` amarillo |
| `Plegable` | Titulo con pastilla que pliega sus controles ("Dispositivo: Tableta" en osu!) |
| `Apartado` | Seccion de un Lateral: raya, titulo y controles; la activa se aclara y las demas se atenuan. `parte: true` = subseccion |
| `BotonRedondo` | Boton redondo con anillo (silenciar en Perilla) |

Excepciones a proposito: la apertura del Selector y la estela de sus
renglones (tiempos de `OsuDropdown`), y pulsos y destellos de una sola vez.
Dentro de un `Resorte`, `meta` y `valor` son los suyos: para leer los del componente usar su id.

## Aplicaciones y audio, copiados de osu!

El menu de aplicaciones es la seleccion de canciones y Super+A el aviso de volumen. Las medidas y
colores salen del codigo de osu! (MIT, `nucleo/LICENCIA-osu.txt`) y de capturas del juego. Por dentro el
menu mide 810 de alto y se agranda entero; las orillas inclinadas siguen `x = X0 - 0.2 * y`.
Torus y Venera son comerciales: se usan Quicksand y Michroma (`nucleo/fuentes/LEEME.md`).

## Sonidos

Super+O > Sonidos tiene tres perfiles: **Mudo**, **Suave** (clics, paneles y avisos; el de fábrica) y **osu!** (todo, también al
pasar el ratón, escribir y mover barras). Un control los usa con `Suena { target: area }`, y un campo de texto con
`Teclas { target: entrada }`; lo demás llama a `Sonidos.toca("nombre")`.

## Créditos

- Medidas, colores y animaciones de [osu!](https://github.com/ppy/osu), MIT: `nucleo/LICENCIA-osu.txt`.
- Sonidos de [osu-resources](https://github.com/ppy/osu-resources), **CC BY-NC 4.0** (sin uso comercial): `nucleo/sonidos/LICENCIA.txt`.
- Letras Quicksand y Michroma, OFL: `nucleo/fuentes/`.
- Nombres de emojis de [CLDR](https://github.com/unicode-org/cldr-json) y su orden de `emoji-test.txt`, © Unicode, Inc.,
  [licencia Unicode](https://www.unicode.org/license.txt) (`modulos/aplicaciones/emojis.json`, lo genera `emojis.py`).

## Licencia

Copyright (C) 2026 JoKradept. El código es libre bajo la [GPL](LICENSE), versión 3 o, si prefieres, una posterior: puedes
usarlo, cambiarlo y compartirlo, y si repartes una versión modificada compartes también su código con la misma licencia.
Se entrega sin garantía.

No cubre lo que es de otros, que conserva la suya (ver Créditos). Los sonidos no permiten uso comercial: para vender algo
basado en este repositorio hay que quitar `nucleo/sonidos/`.
