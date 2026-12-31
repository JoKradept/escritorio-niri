import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.nucleo

// Lo que sale en pantalla al llegar una notificacion, en una esquina de una pantalla (arriba a la derecha de fabrica).
// Normal: la tarjeta completa, 6 s (las urgentes se quedan; el tiempo lo lleva Avisos). Discreto: solo un rombo que late, sin
// app ni contenido, 2.5 s. No molestar: nada (Avisos no manda nada a `nuevos`).
PanelWindow {
    id: globos

    property var avisos
    property int arriba: 8                 // debajo de la barra si esta fija
    readonly property bool discreto: avisos.modo === "discreto"
    property bool apartado: false      // hay una ventanita de la barra abierta: no estorbar

    visible: !apartado && (discreto ? (hayPunto || sale.valor > 0.01) : avisos.nuevos.length > 0)
    // "ad" arriba derecha, "ai" arriba izquierda, "bd" y "bi" abajo. La senal discreta siempre va arriba a la derecha.
    readonly property string esquina: discreto ? "ad" : Preferencias.leer("notificaciones.esquina", "ad")
    readonly property bool izquierda: esquina.endsWith("i")
    readonly property bool abajo: esquina.startsWith("b")
    anchors { top: true; right: !globos.izquierda; left: globos.izquierda }
    // La ventana no se mueve (moverla salta de golpe): lo de adentro baja con resorte cuando la barra
    // se asoma y sube cuando se va. Pegadas a la orilla derecha.
    margins { top: 8; right: 0 }
    Resorte { id: baja; meta: globos.arriba - 8; tipo: "agil" }
    // A la izquierda sobra lugar (sin raton, ver mask) para arrastrar la tarjeta sin que se corte.
    readonly property int holgura: 260
    // Las de osu!: 320 de sus unidades (con 20 de margen a cada lado), a tamano 1 (agrandadas se ven borrosas).
    readonly property real anchoTarjeta: 320
    implicitWidth: discreto ? 260 : anchoTarjeta + holgura
    // Alto fijo (lo que sobra no se ve ni recibe el raton): cambiarlo a cada cuadro cortaba las tarjetas al crecer.
    implicitHeight: discreto ? 54 + Math.max(0, globos.arriba - 8, baja.valor) : (screen?.height ?? 1080) - 16
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    // Fijo al crearse (Wayland no deja cambiarlo): Barra crea otra ventana si cambia `privado`.
    property bool privada: false
    WlrLayershell.namespace: "escritorio-avisos" + (privada ? "-privado" : "")
    // El teclado solo mientras se escribe una respuesta: si no, niri le daria el foco a la ventanita
    // al aparecer cada notificacion y la app que estas usando lo perderia.
    property int escribiendo: 0
    WlrLayershell.keyboardFocus: escribiendo > 0 ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // En discreto el puntito no estorba al raton; en normal las tarjetas se pueden pulsar.
    mask: Region { item: globos.discreto ? null : monton }

    // ---- discreto: una pestanita en paralelogramo que asoma de la orilla derecha con cuantas hay sin
    // ver; se queda mientras haya algo sin ver (hasta que abras el panel). Al llegar una, sale un poco
    // mas con el nombre de la app y se vuelve a meter. No se pulsa.
    readonly property bool hayPunto: discreto && avisos.sinVer > 0
    readonly property var ultimo: avisos.nuevos[0] ?? null
    readonly property color tonoPunto: (ultimo?.urgency ?? 0) === 2 ? Tema.rojo : Tema.rosa
    property bool asomado: false
    Timer { id: meter; interval: 2600; onTriggered: globos.asomado = false }
    Connections {
        target: globos.avisos
        function onSinVerChanged() { if (globos.hayPunto) { globos.asomado = true; meter.restart(); } }
    }
    Item {
        id: lugarPunto
        visible: globos.discreto
        width: 260; height: 44
        anchors.right: parent.right
        y: baja.valor + 10
        Resorte { id: sale; meta: globos.hayPunto ? 1 : 0; tipo: "vivo" }
        Resorte { id: abre; meta: globos.asomado ? 1 : 0; tipo: "vivo" }
        Forma {
            id: punto
            readonly property real compacto: cuenta.implicitWidth + 30
            readonly property real largo: nombre.implicitWidth + cuenta.implicitWidth + 44
            height: 26
            width: compacto + (largo - compacto) * abre.valor
            // Sale desde fuera de la pantalla; 10 px se quedan siempre detras de la orilla.
            x: lugarPunto.width - (width - 10) * sale.valor
            radius: Tema.radioChico
            color: globos.tonoPunto
            opacity: sale.valor <= 0.01 ? 0 : respira.activo ? 0.85 + 0.15 * Math.cos(respira.t / 1400 * Math.PI) : 1
            // Respira: el color sube y baja despacio.
            Ritmo { id: respira; activo: globos.hayPunto && !globos.asomado && globos.visible }
            Row {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Texto {
                    id: nombre
                    visible: abre.valor > 0.02
                    opacity: abre.valor
                    anchors.verticalCenter: parent.verticalCenter
                    text: (globos.ultimo?.appName || "Sistema").replace(/ \(deleted\)$/, "").toUpperCase()
                    tipo: "mini"
                    font.weight: Font.Black
                    font.letterSpacing: 1.2
                    tono: Tema.textoSobreColor
                }
                Texto {
                    id: cuenta
                    anchors.verticalCenter: parent.verticalCenter
                    text: globos.avisos.sinVer > 99 ? "99+" : globos.avisos.sinVer
                    tipo: "control"
                    font.weight: Font.Black
                    tono: Tema.textoSobreColor
                }
            }
        }
    }

    // ---- normal
    Item {
        id: monton
        x: globos.izquierda ? 0 : globos.holgura
        y: globos.abajo ? globos.height - height - 8 : baja.valor
        width: globos.anchoTarjeta
        height: pila.implicitHeight
        visible: !globos.discreto
    ColumnLayout {
        id: pila
        x: 20
        width: 280
        spacing: 6
        Repeater {
            // ScriptModel: al llegar o irse una, las demas no se vuelven a crear.
            model: ScriptModel { values: globos.discreto ? [] : globos.avisos.nuevos }
            Notificacion {
                id: uno
                required property var modelData
                Layout.fillWidth: true
                aviso: modelData
                recibida: globos.avisos.recibidas[modelData.id] ?? 0
                duracion: globos.avisos.duracion
                flotante: true
                plegada: globos.avisos.plegadas[modelData.id] ?? false
                onAlternada: si => globos.avisos.plegadas[modelData.id] = si
                onCerrar: globos.avisos.cerrar(modelData)
                onOcultar: globos.avisos.quitar(modelData)
                onSilenciar: app => globos.avisos.silenciar(app)
                onOcupadaChanged: globos.avisos.retener(modelData, ocupada)
                onRespondiendoChanged: globos.escribiendo += respondiendo ? 1 : -1
                Component.onDestruction: if (respondiendo) globos.escribiendo--
            }
        }
    }
    }
}
