import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.nucleo

// Una notificacion, como las de osu!: a la izquierda un cuadro oscuro con el icono de la app; en medio el
//   titulo, la app y la hora, el texto, la imagen y los botones; a la derecha la franja que la borra, con un
//   anillo que es el tiempo que le queda. Plegada deja solo el titulo.
//   Mide en unidades de osu!: quien la muestra la agranda (Tablero y Globos).
// Clic: la despliega para leerla completa, y otro la pliega; en la esquina, que ya sale desplegada, abre Detalles.
// La flecha que sale del cuadro: ir a la app (la accion principal y su ventana al frente).
// Abajo, siempre a la vista (son parte de su alto fijo), los botones: Responder (si la app deja), los
//   que mande la app, Detalles, Silenciar (esa app ya no sale en pantalla; queda en el panel),
//   Ocultar y Borrar. Si no caben, la fila se recorre con la rueda.
// Clic derecho: Detalles.
// Clic de en medio: borrar.
// Detalles: un panel lateral que entra desde la orilla derecha, de alto completo y orilla izquierda
//   inclinada: cabecera del color de la app (icono, app, fecha y titulo; la imagen de fondo), en medio el
//   texto completo y la imagen, y abajo, fijos, el campo para responder y los botones.
// Cada app tiene su color; las urgentes van en rojo y no se van solas.
Item {
    id: tarjeta

    property var aviso: null
    property bool flotante: false       // en la esquina de la pantalla (con sombra)
    // Plegada: solo el titulo. Es como aparece; despues la cambia el usuario y se avisa con `alternada`.
    property bool plegada: false
    signal alternada(bool plegada)
    signal cerrar                       // borrar
    signal ocultar                      // se quita de la pantalla, pero queda en el panel
    signal silenciar(string app)        // que esa app ya no salga en pantalla

    // ---- datos
    readonly property string app: (aviso?.appName || "Sistema").replace(/ \(deleted\)$/, "")
    readonly property bool urgente: aviso?.urgency === NotificationUrgency.Critical
    readonly property var acciones: (aviso?.actions ?? []).filter(a => a.identifier !== "default")
    readonly property var principal: (aviso?.actions ?? []).find(a => a.identifier === "default") ?? null
    readonly property bool puedeResponder: aviso?.hasInlineReply ?? false
    // Un color por app, siempre el mismo; rojo si es urgente.
    readonly property color tono: {
        if (urgente) return Tema.rojo;
        const t = [Tema.azul, Tema.morado, Tema.lima, Tema.naranja, Tema.amarillo, Tema.rosa];
        let h = 0;
        for (const c of app.toLowerCase()) h = (h * 31 + c.charCodeAt(0)) >>> 0;
        return t[h % t.length];
    }
    // Algunas apps mandan la foto como "icono" (niri manda asi la captura de pantalla): si el icono
    // es un archivo de imagen, es la imagen de la notificacion.
    readonly property string iconoArchivo: {
        const i = aviso?.appIcon || "";
        const ruta = i.startsWith("file://") ? i : i.startsWith("/") ? "file://" + i : "";
        return /\.(png|jpe?g|webp|gif|bmp)$/i.test(ruta) ? ruta : "";
    }
    // Lo que llega como foto puede ser el nombre de un icono (notify-send -i) o una ruta; Quickshell los da
    // como "image://icon/...". Una ruta es foto, salvo que salga de las carpetas de iconos.
    readonly property string deIcono: (aviso?.image || "").startsWith("image://icon/") ? aviso.image.slice(13) : ""
    readonly property bool esFoto: deIcono.startsWith("/") && !/\/(icons|pixmaps)\//.test(deIcono)
    readonly property string imagen: esFoto ? "file://" + deIcono : deIcono !== "" ? iconoArchivo : aviso?.image || iconoArchivo
    readonly property bool conImagen: imagen !== ""
    readonly property string icono: {
        const i = iconoArchivo !== "" ? "" : (aviso?.appIcon || "");
        if (i === "" && deIcono !== "" && !esFoto) return aviso.image;
        return i === "" ? "" : i.startsWith("/") ? "file://" + i : i.startsWith("file:") ? i : Quickshell.iconPath(i, true);
    }

    // ---- acciones
    // Abrir: la accion principal de la app (si la tiene) y su ventana al frente en niri.
    function abrir() {
        if (principal) principal.invoke();
        const quien = (aviso?.desktopEntry || app).toLowerCase();
        Quickshell.execDetached(["sh", "-c",
            'id=$(niri msg -j windows | jq -r --arg a "$1" \'[.[] | select((.app_id // "") | ascii_downcase | contains($a))][0].id // empty\'); [ -n "$id" ] && niri msg action focus-window --id "$id"',
            "sh", quien]);
        irse("ocultar");
    }
    function alternar() { plegada = !plegada; alternada(plegada); }
    function detallar() { respondiendo = false; ventana.modo = "detalle"; ventana.active = true; }
    function copiar() {
        Quickshell.execDetached(["wl-copy", "--", [aviso?.summary, aviso?.body].filter(x => x).join("\n")]);
    }

    // ---- estado
    property bool respondiendo: false   // escribiendo en la tarjeta (Globos le da el teclado)
    property real recibida: 0           // ms (Date.now) en que llego; lo pone quien la muestra
    // Ocupada: no debe irse sola (Globos la retiene).
    readonly property bool ocupada: encima.hovered || respondiendo || ventana.active

    // Tiempo en pantalla (ms; 0 = sin limite, como en el panel).
    property int duracion: 0
    readonly property bool conTiempo: duracion > 0 && !urgente
    property real queda: 1
    NumberAnimation { id: cuenta; target: tarjeta; property: "queda"; to: 0; onFinished: tarjeta.irse("ocultar") }
    NumberAnimation { id: llena; target: tarjeta; property: "queda"; to: 1; duration: Movimiento.ms(300); easing.type: Easing.OutCubic }
    function contar() {
        if (!conTiempo) return;
        llena.stop();
        queda = 1;
        cuenta.duration = duracion;
        cuenta.restart();
    }
    Component.onCompleted: contar()
    onOcupadaChanged: if (ocupada) { cuenta.stop(); llena.restart(); } else contar()

    // La hora, que se actualiza sola: "ahora", "5 min", "14:32".
    property real reloj: Date.now()
    Timer { running: tarjeta.recibida > 0; interval: 30000; repeat: true; onTriggered: tarjeta.reloj = Date.now() }
    function corta(ms) {
        if (!ms) return "";
        const m = Math.round((reloj - ms) / 60000);
        return m < 1 ? "ahora" : m < 60 ? m + " min" : new Date(ms).toLocaleTimeString(Qt.locale(), "HH:mm");
    }

    // ---- movimiento
    HoverHandler { id: encima }
    Resorte { id: sobre; meta: encima.hovered ? 1 : 0; tipo: "suave" }
    // Llegada: se desliza desde la derecha y aparece. Salida: se desvanece hacia su lado.
    Resorte { id: llega; meta: 1; inicio: 0; respuesta: 0.3; freno: 0.85 }
    Resorte { id: va; meta: 0; tipo: "suave" }
    property string yendo: ""
    function irse(como) {
        // En el panel ya esta guardada: ocultar no la quita de ahi.
        if (yendo !== "" || (como === "ocultar" && !flotante)) return;
        yendo = como;
        va.meta = 1;
        // El espacio entre filas lo cierra la de abajo: un layout no deja que la que se va mida menos de 0.
        sigue = null;
        for (const c of parent?.children ?? [])
            if (c !== tarjeta && c.visible && c.subir !== undefined && c.y > y && (!sigue || c.y < sigue.y)) sigue = c;
        if (sigue) sigue.subir = Qt.binding(() => tarjeta.cierra);
        seVa.restart();
    }
    // Primero se desvanece y luego cierra su hueco: las de abajo suben deslizandose. Avisa al final.
    property real cierra: 0
    property real subir: 0              // 0..1: cuanto cerro su hueco la de arriba
    property Item sigue: null
    Layout.topMargin: -(parent?.spacing ?? 0) * subir
    SequentialAnimation {
        id: seVa
        PauseAnimation { duration: Movimiento.ms(90) }
        NumberAnimation { target: tarjeta; property: "cierra"; to: 1; duration: Movimiento.ms(260); easing.type: Easing.InOutCubic }
        ScriptAction { script: { if (tarjeta.sigue) tarjeta.sigue.subir = 0; tarjeta.yendo === "ocultar" ? tarjeta.ocultar() : tarjeta.cerrar(); } }
    }
    // Se va junto con otras (su app entera, o todas): solo se desvanece; quien la muestra la borra.
    function despedir(ms) {
        if (yendo !== "") return;
        yendo = "grupo";
        tarda.interval = Math.max(1, ms);
        tarda.start();
    }
    Timer { id: tarda; onTriggered: va.meta = 1 }

    readonly property real k: Tema.inclinacion
    readonly property real corrida: (flotante ? 320 : 60) * (1 - llega.valor) + 40 * va.valor
    property bool conApp: true          // decir de que app es (en el panel ya lo dice su rubro)
    transform: Translate { x: tarjeta.corrida }
    opacity: Math.min(1, llega.valor * 1.4) * (1 - va.valor)

    implicitWidth: 280
    implicitHeight: hoja.height * (1 - cierra)

    // No es un ClippingRectangle: ese pasa todo por una imagen y las letras se ven borrosas con escala 1.2.
    // Las esquinas las redondea cada franja.
    Rectangle {
        id: hoja
        clip: true
        width: parent.width
        // Plegar o crecer la alarga hacia abajo.
        height: alto.valor
        Resorte { id: alto; meta: Math.max(tarjeta.plegada ? 44 : 60, cuerpo.implicitHeight + 16); tipo: "suave"; freno: 1 }
        radius: 6
        color: encima.hovered ? Tema.superficie2 : Tema.superficie
        Behavior on color { Tinte {} }

        // Clic en la tarjeta (donde no hay botones): desplegar; derecho: detalles; de en medio: borrar.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: e => {
                if (e.button === Qt.RightButton) tarjeta.detallar();
                else if (e.button === Qt.MiddleButton) tarjeta.irse("cerrar");
                else if (tarjeta.flotante && !tarjeta.plegada) tarjeta.detallar();
                else tarjeta.alternar();
            }
        }

        Rectangle {
            width: 40
            height: parent.height
            topLeftRadius: hoja.radius
            bottomLeftRadius: hoja.radius
            color: Tema.fondo
            IconImage {
                anchors.centerIn: parent
                implicitSize: 22
                source: tarjeta.icono
                visible: source != ""
            }
            Icono {
                anchors.centerIn: parent
                visible: tarjeta.icono === ""
                text: tarjeta.urgente ? "󰀦" : "󰂚"
                tono: tarjeta.tono
            }
        }

        // La franja de borrar (CloseButton: 28 de ancho); el anillo es el tiempo que le queda.
        Rectangle {
            id: borrar
            readonly property real inclinacion: 0
            anchors.right: parent.right
            width: 28
            height: parent.height
            topRightRadius: hoja.radius
            bottomRightRadius: hoja.radius
            color: Qt.rgba(0, 0, 0, quitar.containsMouse ? 0.15 : 0)
            Behavior on color { Tinte {} }
            BotonChico {
                anchors.centerIn: parent
                scale: 0.85
                enabled: false
                activeFocusOnTab: false
                icono: "󰅖"
                anillo: tarjeta.conTiempo ? tarjeta.queda : -1
                tonoAnillo: tarjeta.tono
            }
            Suena { target: quitar }
            MouseArea { id: quitar; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tarjeta.irse("cerrar") }
            Globo { visible: quitar.containsMouse; texto: "Borrar" }
            activeFocusOnTab: true
            Keys.onPressed: e => Tema.tecla(e, borrar, () => tarjeta.irse("cerrar"))
            Enfoque {}
        }

        ColumnLayout {
            id: cuerpo
            x: 50
            y: tarjeta.plegada ? (hoja.height - implicitHeight) / 2 : 8
            width: parent.width - 50 - 32
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                Letra {
                    Layout.fillWidth: true
                    text: tarjeta.aviso?.summary || tarjeta.app
                    osu: 15
                    peso: Font.Bold
                    wrapMode: tarjeta.plegada ? Text.NoWrap : Text.Wrap
                    maximumLineCount: tarjeta.plegada ? 1 : 2
                    elide: Text.ElideRight
                }
                Letra { visible: tarjeta.recibida > 0; text: tarjeta.corta(tarjeta.recibida); osu: 12; peso: Font.Medium; tono: Tema.textoTenue }
                BotonChico {
                    implicitWidth: 20; implicitHeight: 20
                    icono: "󰏌"
                    ayuda: "Ir a " + tarjeta.app
                    onPulsado: tarjeta.abrir()
                }
            }
            Letra {
                visible: tarjeta.conApp && !tarjeta.plegada
                text: tarjeta.app
                osu: 12
                peso: Font.Bold
                tono: tarjeta.tono
            }
            Letra {
                Layout.fillWidth: true
                visible: text !== "" && !tarjeta.plegada
                text: tarjeta.aviso?.body ?? ""
                textFormat: Text.PlainText      // lo escribe cualquier app (o un codigo QR): que se vea tal cual
                osu: 14
                peso: Font.Medium
                tono: Tema.contenido
                wrapMode: Text.Wrap
                maximumLineCount: tarjeta.flotante ? 4 : 16
                elide: Text.ElideRight
            }
            // La imagen, recortada; clic: a pantalla completa.
            ClippingRectangle {
                visible: tarjeta.conImagen && !tarjeta.plegada
                Layout.fillWidth: true
                Layout.preferredHeight: 84
                Layout.topMargin: 2
                radius: 5
                color: Tema.fondo
                Image {
                    anchors.fill: parent
                    source: tarjeta.conImagen ? tarjeta.imagen : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 600
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { ventana.modo = "imagen"; ventana.active = true; }
                }
            }
            // Los botones. Responder cambia la fila por el campo.
            Item {
                visible: !tarjeta.plegada
                Layout.fillWidth: true
                Layout.topMargin: 2
                implicitHeight: 24
                Flickable {
                    id: filaBotones
                    anchors.fill: parent
                    visible: !tarjeta.respondiendo
                    contentWidth: botones.implicitWidth
                    flickableDirection: Flickable.HorizontalFlick
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    WheelHandler {
                        enabled: filaBotones.contentWidth > filaBotones.width
                        onWheel: e => filaBotones.contentX = Math.max(0, Math.min(filaBotones.contentWidth - filaBotones.width,
                                         filaBotones.contentX - (e.angleDelta.y || e.angleDelta.x) / 2))
                    }
                    Row {
                        id: botones
                        spacing: 3
                        AccionTarjeta { visible: tarjeta.puedeResponder; texto: "Responder"; fuerte: true; tono: tarjeta.tono
                                 onPulsado: { tarjeta.respondiendo = true; respuesta.enfocar(); } }
                        Repeater {
                            model: tarjeta.acciones
                            AccionTarjeta {
                                required property var modelData
                                texto: modelData.text
                                fuerte: true
                                tono: tarjeta.tono
                                onPulsado: { modelData.invoke(); tarjeta.irse("ocultar"); }
                            }
                        }
                        AccionTarjeta { texto: "Detalles"; onPulsado: tarjeta.detallar() }
                        AccionTarjeta { texto: "Silenciar"; onPulsado: { tarjeta.silenciar(tarjeta.app); tarjeta.irse("ocultar"); } }
                        AccionTarjeta { visible: tarjeta.flotante; texto: "Ocultar"; onPulsado: tarjeta.irse("ocultar") }
                    }
                }
                RowLayout {
                    anchors.fill: parent
                    visible: tarjeta.respondiendo
                    spacing: 3
                    CampoClave {
                        id: respuesta
                        Layout.fillWidth: true
                        Layout.preferredHeight: 24
                        inclinacion: 0
                        letra: 12
                        secreto: false
                        pista: tarjeta.aviso?.inlineReplyPlaceholder || "Escribe tu respuesta"
                        onAceptado: {
                            if (texto.trim() === "") return;
                            tarjeta.aviso.sendInlineReply(texto);
                            texto = "";
                            tarjeta.respondiendo = false;
                        }
                        Keys.onEscapePressed: { texto = ""; tarjeta.respondiendo = false; }
                    }
                    AccionTarjeta { icono: "󰒊"; fuerte: true; tono: tarjeta.tono; onPulsado: respuesta.aceptado() }
                    AccionTarjeta { icono: "󰅖"; onPulsado: { respuesta.texto = ""; tarjeta.respondiendo = false; } }
                }
            }
        }

        // Recien llegada: un destello blanco que se apaga.
        Rectangle {
            anchors.fill: parent
            radius: hoja.radius
            color: "#ffffff"
            opacity: 0
            NumberAnimation on opacity { running: tarjeta.flotante; from: 0.8; to: 0; duration: Movimiento.ms(2000); easing.type: Easing.OutQuart }
        }
    }

    // ---- ventana: los detalles, o la imagen a pantalla completa (oculta de lo que se graba o
    // comparte). Esc o clic afuera la cierra.
    LazyLoader {
        id: ventana
        active: false
        // Que la ventanita de donde salio (p. ej. la de la barra) no se cierre mientras esta abierta.
        property bool contada: false
        onActiveChanged: {
            if (active === contada) return;
            contada = active;
            Paneles.encimaDeTodo += active ? 1 : -1;
        }
        Component.onDestruction: if (contada) Paneles.encimaDeTodo--
        property string modo: "detalle"        // "detalle" | "imagen"
        PanelWindow {
            id: capa
            screen: tarjeta.QsWindow.window?.screen ?? null
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "escritorio-visor-privado"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            Resorte { id: abre; inicio: 0; meta: 1; tipo: "suave" }
            property bool desdeDetalle: false
            function atras() {
                if (ventana.modo === "imagen" && desdeDetalle) ventana.modo = "detalle";
                else ventana.active = false;
            }
            Rectangle { anchors.fill: parent; color: Tema.velar(0.82, "notificaciones.sombra"); opacity: abre.valor }
            MouseArea { anchors.fill: parent; onClicked: capa.atras() }
            Item {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: capa.atras()
            }

            // La imagen sola, grande.
            Image {
                visible: ventana.modo === "imagen"
                anchors.centerIn: parent
                width: parent.width * 0.9
                height: parent.height * 0.9
                source: tarjeta.imagen
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                mipmap: true
                opacity: abre.valor
                scale: 0.94 + 0.06 * abre.valor
            }

            // ---- los detalles: un panel lateral que entra desde la orilla derecha, de alto completo.
            // Su orilla izquierda es una sola diagonal (fondo, cabecera y pie la siguen exacta); cada
            // fila de contenido arranca sobre esa diagonal.
            Item {
                id: detalle
                visible: ventana.modo === "detalle"
                readonly property bool angosta: capa.width < 1000
                readonly property real sesgo: Math.min(tarjeta.k * capa.height, capa.width * 0.16)
                readonly property real ancho: angosta ? capa.width - 24 - sesgo : Math.min(580, capa.width * 0.42)
                readonly property real altoCabecera: capa.height < 700 ? 150 : 196
                width: ancho + sesgo
                height: capa.height
                x: capa.width - width + (width + 40) * (1 - abre.valor)
                // x de la orilla izquierda a la altura y; y lo que llega el contenido por la derecha.
                function orilla(y) { return detalle.sesgo * (1 - y / height); }
                readonly property real derecha: width - 30
                MouseArea { anchors.fill: parent }       // que el clic adentro no cierre

                // Fondo, con sombra.
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#000000"; shadowOpacity: 0.6; shadowBlur: 1; shadowHorizontalOffset: -6 }
                    ShapePath {
                        strokeWidth: -1
                        fillColor: Tema.fondoGrupo
                        startX: detalle.sesgo; startY: 0
                        PathLine { x: detalle.width; y: 0 }
                        PathLine { x: detalle.width; y: detalle.height }
                        PathLine { x: 0; y: detalle.height }
                        PathLine { x: detalle.sesgo; y: 0 }
                    }
                }

                // ---- cabecera: color de la app (y la imagen, si trae), recortada a la diagonal
                Item {
                    id: fondoCabecera
                    width: detalle.width
                    height: detalle.altoCabecera
                    visible: false
                    layer.enabled: true
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: Qt.darker(tarjeta.tono, 1.6) }
                            GradientStop { position: 1; color: Qt.darker(tarjeta.tono, 2.6) }
                        }
                    }
                    Triangulos { anchors.fill: parent; semilla: tarjeta.app; tono: Tema.alfa(tarjeta.tono, 0.22); mover: true; cantidad: 10 }
                    Image {
                        anchors.fill: parent
                        visible: tarjeta.conImagen
                        source: tarjeta.conImagen ? tarjeta.imagen : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 900
                        opacity: 0.35
                    }
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0.35; color: "transparent" }
                            GradientStop { position: 1; color: Tema.alfa("#000000", 0.45) }
                        }
                    }
                }
                Shape {
                    id: mascaraCabecera
                    width: detalle.width
                    height: detalle.altoCabecera
                    visible: false
                    layer.enabled: true
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeWidth: -1
                        fillColor: "white"
                        startX: detalle.sesgo; startY: 0
                        PathLine { x: detalle.width; y: 0 }
                        PathLine { x: detalle.width; y: detalle.altoCabecera }
                        PathLine { x: detalle.orilla(detalle.altoCabecera); y: detalle.altoCabecera }
                        PathLine { x: detalle.sesgo; y: 0 }
                    }
                }
                MultiEffect {
                    width: detalle.width
                    height: detalle.altoCabecera
                    source: fondoCabecera
                    maskEnabled: true
                    maskSource: mascaraCabecera
                }
                // Raya de color en la base de la cabecera.
                Shape {
                    width: detalle.width
                    height: detalle.altoCabecera + 3
                    ShapePath {
                        strokeWidth: -1
                        fillColor: tarjeta.tono
                        startX: detalle.orilla(detalle.altoCabecera); startY: detalle.altoCabecera
                        PathLine { x: detalle.width; y: detalle.altoCabecera }
                        PathLine { x: detalle.width; y: detalle.altoCabecera + 3 }
                        PathLine { x: detalle.orilla(detalle.altoCabecera + 3); y: detalle.altoCabecera + 3 }
                    }
                }

                BotonChico {
                    x: detalle.width - width - 18
                    y: 18
                    icono: "󰅖"
                    ayuda: "Cerrar (Esc)"
                    onPulsado: ventana.active = false
                }
                // La app y la hora, arriba.
                Row {
                    x: detalle.orilla(y + height / 2) + 28
                    y: 22
                    spacing: 10
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: filaApp.implicitWidth + 18
                        height: 24
                        radius: 12
                        color: tarjeta.tono
                        Row {
                            id: filaApp
                            anchors.centerIn: parent
                            spacing: 6
                            IconImage { anchors.verticalCenter: parent.verticalCenter; implicitSize: 14; source: tarjeta.icono; visible: source != "" }
                            Texto {
                                anchors.verticalCenter: parent.verticalCenter
                                text: tarjeta.app.toUpperCase()
                                tipo: "mini"
                                font.weight: Font.Black
                                font.letterSpacing: 1.2
                                tono: Tema.textoSobreColor
                            }
                        }
                    }
                    Texto {
                        anchors.verticalCenter: parent.verticalCenter
                        text: tarjeta.recibida ? new Date(tarjeta.recibida).toLocaleString(Qt.locale("es_MX"), "dddd d 'de' MMMM · HH:mm") : ""
                        tipo: "detalle"
                        tono: Tema.alfa("#ffffff", 0.75)
                    }
                    Texto {
                        visible: tarjeta.urgente
                        anchors.verticalCenter: parent.verticalCenter
                        text: "URGENTE"
                        tipo: "mini"
                        font.weight: Font.Black
                        tono: Tema.rojo
                    }
                }
                // El titulo, abajo de la cabecera.
                Texto {
                    id: tituloDetalle
                    x: detalle.orilla(y + height / 2) + 28
                    y: detalle.altoCabecera - height - 18
                    width: detalle.derecha - x - (avatarDetalle.visible ? avatarDetalle.width + 16 : 0)
                    text: tarjeta.aviso?.summary || tarjeta.app
                    font.pixelSize: capa.width < 700 ? 22 : 28
                    font.weight: Font.Black
                    tono: "#ffffff"
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    lineHeight: 1.05
                }
                // El icono grande, montado sobre la orilla de la cabecera.
                Rectangle {
                    id: avatarDetalle
                    visible: tarjeta.icono !== ""
                    width: 76; height: 76
                    radius: 18
                    x: detalle.derecha - width
                    y: detalle.altoCabecera - height / 2
                    color: Tema.fondoAlto
                    border.width: 3
                    border.color: Tema.fondoGrupo
                    IconImage { anchors.centerIn: parent; implicitSize: 48; source: tarjeta.icono }
                }

                // ---- en medio: el texto y la imagen (se recorren)
                Flickable {
                    id: vistaDetalle
                    y: detalle.altoCabecera + (avatarDetalle.visible ? 46 : 24)
                    width: detalle.width
                    height: pieDetalle.y - y - 12
                    contentHeight: medioDetalle.implicitHeight + 12
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: medioDetalle
                        width: vistaDetalle.width
                        spacing: 18
                        Texto {
                            x: detalle.orilla(vistaDetalle.y + y + 16) + 28
                            width: detalle.derecha - x
                            text: (tarjeta.aviso?.body ?? "") !== "" ? tarjeta.aviso.body : "Sin más texto."
                            font.pixelSize: 16
                            lineHeight: 1.35
                            tono: (tarjeta.aviso?.body ?? "") !== "" ? Tema.texto : Tema.textoTenue
                            wrapMode: Text.Wrap
                            textFormat: Text.PlainText
                        }
                        // La imagen entera de ancho; si es muy alta se recorta. Clic: a pantalla completa.
                        Item {
                            visible: tarjeta.conImagen
                            x: detalle.orilla(vistaDetalle.y + y + 120) + 28
                            width: detalle.derecha - x
                            height: Math.min(340, width * (fotoDetalle.implicitWidth > 0 ? fotoDetalle.implicitHeight / fotoDetalle.implicitWidth : 0.56))
                            ClippingRectangle {
                                anchors.fill: parent
                                radius: Tema.radio
                                color: Tema.fondoAlto
                                Image {
                                    id: fotoDetalle
                                    anchors.fill: parent
                                    source: tarjeta.conImagen ? tarjeta.imagen : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    mipmap: true
                                }
                            }
                            Rectangle {
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 10
                                width: 30; height: 30; radius: 15
                                color: Tema.alfa("#000000", ampliar.containsMouse ? 0.75 : 0.5)
                                Icono { anchors.centerIn: parent; text: "󰊓"; tam: "chico"; tono: "#ffffff" }
                            }
                            Suena { target: ampliar }
                            MouseArea {
                                id: ampliar
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { capa.desdeDetalle = true; ventana.modo = "imagen"; }
                            }
                        }
                    }
                }

                // ---- abajo, fijo: una franja mas oscura con responder y los botones
                Shape {
                    width: detalle.width
                    height: detalle.height
                    ShapePath {
                        strokeWidth: -1
                        fillColor: Tema.alfa("#000000", 0.18)
                        startX: detalle.orilla(pieDetalle.y - 20); startY: pieDetalle.y - 20
                        PathLine { x: detalle.width; y: pieDetalle.y - 20 }
                        PathLine { x: detalle.width; y: detalle.height }
                        PathLine { x: 0; y: detalle.height }
                    }
                }
                Column {
                    id: pieDetalle
                    y: detalle.height - height - (detalle.angosta ? 48 : 30)   // que no tape el aviso de Esc
                    width: detalle.width
                    spacing: 12
                    RowLayout {
                        visible: tarjeta.puedeResponder
                        x: detalle.orilla(pieDetalle.y + y + height / 2) + 28
                        width: detalle.derecha - x
                        spacing: 8
                        CampoClave {
                            id: respuestaDetalle
                            Layout.fillWidth: true
                            secreto: false
                            pista: tarjeta.aviso?.inlineReplyPlaceholder || "Escribe tu respuesta"
                            onAceptado: {
                                if (texto.trim() === "") return;
                                tarjeta.aviso.sendInlineReply(texto);
                                texto = "";
                                ventana.active = false;
                            }
                        }
                        AccionNota { icono: "󰒊"; fuerte: true; tono: tarjeta.tono; implicitHeight: 40; implicitWidth: 48; onPulsado: respuestaDetalle.aceptado() }
                    }
                    // Lo principal: abrir y lo que mande la app, anchos y del color de la app.
                    Flow {
                        x: detalle.orilla(pieDetalle.y + y + height / 2) + 28
                        width: detalle.derecha - x
                        spacing: 8
                        AccionNota { texto: tarjeta.principal?.text && tarjeta.principal.text !== "Activate" ? tarjeta.principal.text : "Abrir"
                                     icono: "󰏌"; fuerte: true; tono: tarjeta.tono; implicitHeight: 40
                                     implicitWidth: Math.max(130, implicitWidth)
                                     onPulsado: { ventana.active = false; tarjeta.abrir(); } }
                        Repeater {
                            model: tarjeta.acciones
                            AccionNota {
                                required property var modelData
                                texto: modelData.text
                                fuerte: true
                                tono: tarjeta.tono
                                implicitHeight: 40
                                onPulsado: { modelData.invoke(); ventana.active = false; tarjeta.irse("ocultar"); }
                            }
                        }
                    }
                    // Lo demas, parejo en una fila.
                    RowLayout {
                        x: detalle.orilla(pieDetalle.y + y + height / 2) + 28
                        width: detalle.derecha - x
                        spacing: 8
                        AccionNota { Layout.fillWidth: true; texto: "Copiar"; icono: "󰆏"; implicitHeight: 34; onPulsado: tarjeta.copiar() }
                        AccionNota { Layout.fillWidth: true; texto: "Silenciar"; icono: "󰂛"; implicitHeight: 34
                                     onPulsado: { ventana.active = false; tarjeta.silenciar(tarjeta.app); tarjeta.irse("ocultar"); } }
                        AccionNota { Layout.fillWidth: true; visible: tarjeta.flotante; texto: "Ocultar"; icono: "󰘕"; implicitHeight: 34
                                     onPulsado: { ventana.active = false; tarjeta.irse("ocultar"); } }
                        AccionNota { Layout.fillWidth: true; texto: "Borrar"; icono: "󰆴"; tono: Tema.rojo; fuerte: true; implicitHeight: 34
                                     onPulsado: { ventana.active = false; tarjeta.irse("cerrar"); } }
                    }
                }
            }
            Texto {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.margins: 22
                text: "Esc o clic afuera para cerrar"
                tipo: "detalle"
                opacity: abre.valor
            }
        }
    }
}
