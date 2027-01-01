import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import qs.nucleo

// Lo que se ve bloqueado: la galleta con la hora encima, la musica abajo y, arriba, solo las
// notificaciones. Con un clic en la galleta o al teclear sale la banda con la contrasena.
// Bloqueado, la galleta es morada y lleva candado; al entrar se abre, vuelve a rosa y regresa al centro.
FocusScope {
    id: escena

    property var raiz                   // bloqueo.qml: lo que comparten las pantallas
    property string pantalla: ""
    property bool viendoAvisos: false
    property bool cerrado: false        // empieza rosa y se cierra a la vista
    Timer { interval: 250; running: true; onTriggered: escena.cerrado = Qt.binding(() => !escena.raiz.yendose) }
    // Lo elegido en los ajustes. Un valor raro cuenta como el de fabrica.
    readonly property string conAvisos: { const v = Preferencias.leer("bloqueo.avisos", "app"); return v === "cuenta" || v === "nada" ? v : "app"; }
    readonly property bool reloj24: Preferencias.leer("bloqueo.reloj24", false) === true
    readonly property int cuantas: raiz.avisos.reduce((n, a) => n + a.cuantas, 0)

    function abrir(letra) { raiz.abierto = true; if (letra) clave.texto = letra; clave.enfocar(); }
    function cerrar() { raiz.abierto = false; raiz.queja = ""; clave.limpiar(); escena.forceActiveFocus(); }

    focus: true
    Component.onCompleted: { if (raiz.abierto) { clave.texto = raiz.escrito; clave.enfocar(); } else forceActiveFocus(); }
    Keys.onPressed: e => {
        e.accepted = true;
        if (raiz.conGracia) raiz.entrarLibre();
        else if (e.key === Qt.Key_Escape) { if (viendoAvisos) viendoAvisos = false; else cerrar(); }
        else if (raiz.abierto) e.accepted = false;
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) abrir("");
        else if (e.text.length === 1 && e.text >= " " && e.text !== "\x7f") abrir(e.text);     // la primera letra no se pierde
        else e.accepted = false;
    }
    Connections {
        target: escena.raiz
        function onAbiertoChanged() { if (escena.raiz.abierto) clave.enfocar(); else { clave.limpiar(); escena.forceActiveFocus(); } }
        function onEscritoChanged() { if (clave.texto !== escena.raiz.escrito) clave.texto = escena.raiz.escrito; }
        function onFallo() { clave.limpiar(); clave.enfocar(); golpe.sacudir(); }
    }

    Resorte { id: abre; meta: escena.raiz.abierto && !escena.raiz.yendose ? 1 : 0; dura: 600 }
    Sacudida { id: golpe }
    opacity: raiz.yendose ? 0 : 1
    Behavior on opacity { SequentialAnimation { PauseAnimation { duration: Movimiento.ms(420) } NumberAnimation { duration: Movimiento.ms(180) } } }

    FondoTriangulos { anchors.fill: parent; nombre: escena.pantalla }
    MouseArea { anchors.fill: parent; onClicked: if (escena.viendoAvisos) escena.viendoAvisos = false; else escena.cerrar() }
    Rectangle {
        width: parent.width
        height: 134 * lienzo.scale * Math.max(0, abre.valor)
        anchors.verticalCenter: parent.verticalCenter
        color: "#2e2e2e"
        MouseArea { anchors.fill: parent; onClicked: clave.enfocar() }
    }

    // Todo en las medidas del juego (1920 x 1080), agrandado junto.
    Item {
        id: lienzo
        anchors.centerIn: parent
        width: 1920
        height: 1080
        scale: Math.min(escena.width / 1920, escena.height / 1080)

        Item {
            y: 473
            width: parent.width
            height: 134
            opacity: Math.max(0, Math.min(1, abre.valor * 1.6 - 0.6))
            visible: opacity > 0
            enabled: escena.raiz.abierto
            CampoClave {
                id: clave
                x: 860 + 60 * (1 - abre.valor) + golpe.valor
                anchors.verticalCenter: parent.verticalCenter
                width: 380
                height: 58
                letra: 24
                ocupado: escena.raiz.ocupado
                onTextoChanged: escena.raiz.escrito = texto
                onAceptado: escena.raiz.entrar(texto)
            }
            Letra {
                x: 872
                y: 104
                text: escena.raiz.queja !== "" ? escena.raiz.queja : escena.raiz.ocupado ? "Revisando…" : ""
                osu: 15
                peso: Font.DemiBold
                tono: escena.raiz.queja !== "" ? Tema.amarillo : Tema.contenido
            }
            Row {
                visible: Preferencias.leer("bloqueo.botones", true) !== false
                x: 1300 + 120 * (1 - abre.valor)
                spacing: -1
                BotonMenu { texto: "Suspender"; icono: "󰒲"; tono: "#6644cc"; onPulsado: Quickshell.execDetached(["systemctl", "suspend"]) }
                BotonMenu { texto: "Reiniciar"; icono: "󰜉"; tono: "#eeaa00"; cuidado: true; onPulsado: Quickshell.execDetached(["systemctl", "reboot"]) }
                BotonMenu { texto: "Apagar"; icono: "󰐥"; tono: "#ed3399"; cuidado: true; onPulsado: Quickshell.execDetached(["systemctl", "poweroff"]) }
            }
        }

        Logo {
            id: galleta
            lado: 420 - 100 * abre.valor
            x: 960 - 307 * abre.valor - lado / 2
            y: 540 - lado / 2
            tono: escena.cerrado ? "#7350d8" : "#ff66ab"
            Behavior on tono { ColorAnimation { duration: Movimiento.ms(260) } }
            onPulsado: if (escena.raiz.abierto && clave.texto !== "") escena.raiz.entrar(clave.texto); else escena.abrir("")
        }

        Rectangle {
            width: galleta.lado * 0.24
            height: width
            radius: width / 2
            x: galleta.x + galleta.lado * 0.73
            y: galleta.y + galleta.lado * 0.73
            color: "#ffffff"
            Icono { id: candado; anchors.centerIn: parent; text: escena.cerrado ? "󰌾" : "󰌿"; tono: galleta.tono; font.pixelSize: parent.width * 0.62; onTextChanged: brinco.brincar() }
            Apriete { id: brinco; objetivo: candado }
        }

        // La hora, encima de la galleta y con ella.
        SystemClock { id: reloj; precision: SystemClock.Minutes }
        Column {
            x: galleta.x + galleta.width / 2 - width / 2
            y: galleta.y - height - 26
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12
                Texto { id: hora; text: (escena.reloj24 ? reloj.hours : reloj.hours % 12 || 12) + ":" + String(reloj.minutes).padStart(2, "0"); tono: "#ffffff"; font.pixelSize: 132; font.weight: Font.Bold }
                Texto { visible: !escena.reloj24; anchors.baseline: hora.baseline; text: reloj.hours < 12 ? "a.m." : "p.m."; tono: Tema.rosa; font.pixelSize: 34; font.weight: Font.Bold }
            }
            Texto {
                anchors.horizontalCenter: parent.horizontalCenter
                text: reloj.date.toLocaleDateString(Qt.locale("es_MX"), "dddd d 'de' MMMM")
                tono: Tema.contenido
                font.pixelSize: 28
                font.weight: Font.DemiBold
            }
        }

        // La musica: el recuadro del consejo de osu!, abajo al centro.
        Rectangle {
            id: musica
            readonly property var todos: Mpris.players.values.filter(p => !p.dbusName.includes("playerctld"))
            readonly property var suena: todos.find(p => p.isPlaying) ?? todos.find(p => p.trackTitle) ?? null
            visible: suena !== null && Preferencias.leer("bloqueo.musica", true) !== false
            anchors.horizontalCenter: parent.horizontalCenter
            y: 1080 - height - 8
            width: 826
            height: 108
            radius: 14
            color: Tema.alfa("#2b2f31", 0.94)
            Foto {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                width: 80
                height: 80
                radio: 10
                color: Tema.superficie
                source: musica.suena?.trackArtUrl ?? ""
                sourceSize.height: 160
                Icono { visible: parent.status !== Image.Ready; anchors.centerIn: parent; text: "󰝚"; tono: Tema.rosa; font.pixelSize: 40 }
            }
            Column {
                x: 190
                width: parent.width - 380
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                component Renglon3: Texto { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; textFormat: Text.PlainText }
                Renglon3 { text: musica.suena?.isPlaying ? "󰝚  Sonando" : "󰏤  En pausa"; tono: Tema.rosa; font.pixelSize: 18; font.weight: Font.Bold }
                Renglon3 { text: musica.suena?.trackTitle || musica.suena?.identity || ""; tono: "#ffffff"; font.pixelSize: 22; font.weight: Font.Bold }
                Renglon3 { visible: text !== ""; text: musica.suena?.trackArtist ?? ""; tono: Tema.contenido; font.pixelSize: 17 }
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                BotonRedondo { activeFocusOnTab: false; tamano: 40; icono: "󰒮"; opacity: musica.suena?.canGoPrevious ? 1 : 0.35; onPulsado: if (musica.suena?.canGoPrevious) musica.suena.previous() }
                BotonRedondo { activeFocusOnTab: false; tamano: 40; icono: musica.suena?.isPlaying ? "󰏤" : "󰐊"; onPulsado: if (musica.suena?.canTogglePlaying) musica.suena.togglePlaying() }
                BotonRedondo { activeFocusOnTab: false; tamano: 40; icono: "󰒭"; opacity: musica.suena?.canGoNext ? 1 : 0.35; onPulsado: if (musica.suena?.canGoNext) musica.suena.next() }
            }
        }
    }

    // ---- arriba: solo las notificaciones
    Rectangle {
        id: barra
        visible: escena.conAvisos !== "nada"
        width: parent.width
        height: 46
        color: "#1a1a1a"
        Item {
            anchors.right: parent.right
            width: 60
            height: parent.height
            Rectangle { anchors.fill: parent; color: Tema.alfa("#ffffff", campana.containsMouse || escena.viendoAvisos ? 0.12 : 0); Behavior on color { Tinte {} } }
            Icono { anchors.centerIn: parent; text: "󰂚"; tam: "grande"; tono: "#ffffff" }
            Rectangle {
                visible: escena.cuantas > 0
                x: 32
                y: 5
                width: Math.max(16, numero.implicitWidth + 8)
                height: 16
                radius: 8
                color: Tema.rosa
                Texto { id: numero; anchors.centerIn: parent; text: escena.cuantas; tono: "#ffffff"; font.pixelSize: 11; font.weight: Font.Bold }
            }
            MouseArea { id: campana; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: escena.viendoAvisos = !escena.viendoAvisos }
        }
    }
    Rectangle {
        Resorte { id: sale; meta: escena.viendoAvisos ? 1 : 0; dura: 500 }
        visible: sale.valor > 0.005
        y: barra.height
        x: parent.width - width * sale.valor
        width: 340
        height: parent.height - y
        color: Tema.alfa(Tema.fondo, 0.97)
        MouseArea { anchors.fill: parent }
        Column {
            x: 14
            y: 16
            width: parent.width - 28
            spacing: 8
            Letra { text: escena.cuantas === 0 ? "Sin notificaciones" : escena.conAvisos === "app" ? "Notificaciones" : escena.cuantas === 1 ? "1 notificación" : escena.cuantas + " notificaciones"; osu: 20; peso: Font.Bold }
            Repeater {
                model: escena.conAvisos === "app" ? escena.raiz.avisos.slice(0, 12) : []
                Rectangle {
                    id: aviso
                    required property var modelData
                    width: parent.width
                    height: 54
                    radius: 6
                    color: Tema.superficie
                    Column {
                        x: 14
                        width: parent.width - 28
                        anchors.verticalCenter: parent.verticalCenter
                        Letra { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: aviso.modelData.app; osu: 16; peso: Font.Bold }
                        Letra { text: (aviso.modelData.cuantas === 1 ? "1 notificación" : aviso.modelData.cuantas + " notificaciones") + (aviso.modelData.cuando ? "  ·  " + new Date(aviso.modelData.cuando).toLocaleTimeString(Qt.locale("es_MX"), "h:mm ap") : ""); osu: 13; tono: Tema.contenido }
                    }
                }
            }
            Letra { visible: escena.cuantas > 0; text: "El contenido se ve al desbloquear."; osu: 13; tono: Tema.textoTenue }
        }
    }

    // Los primeros segundos tras bloquear por inactividad: tocar algo regresa.
    Letra {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.735
        visible: escena.raiz.conGracia
        text: "Mueve el ratón para volver"
        osu: 20
        peso: Font.DemiBold
    }
    MouseArea {
        anchors.fill: parent
        enabled: escena.raiz.conGracia
        visible: enabled
        hoverEnabled: true
        // Al salir esta pantalla bajo el cursor llega un primer movimiento que nadie hizo: cuenta desde ahi.
        property point desde: Qt.point(-1, -1)
        onPositionChanged: m => {
            if (desde.x < 0) desde = Qt.point(m.x, m.y);
            else if (Math.hypot(m.x - desde.x, m.y - desde.y) > 8) escena.raiz.entrarLibre();
        }
        onPressed: escena.raiz.entrarLibre()
    }
}
