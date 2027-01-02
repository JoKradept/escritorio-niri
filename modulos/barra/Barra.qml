import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.nucleo

// Modulo "barra": la barra de tareas de arriba, como la barra superior de osu!.
// Escondida: sale al dejar el cursor 0.75 s en la orilla de arriba de una pantalla, y se va al salir.
// Fijada (boton del alfiler): solo en la pantalla principal del servicio `pantallas`, y niri le
// deja su espacio. Tambien es el servidor de notificaciones (Avisos). Lo fijado se recuerda en ~/.local/state.
Scope {
    id: barra

    property int espera: 150                    // ms en la orilla antes de salir (en los ajustes)
    property bool fija: false
    property string principal: ""               // puerto de la pantalla principal

    // ---- lo que se recuerda
    FileView {
        id: archivo
        path: Quickshell.statePath("barra.json")
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                barra.fija = d.fija === true;
                barra.mostrarInternet = d.mostrarInternet === true;
                if (Array.isArray(d.fijos)) barra.fijos = d.fijos.filter(k => k !== "microfono");    // ya no existe
                if (typeof d.espera === "number") barra.espera = d.espera;
                barra.ultimoBt = d.ultimoBt ?? ""; barra.ultimaVpn = d.ultimaVpn ?? "";
            } catch (e) {}
            barra.yaLeido();
        }
        onLoadFailed: barra.yaLeido()
    }
    function guardar() { archivo.setText(JSON.stringify({ fija: fija, fijos: fijos, espera: espera, mostrarInternet: mostrarInternet, ultimoBt: ultimoBt, ultimaVpn: ultimaVpn }) + "\n"); }
    property string ultimoBt: ""                // direccion; los usan los clics de la barra (Acciones)
    property string ultimaVpn: ""
    // Al recargar, el Bluetooth contesta antes de que se lea el archivo: guardar ahi borraria lo demas.
    property bool leido: false
    property var porRecordar: ({})
    function yaLeido() { leido = true; recordar(porRecordar); }
    function recordar(d) { if (!leido) { porRecordar = Object.assign({}, porRecordar, d); return; } let va = false; for (const k in d) if (barra[k] !== d[k]) { barra[k] = d[k]; va = true; } if (va) guardar(); }
    property bool mostrarInternet: false        // que salga en lo que se graba o comparte
    readonly property bool internetPrivada: !mostrarInternet || wf.compartiendo !== ""
    function ponerMostrarInternet(si) { mostrarInternet = si; guardar(); }
    function ponerEspera(ms) { espera = ms; guardar(); }
    function fijar(si) { fija = si; guardar(); }
    // Lo que se ve siempre, aunque la barra este escondida (Super+O > Barra):
    // "compartiendo", "graficas", "avisos", "reloj".
    property var fijos: []
    function alternarFijo(clave) {
        fijos = fijos.includes(clave) ? fijos.filter(k => k !== clave) : [...fijos, clave];
        guardar();
    }

    Canasta { id: canasta }
    readonly property alias telefono: tel
    readonly property alias cesto: canasta      // `canasta: canasta` se leeria a si misma

    // Lo que sale en la barra (en los ajustes); de fabrica, todo.
    readonly property alias enUso: uso
    function ver(que) { return Preferencias.leer("barra." + que, true) !== false; }
    readonly property bool doceHoras: ver("doceHoras")
    readonly property bool conSegundos: ver("segundos")

    Mando {
        target: "barra"
        function fijar(): void { barra.fijar(true); }
        function soltar(): void { barra.fijar(false); }
        function alternar(): void { barra.fijar(!barra.fija); }
        // Abrir una ventanita con el teclado (en la pantalla principal):
        //   qs -c escritorio ipc call barra abrir internet      (bluetooth, microfono, audio, usb, energia, avisos)
        function abrir(que: string): void { barra.pedir(que); }
        // Meta sola: la barra sale 3 s en la pantalla con foco; otra vez, se va.
        function asomar(): void { barra.asomarse(wm.espacios.find(e => e.is_focused)?.output ?? barra.dondeFija); }
    }
    signal pedir(string que)
    signal asomarse(string donde)

    // ---- la pantalla principal, del servicio pantallas (sin el, la primera)
    Socket {
        id: pantallas
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/pantallas.sock"
        connected: true
        onConnectedChanged: {
            if (connected) { write('{"cmd":"suscribir"}\n'); flush(); }
            else reconectar.start();
        }
        onError: reconectar.start()
        parser: SplitParser {
            onRead: linea => {
                try {
                    const r = JSON.parse(linea);
                    if (r.ok) barra.principal = (r.pantallas.find(p => p.principal && p.encendida) ?? {}).puerto ?? "";
                } catch (e) {}
            }
        }
    }
    Timer { id: reconectar; interval: 3000; onTriggered: if (!pantallas.connected) pantallas.connected = true }
    readonly property string dondeFija: Quickshell.screens.some(s => s.name === principal) ? principal : (Quickshell.screens[0]?.name ?? "")

    Niri { id: wm }
    Conexiones { id: cnx; atento: barra.hayInternetAbierto }
    Recursos { id: rec; activo: barra.fijos.includes("graficas") }     // en la barra ya no estan: solo si se fijan
    Avisos { id: avs; compartiendo: wm.compartiendo }
    Acciones { id: acc; barra: barra; con: cnx; wifi: wf; avisos: avs; telefono: tel }
    AjustesBarra { act: nuevas; barra: barra; avisos: avs; con: cnx; acciones: acc }
    AjustesRed { barra: barra; con: cnx; wifi: wf }
    Emparejar { pantalla: Quickshell.screens.find(s => s.name === barra.dondeFija) ?? null }
    Wifi { id: wf; nm: cnx.nm; abierta: barra.hayInternetAbierto }
    property bool hayInternetAbierto: false
    Telefono { id: tel }
    Actualizaciones { id: nuevas }
    Uso { id: uso }
    Corto {}
    AjustesTelefono { tel: tel }

    // ---- musica: todos los reproductores (playerctld solo copia al ultimo: no se cuenta)
    readonly property var reproductores: Mpris.players.values.filter(p => !p.dbusName.includes("playerctld"))
    property string elegido: ""             // se queda en uno: pausarlo no salta a otro que ya sonaba
    onReproductorChanged: Qt.callLater(() => { if (barra.reproductor) barra.elegido = barra.reproductor.dbusName; })
    // Solo cambia solo cuando otro empieza a sonar y el de ahora esta callado.
    Instantiator {
        model: Mpris.players
        QtObject {
            required property var modelData
            readonly property bool suena: modelData.isPlaying
            onSuenaChanged: if (suena && !modelData.dbusName.includes("playerctld") && !barra.reproductor?.isPlaying) barra.elegido = modelData.dbusName
        }
    }
    // El telefono: BlueZ no lo pone con los demas reproductores; mpris-proxy (de bluez-utils) si.
    Process { running: barra.bt?.enabled ?? false; command: ["setpriv", "--pdeathsig", "TERM", "mpris-proxy"] }
    readonly property var reproductor: reproductores.find(p => p.dbusName === elegido)
                                       ?? reproductores.find(p => p.isPlaying) ?? reproductores[0] ?? null

    // ---- audio y bluetooth, para los iconos
    readonly property var salidaAudio: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [barra.salidaAudio, barra.microfono].filter(n => n) }
    readonly property var microfono: Pipewire.defaultAudioSource
    readonly property string iconoAudio: {
        const a = salidaAudio?.audio;
        if (!a || a.muted || a.volume <= 0.001) return "󰖁";
        return Volumen.leer(salidaAudio) < 0.34 ? "󰕿" : Volumen.leer(salidaAudio) < 0.67 ? "󰖀" : "󰕾";
    }
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property int btConectados: bt ? bt.devices.values.filter(d => d.connected).length : 0

    readonly property bool hayPila: UPower.displayDevice?.isLaptopBattery ?? false
    readonly property real carga: UPower.displayDevice?.percentage ?? 0

    function abrirModulo(nombre) { if (Paneles.activo === nombre) Paneles.quitar(nombre); else Paneles.abrir(nombre); }
    Component.onCompleted: Paneles.hayBarra = true
    Component.onDestruction: Paneles.hayBarra = false
    function gib(v) { return v.toFixed(v < 10 ? 1 : 0) + " GiB"; }

    // Pantallas donde la barra se ve ahora, y donde tiene una ventanita abierta (las ponen las pantallas).
    property var vistaEn: []
    property var abiertaEn: []
    function marcar(lista, nombre, si) { return si ? [...lista.filter(x => x !== nombre), nombre] : lista.filter(x => x !== nombre); }
    // Las notificaciones bajan cuando la barra se asoma y se esconden mientras hay una ventanita abierta.
    readonly property int arribaAvisos: fija || vistaEn.includes(dondeFija) ? Tema.altoBarra(Quickshell.screens.find(s => s.name === dondeFija)) + 8 : 8
    readonly property bool apartarAvisos: abiertaEn.includes(dondeFija)

    // ---- avisos en pantalla: en la principal. Dos ventanas por la regla de niri (ver Globos).
    LazyLoader {
        active: avs.privado
        Globos { screen: Quickshell.screens.find(s => s.name === barra.dondeFija) ?? null; avisos: avs; privada: true; arriba: barra.arribaAvisos; apartado: barra.apartarAvisos }
    }
    LazyLoader {
        active: !avs.privado
        Globos { screen: Quickshell.screens.find(s => s.name === barra.dondeFija) ?? null; avisos: avs; privada: false; arriba: barra.arribaAvisos; apartado: barra.apartarAvisos }
    }

    Variants {
        model: Quickshell.screens
        Scope {
            id: pantalla
            required property var modelData
            readonly property string nombre: modelData.name
            readonly property bool fijaAqui: barra.fija && barra.dondeFija === nombre
            property bool llamada: false        // salio por la orilla
            readonly property real u: Tema.escalaBarra(modelData)
            readonly property int alto: Tema.altoBarra(modelData)
            // Con el menu de aplicaciones abierto en esta pantalla la barra es su cabecera.
            readonly property bool conMenu: Paneles.bajoBarra && Paneles.pantalla === nombre
            // Al cerrarse el menu, si el cursor sigue en la barra, se queda hasta que salga.
            onConMenuChanged: if (conMenu) ir(""); else if (cuerpoHover.hovered) llamada = true
            readonly property bool mostrar: fijaAqui || conMenu || llamada || abierto !== ""
            onMostrarChanged: barra.vistaEn = barra.marcar(barra.vistaEn, nombre, mostrar)
            onAbiertoChanged: {
                barra.abiertaEn = barra.marcar(barra.abiertaEn, nombre, abierto !== "" || saliendo !== "");
                if (abierto !== "") return;
                porTeclado = false;
                if (!encima) irse.restart();        // cerrada con Esc y el raton en otro lado: la barra tambien se va
            }

            // Ventanita abierta: "internet", "bluetooth", "telefono", "microfono", "audio", "usb", "energia", "avisos", "canasta" o "".
            property string abierto: ""
            // La que se esta yendo: sigue viva un instante para salir hacia arriba.
            property string saliendo: ""
            // Los avisos en pantalla esperan a que termine de irse.
            onSaliendoChanged: barra.abiertaEn = barra.marcar(barra.abiertaEn, nombre, abierto !== "" || saliendo !== "")
            Timer { id: despedida; interval: Movimiento.ms(600) + 20; onTriggered: pantalla.saliendo = "" }
            // Unico lugar que cambia `abierto`. Antes de cambiarlo marca la que se va (si no, se destruye sin
            // animarse) y prende el velo (niri apila por orden de llegada: asi queda debajo).
            function ir(que) {
                if (que === abierto) return;
                if (abierto !== "") { saliendo = abierto; despedida.restart(); }
                Sonidos.toca(que !== "" ? "overlay-pop-in" : "overlay-pop-out");
                velado = que !== "";
                abierto = que;
            }
            function esconder() { ir(""); llamada = false; }
            property real ancla: 0
            // Abierta con el teclado: no se cierra hasta que el raton entre y salga (o Esc).
            property bool porTeclado: false
            Connections {
                target: barra
                function onPedir(que) {
                    if (pantalla.nombre !== barra.dondeFija) return;
                    que = ({ musica: "audio", grabar: "canasta", brillo: "energia", bateria: "energia" })[que] ?? que;
                    const b = ({ canasta: bCanasta, internet: bInternet, bluetooth: bBluetooth, telefono: bTelefono, microfono: bMicrofono, audio: bAudio, usb: bUsb, energia: bEnergia, avisos: bAvisos })[que];
                    if (!b?.visible) return;
                    pantalla.porTeclado = pantalla.abierto !== que;
                    if (pantalla.mostrar) { pantalla.alternar(que, b); return; }
                    // Escondida, los botones aun no tienen lugar: primero sale la barra y luego la ventanita.
                    pantalla.llamada = true;
                    pedida.que = que; pedida.boton = b; pedida.restart();
                }
            }
            Connections {
                target: barra
                function onAsomarse(donde) {
                    if (donde !== pantalla.nombre || pantalla.fijaAqui || pantalla.conMenu || pantalla.abierto !== "") return;
                    pantalla.llamada = !pantalla.llamada;
                    if (pantalla.llamada) asomada.restart();
                }
            }
            // «Mas ajustes»: la ventanita ya cumplio, aunque los ajustes salgan en la otra pantalla.
            Connections { target: Secciones; function onDestinoChanged() { if (Secciones.destino !== "") pantalla.ir(""); } function onSaltar() { pantalla.ir(""); } }
            Timer { id: asomada; interval: 3000; onTriggered: if (!pantalla.encima && pantalla.abierto === "") pantalla.llamada = false }
            Timer { id: pedida; property string que: ""; property var boton: null; interval: 120; onTriggered: pantalla.alternar(que, boton) }
            function alternar(que, boton) {
                if (conMenu && !Paneles.arrastra) Paneles.activo = "";      // la ventanita sale en lugar del menu
                if (abierto === que) { ir(""); return; }
                // Un boton quitado en los ajustes no tiene lugar: la ventanita sale a la derecha.
                ancla = boton.visible ? boton.mapToItem(null, boton.width / 2, 0).x : modelData.width;
                ir(que);
                if (que === "avisos") avs.visto();
            }
            // Menu de un icono de la bandeja.
            property var iconoMenu: null
            property real anclaMenu: 0
            property bool menuSaliendo: false
            function abrirMenu(icono, x) { quitarMenu.stop(); menuSaliendo = false; anclaMenu = x; iconoMenu = icono; ir(""); }
            function cerrarMenu() { if (iconoMenu) { menuSaliendo = true; quitarMenu.restart(); } }
            Timer { id: quitarMenu; interval: 50 + Movimiento.ms(280); onTriggered: pantalla.iconoMenu = null }
            LazyLoader {
                active: pantalla.iconoMenu !== null
                Menu {
                    screen: pantalla.modelData
                    menu: pantalla.iconoMenu?.menu ?? null
                    ancla: pantalla.anclaMenu
                    arriba: pantalla.alto + 4
                    saliendo: pantalla.menuSaliendo
                    onCerrar: pantalla.cerrarMenu()
                }
            }

            // Se cierra si el cursor no esta ni en la barra ni en la ventanita (ni hay un menu abierto).
            readonly property bool encima: cuerpoHover.hovered || traen.containsDrag || (cesta.item?.encima ?? false) || (iconoMenu !== null && !menuSaliendo) || (normal.item?.encima ?? false)
                                           || (avisosPriv.item?.encima ?? false) || (avisosPub.item?.encima ?? false)
                                           || (internetPriv.item?.encima ?? false) || (internetPub.item?.encima ?? false)
            onEncimaChanged: {
                if (encima) { irse.stop(); porTeclado = false; }
                else if (!porTeclado) irse.restart();
            }
            Timer {
                id: irse
                interval: 300
                onTriggered: {
                    // Con los detalles de una notificacion abiertos encima, espera a que se cierren.
                    if (Paneles.encimaDeTodo > 0 || despues.running) return;
                    pantalla.ir("");
                    if (!pantalla.fijaAqui) pantalla.llamada = false;
                }
            }
            // Recien soltado algo en la canasta: un momento para verlo.
            Timer { id: despues; interval: 2000; onTriggered: if (!pantalla.encima && !pantalla.porTeclado) irse.restart() }
            Connections {
                target: canasta
                function onLlego() { if (pantalla.abierto === "canasta") despues.restart(); }
            }
            Connections {
                target: Paneles
                function onEncimaDeTodoChanged() { if (Paneles.encimaDeTodo === 0 && !pantalla.encima && !pantalla.porTeclado) irse.restart(); }
            }

            // Velo detras de la ventanita: negro bajo la barra que se pierde hacia abajo, como el de
            // Super+A. No recibe el raton, y se queda al pasar de una ventanita a otra.
            property bool velado: false
            Resorte { id: velo; inicio: 0; meta: pantalla.velado ? 1 : 0; dura: pantalla.velado ? 2500 : 200; minimo: 0.002 }
            LazyLoader {
                active: pantalla.velado || velo.valor > 0.01
                Hoja {
                    screen: pantalla.modelData
                    arriba: pantalla.alto
                    z: -1
                    toca: null
                    sinTeclado: true
                    Rectangle {
                        anchors.fill: parent
                        // En pasos de un tono: al final de la curva casi ningun cuadro cambia nada, y cada uno pinta toda la pantalla.
                        opacity: Math.round(Math.max(0, Math.min(1, velo.valor)) * 220) / 220
                        gradient: Gradient {
                            GradientStop { position: 0; color: Tema.velar(0.85, "barra.sombra") }
                            GradientStop { position: 1; color: "transparent" }
                        }
                    }
                }
            }

            PanelWindow {
                id: ventana
                // Siempre abierta, aunque no se vea: crear una ventana detiene toda la UI unos 30 ms (NVIDIA).
                screen: pantalla.modelData
                anchors { top: true; left: true; right: true }
                // Abajo sobra lugar (transparente y sin recibir clics, ver mask) para lo que baja al pasar
                // el cursor.
                implicitHeight: pantalla.alto + 56
                // Solo fijada le pide espacio a niri; asomada pasa por encima sin mover ventanas.
                // (Escribir exclusiveZone obliga el modo Normal: por eso la zona es 0 si no esta fijada.)
                exclusionMode: ExclusionMode.Normal
                exclusiveZone: pantalla.fijaAqui ? pantalla.alto : 0
                color: "transparent"
                WlrLayershell.layer: pantalla.conMenu || pantalla.velado ? WlrLayer.Overlay : WlrLayer.Top
                WlrLayershell.namespace: "escritorio-barra"
                mask: Region { item: pantalla.mostrar ? cuerpo : orilla }

                // Con el cursor en la barra: los rotulos de los botones (RotuloArriba) y el degradado que deja
                // leerlos (Toolbar.cs). Es un popup para quedar encima del menu y de las ventanitas.
                readonly property Item rotulos: capaRotulos
                PopupWindow {
                    anchor.window: ventana
                    anchor.onAnchoring: {       // QT_SCALE_FACTOR corre el ancla en el segundo monitor (ver Globo)
                        const de = 1 - 1 / (parseFloat(Quickshell.env("QT_SCALE_FACTOR")) || 1);
                        anchor.rect.x = pantalla.modelData.x * de;
                        anchor.rect.y = pantalla.alto + pantalla.modelData.y * de;
                    }
                    anchor.rect.width: 1
                    anchor.rect.height: 1
                    anchor.edges: Edges.Top | Edges.Left
                    anchor.gravity: Edges.Bottom | Edges.Right
                    anchor.adjustment: PopupAdjustment.None
                    // Nunca 0 (la ventana lo vale un instante al volver a salir): niri desconecta a toda la UI.
                    implicitWidth: Math.max(1, pantalla.modelData.width)
                    implicitHeight: Math.max(1, 80 * pantalla.u)
                    color: "transparent"
                    mask: Region {}
                    visible: cuerpoHover.hovered || degradado.opacity > 0
                    Rectangle {
                        id: degradado
                        // Con una ventanita abierta solo oscurece mientras hay un rotulo que leer.
                        readonly property bool sale: cuerpoHover.hovered && (!pantalla.velado || capaRotulos.dueno !== null)
                        anchors.fill: parent
                        opacity: sale ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Movimiento.ms(degradado.sale ? 2500 : 200); easing.type: Easing.OutQuint } }
                        gradient: Gradient {
                            GradientStop { position: 0; color: Tema.velar(0.7, "barra.sombra") }
                            GradientStop { position: 1; color: "transparent" }
                        }
                    }
                    Item {
                        id: capaRotulos
                        property Item dueno: null   // el rotulo que se esta mostrando
                        scale: pantalla.u
                        transformOrigin: Item.TopLeft
                    }
                }

                Item {      // entrar y salir como Toolbar.cs (PopIn, PopOut)
                    id: entra
                    property real valor: 0
                    property real alfa: 0
                    states: State { when: pantalla.mostrar; PropertyChanges { entra.valor: 1; entra.alfa: 1 } }
                    transitions: [
                        Transition {
                            to: ""
                            NumberAnimation { property: "valor"; duration: Movimiento.ms(500); easing.type: Easing.OutQuint }
                            NumberAnimation { property: "alfa"; duration: Movimiento.ms(500); easing.type: Easing.InQuint }
                        },
                        Transition {
                            NumberAnimation { property: "valor"; duration: Movimiento.ms(500); easing.type: Easing.OutQuint }
                            NumberAnimation { property: "alfa"; duration: Movimiento.ms(125); easing.type: Easing.OutQuint }
                        }
                    ]
                }

                Item {
                    id: cuerpo
                    width: parent.width
                    height: pantalla.alto
                    y: -pantalla.alto * (1 - entra.valor)
                    opacity: entra.alfa
                    visible: pantalla.mostrar || entra.valor > 0.01
                    HoverHandler { id: cuerpoHover }

                    FondoBarra { anchors.fill: parent }
                    // Arrastrar algo a la barra abre la canasta; se puede soltar en cualquiera de las dos.
                    DropArea {
                        id: traen
                        anchors.fill: parent
                        enabled: barra.ver("canasta")
                        onEntered: e => {
                            e.accepted = canasta.sirve(e);
                            if (e.accepted && pantalla.abierto !== "canasta") pantalla.alternar("canasta", bCanasta);
                        }
                        onDropped: e => canasta.recibir(e)
                    }

                    // Por dentro va en unidades de osu! (40 de alto) y se agranda junto, como el menu.
                    Item {
                        id: dentro
                        width: cuerpo.width / pantalla.u
                        height: 40
                        scale: pantalla.u
                        transformOrigin: Item.TopLeft

                        // ---- izquierda: ajustes e inicio
                        Row {
                            id: izquierda
                            BotonArriba { activo: Paneles.activo === "ajustes"; icono: "󰢻"; texto: "ajustes"; detalle: "cambia el escritorio a tu gusto"; atajo: Atajos.de("ajustes"); onPulsado: barra.abrirModulo("ajustes") }
                            BotonArriba {
                                icono: pantalla.conMenu ? "󰚡" : "󰀻"
                                texto: pantalla.conMenu ? "volver al escritorio" : "aplicaciones"
                                detalle: pantalla.conMenu ? "" : "abre tus programas"
                                atajo: pantalla.conMenu ? "" : Atajos.de("aplicaciones")
                                // Con el portapapeles (o el menu) abierto, cierra el que este.
                                onPulsado: if (pantalla.conMenu) Paneles.activo = ""; else barra.abrirModulo("aplicaciones")
                            }
                            // Solo donde se fija: en la pantalla principal.
                            BotonArriba {
                                visible: barra.ver("fijar") && pantalla.nombre === barra.dondeFija
                                icono: barra.fija ? "󰐃" : "󰤱"
                                texto: barra.fija ? "soltar la barra" : "fijar la barra"
                                detalle: barra.fija ? "se esconderá al quitar el ratón" : "se queda siempre a la vista"
                                tonoReposo: barra.fija ? Tema.acento : "#ffffff"
                                onPulsado: barra.fijar(!barra.fija)
                            }
                        }

                        // ---- centro: el escritorio, o las categorias mientras el menu esta abierto
                        Resorte { id: cambio; meta: pantalla.conMenu ? 1 : 0; dura: 500 }
                        Item {
                            id: centro
                            anchors.left: izquierda.right
                            anchors.right: derecha.left
                            height: 40
                            clip: cambio.valor > 0.01 && cambio.valor < 0.99

                            RowLayout {
                                width: parent.width
                                height: 40
                                y: 40 * cambio.valor
                                opacity: Math.max(0, 1 - cambio.valor)
                                visible: opacity > 0.01
                                spacing: 0
                                Espacios { visible: barra.ver("espacios"); Layout.fillHeight: true; niri: wm; salida: pantalla.nombre }
                                Tareas {
                                    visible: barra.ver("ventanas")
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    niri: wm
                                    espacio: wm.activoDe(pantalla.nombre)?.id ?? -1
                                }
                            }

                            Item {
                                width: parent.width
                                height: 40
                                y: -40 * (1 - cambio.valor)
                                opacity: Math.max(0, Math.min(1, cambio.valor))
                                visible: opacity > 0.01
                                Modos { lista: Paneles.modos; activo: Paneles.modo; onElegido: x => Paneles.modoElegido(x) }
                            }
                        }

                        // ---- derecha: el estado, el usuario, el reloj y las notificaciones
                        Row {
                            id: derecha
                            anchors.right: parent.right
                            height: 40
                            // Lo de segundo plano, solo en el escritorio (el menu tiene lo suyo).
                            Bandeja {
                                visible: barra.ver("bandeja") && !pantalla.conMenu && cuantos > 0
                                viva: pantalla.mostrar
                                onPedirMenu: (icono, x) => pantalla.abrirMenu(icono, x)
                            }
                            // Capsula verde: una app usa la camara o el microfono. El clic dice cual.
                            Item {
                                id: bUso
                                visible: uso.apps.length > 0
                                implicitWidth: capsula.width + 12
                                implicitHeight: 40
                                Rectangle {
                                    id: capsula
                                    anchors.centerIn: parent
                                    width: dibujos.implicitWidth + 18
                                    height: 24
                                    radius: 12
                                    color: toca.containsMouse ? Qt.lighter(Tema.exito, 1.15) : Tema.exito
                                    Row {
                                        id: dibujos
                                        anchors.centerIn: parent
                                        spacing: 6
                                        Dibujo { visible: uso.conCamara.length > 0; text: "󰄀"; tono: "#000000" }
                                        Dibujo { visible: uso.conMicro.length > 0; text: barra.microfono?.audio?.muted ? "󰍭" : "󰍬"; tono: "#000000" }
                                    }
                                }
                                Suena { target: toca }
                                MouseArea { id: toca; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pantalla.alternar("microfono", bUso) }
                                RotuloArriba {
                                    mostrar: toca.containsMouse && pantalla.abierto !== "microfono"
                                    titulo: uso.conCamara.length === 0 ? "micrófono en uso" : uso.conMicro.length === 0 ? "cámara en uso" : "cámara y micrófono en uso"
                                    detalle: uso.apps.map(a => a.n).join(", ")
                                }
                            }
                            // La canasta, con lo copiado y la captura. Grabando o compartiendo sale en rojo.
                            BotonArriba {
                                id: bCanasta
                                readonly property bool enCurso: wm.compartiendo || Paneles.grabando !== null
                                visible: barra.ver("canasta") || enCurso || pantalla.abierto === "canasta"
                                icono: Paneles.grabando ? "󰑊" : wm.compartiendo ? "󰄘" : "󱆁"
                                texto: Paneles.grabando ? "grabando" : wm.compartiendo ? "compartiendo" : "canasta"
                                detalle: acc.aviso("canasta") || (enCurso ? "detenlo o toma una captura" : "captura, lo copiado y lo que arrastres aquí")
                                cuenta: enCurso ? 0 : canasta.cosas.length
                                tonoReposo: enCurso ? Tema.rojo : "#ffffff"
                                activo: pantalla.abierto === "canasta"
                                onPulsado: pantalla.alternar("canasta", bCanasta)
                                onOtroClic: cual => acc.hacer("canasta", cual, pantalla, bCanasta)
                                Fijar { clave: "compartiendo"; duena: barra }
                            }
                            // Solo mientras esta prendido; el clic lo apaga.
                            BotonArriba {
                                visible: Juego.activo
                                icono: "󰊴"; texto: Juego.titulo; detalle: "clic para apagarlo"
                                tonoReposo: Tema.rosa
                                onPulsado: Juego.alternar()
                            }
                            // VPN de WireGuard activa: escudo verde junto a internet.
                            BotonArriba {
                                visible: cnx.vpn && barra.ver("vpn")
                                icono: "󰦝"; texto: "vpn activa"; detalle: cnx.vpns.map(v => v.nombre).join(", ")
                                tonoReposo: Tema.exito
                                onPulsado: pantalla.alternar("internet", bInternet)
                            }
                            BotonArriba {
                                id: bInternet
                                visible: barra.ver("internet")
                                icono: cnx.iconoRed; texto: "internet"
                                detalle: acc.aviso("internet") || (cnx.avion ? "modo avión" : !cnx.salida ? "sin conexión" : wf.conectada?.nombre ?? "redes, hotspot y vpn")
                                onOtroClic: cual => acc.hacer("internet", cual, pantalla, bInternet)
                                activo: pantalla.abierto === "internet"
                                onPulsado: pantalla.alternar("internet", bInternet)
                            }
                            BotonArriba {
                                id: bBluetooth
                                visible: barra.bt !== null && barra.ver("bluetooth")
                                icono: !barra.bt?.enabled ? "󰂲" : barra.btConectados > 0 ? "󰂱" : "󰂯"
                                texto: "bluetooth"
                                detalle: acc.aviso("bluetooth") || (!barra.bt?.enabled ? "apagado" : barra.btConectados === 0 ? "nada conectado" : barra.bt.devices.values.filter(d => d.connected).map(d => d.name).join(", "))
                                onOtroClic: cual => acc.hacer("bluetooth", cual, pantalla, bBluetooth)
                                activo: pantalla.abierto === "bluetooth"
                                onPulsado: pantalla.alternar("bluetooth", bBluetooth)
                            }
                            BotonArriba {
                                id: bTelefono
                                visible: tel.actual !== null && barra.ver("telefono")
                                icono: "󰄜"; texto: "teléfono"
                                detalle: acc.aviso("telefono") || (!tel.conectado ? tel.actual?.nombre + ", sin conexión" : tel.actual.nombre + (tel.actual.carga >= 0 ? " · " + tel.actual.carga + " %" : ""))
                                tonoReposo: tel.conectado ? "#ffffff" : "#80ffffff"
                                activo: pantalla.abierto === "telefono"
                                onPulsado: pantalla.alternar("telefono", bTelefono)
                                onOtroClic: cual => acc.hacer("telefono", cual, pantalla, bTelefono)
                                // El clic de la rueda no pudo ensenar su pantalla: se abre la ventanita, que dice que falta.
                                Connections { target: tel; function onPideAyuda() { if (pantalla.nombre === barra.dondeFija && !barra.abiertaEn.length && bTelefono.visible) barra.pedir("telefono"); } }
                            }
                            BotonArriba {
                                id: bUsb
                                visible: cnx.memorias.length > 0 && barra.ver("usb")
                                icono: "󰕓"; texto: "usb"; detalle: acc.aviso("usb") || ("tus memorias conectadas")
                                onOtroClic: cual => acc.hacer("usb", cual, pantalla, bUsb)
                                cuenta: cnx.memorias.length
                                activo: pantalla.abierto === "usb"
                                onPulsado: pantalla.alternar("usb", bUsb)
                            }
                            BotonArriba {
                                id: bMicrofono
                                readonly property var audio: barra.microfono?.audio ?? null
                                visible: barra.ver("microfono") && audio !== null
                                icono: audio?.muted ? "󰍭" : "󰍬"
                                texto: audio?.muted ? "micrófono silenciado" : "micrófono"
                                detalle: acc.aviso("microfono") || acc.nombre(barra.microfono)
                                onOtroClic: cual => acc.hacer("microfono", cual, pantalla, bMicrofono)
                                tonoReposo: audio?.muted ? Tema.rojo : "#ffffff"
                                activo: pantalla.abierto === "microfono"
                                onPulsado: pantalla.alternar("microfono", bMicrofono)
                            }
                            BotonArriba {
                                id: bAudio
                                visible: barra.ver("audio")
                                icono: barra.iconoAudio
                                texto: "audio"
                                readonly property int porciento: barra.salidaAudio?.audio ? (barra.salidaAudio.audio.muted ? 0 : Math.round(Volumen.leer(barra.salidaAudio) * 100)) : -1
                                detalle: acc.aviso("audio") || ((porciento >= 0 ? "volumen al " + porciento + " % · " : "") + "la rueda lo cambia")
                                onOtroClic: cual => acc.hacer("audio", cual, pantalla, bAudio)
                                nivel: barra.ver("volumen") ? porciento / 100 : -1
                                activo: pantalla.abierto === "audio"
                                onPulsado: pantalla.alternar("audio", bAudio)
                                WheelHandler {
                                    property real junta: 0
                                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                    onWheel: e => {
                                        junta += e.angleDelta.y;
                                        const n = Math.trunc(junta / 120);
                                        junta -= n * 120;
                                        if (n === 0) return;
                                        Paneles.volumenPuesto = Date.now();
                                        Volumen.mover(Preferencias.leer("volumenes.paso", 5) / 100 * n);
                                        Sonidos.mueve(Volumen.leer(barra.salidaAudio));
                                    }
                                }
                            }
                            BotonArriba {
                                id: bEnergia
                                visible: barra.ver("energia")
                                // Sin bateria (una de escritorio) es solo el brillo.
                                icono: barra.hayPila ? Tema.pila(barra.carga, !UPower.onBattery) : "󰖨"
                                texto: barra.hayPila ? "energía" : "brillo"
                                numero: barra.hayPila && barra.ver("bateria") ? Math.round(barra.carga * 100) : ""
                                detalle: acc.aviso("energia") || ((barra.hayPila ? "batería al " + Math.round(barra.carga * 100) + " % · " : "") + "la rueda cambia el brillo")
                                onOtroClic: cual => acc.hacer("energia", cual, pantalla, bEnergia)
                                tonoReposo: barra.hayPila && UPower.onBattery && barra.carga <= 0.2 ? Tema.rojo : "#ffffff"
                                activo: pantalla.abierto === "energia"
                                onPulsado: pantalla.alternar("energia", bEnergia)
                                WheelHandler {
                                    // 5 % por muesca; el touchpad manda pedacitos, que se juntan.
                                    property real junta: 0
                                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                    onWheel: e => {
                                        junta += e.angleDelta.y;
                                        const n = Math.trunc(junta / 120);
                                        junta -= n * 120;
                                        if (n !== 0) Brillo.mover(Preferencias.leer("volumenes.paso", 5) / 100 * n);
                                    }
                                }
                            }
                            BotonArriba {
                                visible: (Paneles.hora?.enBarra ?? false) && Paneles.hora.resta > 0
                                icono: "󰔛"
                                numero: Paneles.hora?.letrero ?? ""
                                molde: numero.replace(/\d/g, "0")
                                texto: "temporizador"
                                detalle: Paneles.hora?.corre ? "el botón derecho lo pausa" : "en pausa; el botón derecho lo sigue"
                                tonoReposo: Paneles.hora?.corre ? Tema.amarillo : "#ffffff"
                                onPulsado: Paneles.hora.ir("tiempo")
                                onOtroClic: cual => { if (cual === "derecho") Paneles.hora.pausar(); }
                            }
                            Reloj {
                                visible: barra.ver("reloj")
                                conFecha: barra.ver("fecha")
                                doceHoras: barra.doceHoras
                                segundos: barra.conSegundos
                                conRotulo: true
                                detalle: acc.aviso("reloj") || (Paneles.hora ? "calendario, clima, temporizador y alarmas" : "")
                                activo: Paneles.activo === "hora" && pantalla.conMenu
                                onPulsado: Paneles.hora?.ir("hoy")
                                onOtroClic: cual => acc.hacer("reloj", cual, pantalla, null)
                                Fijar { clave: "reloj"; duena: barra }
                            }
                            BotonArriba {
                                id: bAvisos
                                visible: barra.ver("avisos")
                                icono: avs.modo === "nomolestar" ? "󰂛" : avs.modo === "discreto" ? "󰂠" : (avs.sinVer > 0 ? "󰂞" : "󰂚")
                                texto: "notificaciones"
                                detalle: acc.aviso("avisos") || (avs.sinVer > 0 ? avs.sinVer + " sin ver" : nuevas.quiere && nuevas.lista.length > 0 ? nuevas.lista.length + " actualizaciones pendientes" : "lo que te han avisado")
                                onOtroClic: cual => acc.hacer("avisos", cual, pantalla, bAvisos)
                                cuenta: avs.sinVer
                                activo: pantalla.abierto === "avisos"
                                onPulsado: pantalla.alternar("avisos", bAvisos)
                                Fijar { clave: "avisos"; duena: barra }
                            }
                        }
                    }
                }

                // Orilla de arriba: 2 px que esperan al cursor. Si la barra ya se ve, no hace falta.
                Item {
                    id: orilla
                    width: parent.width
                    height: 2
                    visible: !pantalla.mostrar
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: llegar.restart()
                        onExited: llegar.stop()
                    }
                    // Arrastrando algo, el raton no avisa que entro. Se rehace cada vez, para que no crea que lo
                    // arrastrado sigue adentro.
                    Loader {
                        anchors.fill: parent
                        active: !pantalla.mostrar && barra.ver("canasta")
                        sourceComponent: DropArea {
                            onEntered: e => { e.accepted = canasta.sirve(e); if (e.accepted) llegar.restart(); }
                            onExited: llegar.stop()
                        }
                    }
                    Timer { id: llegar; interval: Math.max(1, barra.espera); onTriggered: pantalla.llamada = true }
                }
            }

            // ---- lo fijado: una pastilla arriba a la derecha de la principal, mientras la barra no se ve
            Component {
                id: cCompartiendo
                BotonBarra {
                    visible: wm.compartiendo || Paneles.grabando !== null
                    implicitWidth: visible ? 40 : 0
                    icono: "󰄘"; texto: "Compartiendo o grabando pantalla"
                    activo: true
                    tono: Tema.rojo
                }
            }
            Component {
                id: cGraficas
                Row {
                    spacing: 4
                    Grafica { series: [rec.ram, rec.swap]; tonos: [Tema.lima, Tema.naranja]; implicitWidth: 48; implicitHeight: 22 }
                    Grafica { series: [rec.cpu, rec.gpu]; tonos: [Tema.azul, Tema.rosa]; implicitWidth: 48; implicitHeight: 22 }
                }
            }
            Component {
                id: cAvisosFijo
                BotonBarra {
                    visible: avs.sinVer > 0
                    implicitWidth: visible ? 40 : 0
                    icono: "󰂞"; texto: "Notificaciones"; tono: Tema.rosa
                    cuenta: avs.sinVer
                    activo: true
                }
            }
            Component { id: cRelojFijo; Reloj { conFecha: false; doceHoras: barra.doceHoras; segundos: barra.conSegundos } }
            PanelWindow {
                screen: pantalla.modelData
                visible: pantalla.nombre === barra.dondeFija && !pantalla.mostrar && entra.valor < 0.01 && fijas.width > 0
                anchors { top: true; right: true }
                margins { top: 6; right: 8 }
                implicitWidth: fijas.width + 20
                implicitHeight: 48
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.namespace: "escritorio-barra-fijos"
                Forma {
                    anchors.fill: parent
                    inclinacion: 0
                    sombra: true
                    color: Tema.alfa(Tema.fondoAlto, 0.92)
                }
                Row {
                    id: fijas
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    Repeater {
                        model: barra.fijos
                        Loader {
                            required property string modelData
                            anchors.verticalCenter: parent?.verticalCenter
                            sourceComponent: ({ compartiendo: cCompartiendo, graficas: cGraficas,
                                                avisos: cAvisosFijo, reloj: cRelojFijo })[modelData] ?? null
                        }
                    }
                }
            }

            // ---- las ventanitas
            Component { id: cInternet; Internet { con: cnx; wifi: wf; onCerrar: pantalla.esconder() } }
            Component { id: cBluetooth; Dispositivos {} }
            Component { id: cAudio; Reproduciendo { reproductores: barra.reproductores; reproductor: barra.reproductor; onElegir: d => barra.elegido = d } }
            Component { id: cMicrofono; Microfono { uso: barra.enUso } }
            Component { id: cTelefono; PanelTelefono { tel: barra.telefono; onCerrar: pantalla.esconder() } }
            Component { id: cEnergia; Energia {} }
            Component { id: cUsb; Memorias { con: cnx } }
            Component { id: cAvisos; Notificaciones { avisos: avs; act: nuevas; compartiendo: wm.compartiendo; onCerrar: { pantalla.ir(""); if (!pantalla.encima) pantalla.llamada = false; } } }

            LazyLoader {
                id: normal
                readonly property var suyas: ["telefono", "microfono", "audio", "usb", "energia"]
                // No llamarla `dentro`: hay un Item con ese id, QML toma el Item y nunca se cerraba.
                readonly property bool abierta: suyas.includes(pantalla.abierto)
                active: abierta || suyas.includes(pantalla.saliendo)
                TableroHoja {
                    screen: pantalla.modelData
                    ancla: pantalla.ancla
                    arriba: pantalla.alto
                    contenido: ({ telefono: cTelefono, microfono: cMicrofono, audio: cAudio, usb: cUsb, energia: cEnergia })[normal.abierta ? pantalla.abierto : pantalla.saliendo] ?? null
                    saliendo: !normal.abierta
                    onCerrar: pantalla.ir("")
                }
            }
            // La canasta: privada. Al sacar algo se quita de en medio, pero sigue viva hasta soltarlo: es el origen del arrastre.
            property bool sacando: false
            Connections {
                target: canasta
                function onArrastraChanged() {
                    pantalla.sacando = canasta.arrastra && pantalla.abierto === "canasta";
                    // El portapapeles abierto taparia la otra app.
                    if (pantalla.sacando) { pantalla.ir(""); if (pantalla.conMenu) Paneles.activo = ""; pantalla.llamada = false; }
                }
            }
            LazyLoader {
                id: cesta
                active: pantalla.abierto === "canasta" || pantalla.saliendo === "canasta" || pantalla.sacando
                Tablero { onCerrar: pantalla.ir(""); screen: pantalla.modelData; ancla: pantalla.ancla; arriba: pantalla.alto; sinTeclado: pantalla.conMenu; contenido: cCanasta; saliendo: pantalla.abierto !== "canasta" }
            }
            Component { id: cCanasta; Guardado { canasta: barra.cesto; niri: wm; tel: barra.telefono; onCerrar: pantalla.esconder() } }
            // Internet y Bluetooth: privadas salvo que se pida en los ajustes. Con el QR siempre: lleva la contrasena.
            readonly property var deRed: ["internet", "bluetooth"]
            readonly property bool redAbierta: deRed.includes(abierto)
            readonly property bool redViva: redAbierta || deRed.includes(saliendo)
            readonly property var redContenido: (redAbierta ? abierto : saliendo) === "bluetooth" ? cBluetooth : cInternet
            LazyLoader {
                id: internetPriv
                active: pantalla.redViva && barra.internetPrivada
                Tablero { onCerrar: pantalla.ir(""); screen: pantalla.modelData; ancla: pantalla.ancla; arriba: pantalla.alto; contenido: pantalla.redContenido; saliendo: !pantalla.redAbierta }
            }
            LazyLoader {
                id: internetPub
                active: pantalla.redViva && !barra.internetPrivada
                TableroHoja { onCerrar: pantalla.ir(""); screen: pantalla.modelData; ancla: pantalla.ancla; arriba: pantalla.alto; contenido: pantalla.redContenido; saliendo: !pantalla.redAbierta }
            }
            readonly property bool conInternet: abierto === "internet" || saliendo === "internet"
            onConInternetChanged: barra.hayInternetAbierto = conInternet
            LazyLoader {
                id: avisosPriv
                active: (pantalla.abierto === "avisos" || pantalla.saliendo === "avisos") && avs.privado
                Tablero { onCerrar: pantalla.ir(""); screen: pantalla.modelData; ancla: pantalla.ancla; arriba: pantalla.alto; contenido: cAvisos; saliendo: pantalla.abierto !== "avisos" }
            }
            LazyLoader {
                id: avisosPub
                active: (pantalla.abierto === "avisos" || pantalla.saliendo === "avisos") && !avs.privado
                TableroHoja { onCerrar: pantalla.ir(""); screen: pantalla.modelData; ancla: pantalla.ancla; arriba: pantalla.alto; contenido: cAvisos; saliendo: pantalla.abierto !== "avisos" }
            }
        }
    }
}
