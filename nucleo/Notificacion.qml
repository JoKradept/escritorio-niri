import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.nucleo

// Una notificacion, como las de osu!: a la izquierda un cuadro oscuro con el icono de la app; en medio la app y la
//   hora, el titulo, el texto, la imagen y los botones; a la derecha la franja que la borra. En la esquina de la
//   pantalla (`flotante`) lleva abajo una linea que es el tiempo que le queda.
// Clic: va a la app (si no tiene a donde ir, abre Detalles); `alPulsar` lo cambia. Clic derecho o ⋯: Detalles.
// Clic de en medio: borrar. Responder y los botones que mande la app van siempre a la vista; lo demas
//   (copiar, silenciar esa app, ocultar), en Detalles.
// Detalles: un panel lateral de alto completo, desde la orilla derecha: la app y el titulo en grande, el texto
//   completo y la imagen; abajo, fijos, el campo para responder y los botones.
// Cada app tiene su color; las urgentes van en rojo y no se van solas.
Item {
    id: tarjeta

    readonly property Colores colores: Tema.barra      // ver Tema.coloresDe
    property var aviso: null
    property bool flotante: false       // en la esquina de la pantalla (con sombra)
    property int cuantas: 1             // las de su app, si va encima de un monton
    property var alPulsar: null         // en lugar de ir a la app
    signal abrio                        // se fue a la app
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
        const t = [Tema.barra.acento, Tema.barra.acento, Tema.lima, Tema.naranja, Tema.amarillo, Tema.rosa];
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
        abrio();
        irse("ocultar");
    }
    function pulsar() { if (principal || aviso?.desktopEntry) abrir(); else detallar(); }
    function detallar() { respondiendo = false; ventana.modo = "detalle"; ventana.active = true; }
    function copiar() {
        Quickshell.execDetached(["wl-copy", "--", [aviso?.summary, aviso?.body].filter(x => x).join("\n")]);
    }

    // ---- estado
    property bool respondiendo: false   // escribiendo en la tarjeta (Globos le da el teclado)
    property real recibida: 0           // ms (Date.now) en que llego; lo pone quien la muestra
    // Ocupada: no debe irse sola (Globos la retiene).
    readonly property bool ocupada: encima.hovered || arrastre.active || respondiendo || ventana.active

    // Tiempo en pantalla (ms; 0 = sin limite, como en el panel).
    property int duracion: 0
    readonly property bool conTiempo: duracion > 0 && !urgente
    property real queda: 1
    // Con Timer y no con una animacion: esa redibuja la ventana en cada refresco todo el rato que dura el aviso.
    Timer {
        id: cuenta
        property double antes: 0
        interval: 50
        repeat: true
        onTriggered: {
            const ahora = Date.now();
            tarjeta.queda = Math.max(0, tarjeta.queda - (ahora - antes) / tarjeta.duracion);
            antes = ahora;
            if (tarjeta.queda === 0) { stop(); tarjeta.irse("ocultar"); }
        }
    }
    function contar() {
        if (!conTiempo) return;
        cuenta.antes = Date.now();
        cuenta.restart();
    }
    Component.onCompleted: {
        if (entra) { llega = 0; vista = 0; entrada.start(); }
        contar()
    }
    // Ocupada, el tiempo se detiene; al soltarla sigue, con un minimo para que no se vaya en el acto.
    onOcupadaChanged: if (ocupada) cuenta.stop(); else { queda = Math.max(queda, 0.25); contar(); }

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
    // Como en osu! (Notification.cs). Llega desde la derecha con un destello; borrada sale volando a la
    // izquierda, gira y cae; ocultada sigue a la derecha; en el panel solo se desvanece.
    property bool entra: flotante       // en el panel, solo las que llegan con el abierto
    property real llega: 1              // 0..1
    property real vista: 1              // opacidad
    property real dx: 0
    property real dy: 0
    property point vel: Qt.point(0, 0)  // px por ms
    // Se decide una vez: en el panel, `entra` cambia despues y las que ya estaban no deben repetirla.
    // (Lo hace Component.onCompleted.)
    ParallelAnimation {
        id: entrada
        NumberAnimation { target: tarjeta; property: "llega"; to: 1; duration: Movimiento.ms(500); easing.type: Easing.OutQuint }
        NumberAnimation { target: tarjeta; property: "vista"; to: 1; duration: Movimiento.ms(200) }
    }
    // Arrastrarla: a la izquierda la borra, a la derecha la oculta; si no, regresa con rebote.
    DragHandler {
        id: arrastre
        enabled: tarjeta.flotante && tarjeta.yendo === ""
        target: null
        onActiveTranslationChanged: {
            if (!active) return;
            const t = activeTranslation, l = Math.hypot(t.x, t.y), f = l > 0 ? Math.pow(l, 0.8) / l : 0;
            const q = Math.min(1, -t.x * f / 200), e = q <= 0 ? 0 : q < 0.5 ? 8 * q * q * q * q : 1 - 8 * Math.pow(1 - q, 4);
            tarjeta.dx = t.x * f;
            tarjeta.dy = t.y * f * e;
        }
        onActiveChanged: {
            if (active) { regresa.stop(); return; }
            const v = centroid.velocity.x / 1000;
            if (tarjeta.dx < -100 || v < -0.3) { tarjeta.vel = Qt.point(v, 0); tarjeta.irse("cerrar"); }
            else if (tarjeta.dx > 30 || v > 0.3) tarjeta.irse("ocultar");
            else regresa.restart();
        }
    }
    ParallelAnimation {
        id: regresa
        NumberAnimation { target: tarjeta; properties: "dx,dy"; to: 0; duration: Movimiento.ms(800); easing.type: Easing.OutElastic }
    }
    FrameAnimation {
        id: vuela
        onTriggered: {
            const ms = frameTime * 1000;
            tarjeta.vel.y += ms * 0.005;
            tarjeta.dx += ms * tarjeta.vel.x;
            tarjeta.dy += ms * tarjeta.vel.y;
        }
    }

    property string yendo: ""
    function irse(como) {
        // En el panel ya esta guardada: ocultar no la quita de ahi.
        if (yendo !== "" || (como === "ocultar" && !flotante)) return;
        yendo = como;
        // El espacio entre filas lo cierra la de abajo: un layout no deja que la que se va mida menos de 0.
        sigue = null;
        for (const c of parent?.children ?? [])
            if (c !== tarjeta && c.visible && c.subir !== undefined && c.y > y && (!sigue || c.y < sigue.y)) sigue = c;
        if (sigue) sigue.subir = Qt.binding(() => tarjeta.cierra);
        const volando = flotante && como === "cerrar";
        if (volando) { vel = Qt.point(vel.x < -0.3 ? vel.x : -0.3 - 0.5 * Math.random(), 0); vuela.start(); }
        seVa.volando = volando;
        seVa.restart();
    }
    // Las de abajo suben a su lugar. Avisa al final.
    property real cierra: 0
    property real subir: 0              // 0..1: cuanto cerro su hueco la de arriba
    property Item sigue: null
    Layout.topMargin: -(parent?.spacing ?? 0) * subir
    SequentialAnimation {
        id: seVa
        property bool volando: false
        readonly property bool oculta: tarjeta.yendo === "ocultar"
        ParallelAnimation {
            NumberAnimation { target: tarjeta; property: "vista"; to: 0; duration: Movimiento.ms(tarjeta.flotante ? 600 : 100); easing.type: seVa.oculta ? Easing.OutQuint : Easing.InQuad }
            NumberAnimation { target: tarjeta; property: "llega"; to: seVa.oculta ? 1 - 400 / tarjeta.width : 1; duration: Movimiento.ms(seVa.oculta ? 600 : 1); easing.type: Easing.OutQuint }
            SequentialAnimation {
                PauseAnimation { duration: Movimiento.ms(seVa.volando ? 200 : tarjeta.flotante ? 0 : 100) }
                NumberAnimation { target: tarjeta; property: "cierra"; to: 1; duration: Movimiento.ms(seVa.volando ? 300 : 150); easing.type: Easing.OutQuart }
            }
        }
        ScriptAction { script: { vuela.stop(); if (tarjeta.sigue) tarjeta.sigue.subir = 0; tarjeta.yendo === "ocultar" ? tarjeta.ocultar() : tarjeta.cerrar(); } }
    }
    // Se va junto con otras (su app entera, o todas): solo se desvanece; quien la muestra la borra.
    function despedir(ms) {
        if (yendo !== "") return;
        yendo = "grupo";
        tarda.espera = ms;
        tarda.restart();
    }
    SequentialAnimation {
        id: tarda
        property int espera: 0
        PauseAnimation { duration: Math.max(1, tarda.espera) }
        NumberAnimation { target: tarjeta; property: "vista"; to: 0; duration: Movimiento.ms(100) }
    }

    transform: [
        Rotation { angle: Math.min(0, tarjeta.dx * 0.1) },
        Translate { x: tarjeta.width * (1 - tarjeta.llega) + tarjeta.dx; y: tarjeta.dy }
    ]
    opacity: vista

    implicitWidth: 360
    implicitHeight: hoja.height * (1 - cierra)

    // No es un ClippingRectangle: ese pasa todo por una imagen y las letras se ven borrosas con escala 1.2.
    // Las esquinas las redondea cada franja.
    Rectangle {
        id: hoja
        clip: true
        width: parent.width
        height: Math.max(60, cuerpo.implicitHeight + 20 + (tarjeta.conTiempo ? 3 : 0))
        Behavior on height { NumberAnimation { duration: Movimiento.ms(400); easing.type: Easing.OutQuint } }
        radius: 6
        color: encima.hovered ? Tema.barra.superficie2 : Tema.barra.superficie
        Behavior on color { ColorAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }

        // Clic en la tarjeta (donde no hay botones): ir a la app; derecho: detalles; de en medio: borrar.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: e => {
                if (e.button === Qt.RightButton) tarjeta.detallar();
                else if (e.button === Qt.MiddleButton) tarjeta.irse("cerrar");
                else if (tarjeta.alPulsar) tarjeta.alPulsar();
                else tarjeta.pulsar();
            }
        }

        Rectangle {
            width: 46
            height: parent.height
            topLeftRadius: hoja.radius
            bottomLeftRadius: hoja.radius
            color: Tema.barra.fondo
            IconImage {
                anchors.centerIn: parent
                implicitSize: 24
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

        // La franja de borrar (CloseButton: 28 de ancho).
        Rectangle {
            id: borrar
            readonly property real inclinacion: 0
            anchors.right: parent.right
            width: 28
            height: parent.height
            topRightRadius: hoja.radius
            bottomRightRadius: hoja.radius
            color: Qt.rgba(0, 0, 0, quitar.containsMouse ? 0.15 : 0)
            Behavior on color { ColorAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
            BotonChico {
                anchors.centerIn: parent
                scale: 0.85
                enabled: false
                activeFocusOnTab: false
                icono: "󰄬"
                encima: quitar.containsMouse
            }
            Suena { target: quitar }
            MouseArea { id: quitar; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tarjeta.irse("cerrar") }
            Globo { visible: quitar.containsMouse; texto: tarjeta.cuantas > 1 ? "Borrar las " + tarjeta.cuantas : "Borrar" }
            activeFocusOnTab: true
            Keys.onPressed: e => Tema.tecla(e, borrar, () => tarjeta.irse("cerrar"))
            Enfoque {}
        }

        // El tiempo que le queda.
        Rectangle {
            visible: tarjeta.conTiempo
            anchors.bottom: parent.bottom
            x: hoja.radius
            width: (parent.width - 2 * hoja.radius) * tarjeta.queda
            height: 3
            radius: 1.5
            color: tarjeta.tono
        }

        ColumnLayout {
            id: cuerpo
            x: 58
            y: 10
            width: parent.width - 58 - 32
            spacing: 3

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Letra {
                    Layout.fillWidth: true
                    text: tarjeta.app + (tarjeta.cuantas > 1 ? " · " + tarjeta.cuantas + " avisos" : "")
                    osu: 13
                    peso: Font.Bold
                    tono: tarjeta.tono
                    elide: Text.ElideRight
                }
                Letra { visible: tarjeta.recibida > 0; text: tarjeta.corta(tarjeta.recibida); osu: 13; peso: Font.Medium; tono: Tema.barra.textoSuave }
                BotonChico {
                    implicitWidth: 20; implicitHeight: 18
                    icono: "󰇘"
                    ayuda: "Detalles"
                    onPulsado: tarjeta.detallar()
                }
            }
            Letra {
                Layout.fillWidth: true
                text: tarjeta.aviso?.summary || tarjeta.app
                osu: 16
                peso: Font.Bold
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                lineHeight: 0.95
            }
            Letra {
                Layout.fillWidth: true
                visible: text !== ""
                text: tarjeta.aviso?.body ?? ""
                textFormat: Text.PlainText      // lo escribe cualquier app (o un codigo QR): que se vea tal cual
                osu: 15
                peso: Font.Medium
                tono: Tema.barra.contenido
                wrapMode: Text.Wrap
                maximumLineCount: tarjeta.flotante ? 4 : 3
                elide: Text.ElideRight
            }
            // La imagen, recortada; clic: a pantalla completa.
            Foto {
                visible: tarjeta.conImagen
                Layout.fillWidth: true
                Layout.preferredHeight: 110
                Layout.topMargin: 2
                radio: 5
                color: Tema.barra.fondo
                source: tarjeta.conImagen ? tarjeta.imagen : ""
                sourceSize.width: 600
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { ventana.modo = "imagen"; ventana.active = true; }
                }
            }
            // Los botones. Responder cambia la fila por el campo.
            Item {
                visible: tarjeta.puedeResponder || tarjeta.acciones.length > 0
                Layout.fillWidth: true
                Layout.topMargin: 4
                implicitHeight: 28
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
                        spacing: 6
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
                    }
                }
                RowLayout {
                    anchors.fill: parent
                    visible: tarjeta.respondiendo
                    spacing: 3
                    CampoClave {
                        id: respuesta
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28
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

            // ---- los detalles: un panel lateral de alto completo, con el estilo de las ventanitas de la barra.
            Rectangle {
                id: detalle
                readonly property Colores colores: Tema.barra      // ver Tema.coloresDe
                visible: ventana.modo === "detalle"
                width: Math.min(460, capa.width)
                height: capa.height
                x: capa.width - width * Math.min(1, abre.valor)
                color: Tema.barra.fondoMedio
                MouseArea { anchors.fill: parent }       // que el clic adentro no cierre

                RowLayout {
                    id: cabezaDetalle
                    x: 20
                    y: 14
                    width: parent.width - 34
                    Letra {
                        Layout.fillWidth: true
                        text: tarjeta.recibida ? new Date(tarjeta.recibida).toLocaleString(Qt.locale("es_MX"), "dddd d 'de' MMMM · HH:mm") : "Detalles"
                        osu: 15
                        peso: Font.DemiBold
                        tono: Tema.barra.textoSuave
                    }
                    BotonChico { icono: "󰅖"; ayuda: "Cerrar (Esc)"; onPulsado: ventana.active = false }
                }

                // ---- en medio: la app y el titulo, el texto y la imagen (se recorren)
                Flickable {
                    id: vistaDetalle
                    y: cabezaDetalle.y + cabezaDetalle.height + 12
                    width: parent.width
                    height: pieDetalle.y - y
                    contentHeight: medioDetalle.implicitHeight + 20
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ColumnLayout {
                        id: medioDetalle
                        x: 20
                        width: parent.width - 40
                        spacing: 16
                        TarjetaEstado {
                            icono: tarjeta.urgente ? "󰀦" : "󰂚"
                            imagen: tarjeta.icono
                            tono: Qt.darker(tarjeta.tono, 1.9)      // que se lea el blanco
                            titulo: tarjeta.aviso?.summary || tarjeta.app
                            detalle: tarjeta.app + (tarjeta.urgente ? " · urgente" : "")
                        }
                        Letra {
                            Layout.fillWidth: true
                            readonly property bool hay: (tarjeta.aviso?.body ?? "") !== ""
                            text: hay ? tarjeta.aviso.body : "Sin más texto."
                            textFormat: Text.PlainText
                            osu: 17
                            peso: Font.Medium
                            lineHeight: 1.2
                            tono: hay ? Tema.barra.contenido : Tema.barra.textoTenue
                            wrapMode: Text.Wrap
                        }
                        // La imagen entera de ancho; si es muy alta se recorta. Clic: a pantalla completa.
                        Foto {
                            id: fotoDetalle
                            visible: tarjeta.conImagen
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.min(340, width * (medida.width > 0 ? medida.height / medida.width : 0.56))
                            radio: 9
                            color: Tema.barra.fondo
                            source: tarjeta.conImagen ? tarjeta.imagen : ""
                            mipmap: true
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

                // ---- abajo, fijo: responder y los botones
                Rectangle {
                    id: pieDetalle
                    y: parent.height - height
                    width: parent.width
                    height: botonesDetalle.implicitHeight + 32
                    color: Tema.barra.fondo
                    ColumnLayout {
                        id: botonesDetalle
                        x: 20
                        y: 16
                        width: parent.width - 40
                        spacing: 8
                        RowLayout {
                            visible: tarjeta.puedeResponder
                            Layout.fillWidth: true
                            spacing: 8
                            CampoClave {
                                id: respuestaDetalle
                                Layout.fillWidth: true
                                inclinacion: 0
                                secreto: false
                                pista: tarjeta.aviso?.inlineReplyPlaceholder || "Escribe tu respuesta"
                                onAceptado: {
                                    if (texto.trim() === "") return;
                                    tarjeta.aviso.sendInlineReply(texto);
                                    texto = "";
                                    ventana.active = false;
                                }
                            }
                            AccionTarjeta { icono: "󰒊"; fuerte: true; tono: tarjeta.tono; implicitHeight: 40; implicitWidth: 48; onPulsado: respuestaDetalle.aceptado() }
                        }
                        // Lo principal: abrir y lo que mande la app.
                        Flow {
                            Layout.fillWidth: true
                            spacing: 8
                            AccionTarjeta {
                                texto: tarjeta.principal?.text && tarjeta.principal.text !== "Activate" ? tarjeta.principal.text : "Abrir " + tarjeta.app
                                icono: "󰏌"; fuerte: true; tono: tarjeta.tono; implicitHeight: 40; letra: 14
                                onPulsado: { ventana.active = false; tarjeta.abrir(); }
                            }
                            Repeater {
                                model: tarjeta.acciones
                                AccionTarjeta {
                                    required property var modelData
                                    texto: modelData.text
                                    fuerte: true
                                    tono: tarjeta.tono
                                    implicitHeight: 40
                                    letra: 14
                                    onPulsado: { modelData.invoke(); ventana.active = false; tarjeta.irse("ocultar"); }
                                }
                            }
                        }
                        // Lo demas, parejo en una fila.
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            AccionTarjeta { Layout.fillWidth: true; texto: "Copiar"; icono: "󰆏"; implicitHeight: 36; onPulsado: tarjeta.copiar() }
                            AccionTarjeta { Layout.fillWidth: true; texto: "Silenciar"; icono: "󰂛"; implicitHeight: 36
                                            onPulsado: { ventana.active = false; tarjeta.silenciar(tarjeta.app); tarjeta.irse("ocultar"); } }
                            AccionTarjeta { Layout.fillWidth: true; visible: tarjeta.flotante; texto: "Ocultar"; icono: "󰘕"; implicitHeight: 36
                                            onPulsado: { ventana.active = false; tarjeta.irse("ocultar"); } }
                            AccionTarjeta { Layout.fillWidth: true; texto: "Borrar"; icono: "󰆴"; tono: Tema.rojo; fuerte: true; implicitHeight: 36
                                            onPulsado: { ventana.active = false; tarjeta.irse("cerrar"); } }
                        }
                    }
                }
            }
        }
    }
}
