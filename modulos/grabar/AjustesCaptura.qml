import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Configuracion de la captura, dentro de ella: que pasa al aceptar, archivos, seccion, video y que funciones se usan.
Rectangle {
    id: panel
    property var cap
    property string parte: "general"
    readonly property var a: cap.ajustes
    signal cerrar
    width: 640
    height: Math.min(parent.height - 60, 660)
    anchors.centerIn: parent
    radius: 10
    color: Tema.panel.fondoMedio
    border.width: 1
    border.color: Tema.panel.superficie
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true; onWheel: w => w.accepted = true; onClicked: panel.forceActiveFocus() }

    Letra { x: 22; y: 16; text: "Configuración de la captura"; osu: 22; peso: Font.Bold }
    BotonCaptura { anchors.right: parent.right; anchors.rightMargin: 12; y: 12; icono: "󰅖"; texto: "Cerrar"; onPulsado: panel.cerrar() }
    Segmentos {
        x: 22; y: 54
        opciones: [{ valor: "general", texto: "General" }, { valor: "archivos", texto: "Archivos" }, { valor: "video", texto: "Video" }, { valor: "funciones", texto: "Funciones" }]
        valor: panel.parte
        onElegido: v => { panel.parte = v; vista.contentY = 0; }
    }
    component Si: Renglon {
        property string clave: ""
        interruptor: true
        elegida: panel.a[clave] === true
        onPulsada: panel.cap.poner(clave, !panel.a[clave])
    }
    component Titulo: Letra { Layout.topMargin: 10; osu: 15; peso: Font.Bold; tono: Tema.panel.textoTenue }
    component Fila: RowLayout {
        property string nombre: ""
        Layout.fillWidth: true
        spacing: 12
        Letra { Layout.preferredWidth: 150; text: parent.nombre; osu: 16; peso: Font.DemiBold }
    }

    Flickable {
        id: vista
        x: 22; y: 100
        width: parent.width - 44
        height: parent.height - y - 14
        contentHeight: hoja.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: hoja
            width: vista.width
            spacing: 6

            ColumnLayout {
                visible: panel.parte === "general"
                Layout.fillWidth: true
                spacing: 6
                Titulo { text: "Al aceptar (Enter o doble clic)" }
                Si { icono: "󰆓"; texto: "Guardar el archivo"; clave: "guardar" }
                Si { icono: "󰆏"; texto: "Copiar la imagen"; clave: "copiar" }
                Titulo { text: "Al marcar la sección" }
                Si { icono: "󰍽"; texto: "Capturar al soltar"; detalle: "Sin pasar por la edición"; clave: "soltar" }
                Si { icono: "󰋚"; texto: "Recordar la última sección"; clave: "recordar" }
                Si { icono: "󰒉"; texto: "Velo claro"; detalle: "Lo de afuera se aclara en vez de oscurecerse"; clave: "veloClaro" }
                Fila {
                    visible: panel.cap.prendida("lupa")
                    nombre: "Lupa"
                    Segmentos { opciones: [{ valor: "shift", texto: "Con Mayús" }, { valor: "siempre", texto: "Siempre" }]; valor: panel.a.lupa; onElegido: v => panel.cap.poner("lupa", v) }
                }
            }
            ColumnLayout {
                visible: panel.parte === "archivos"
                Layout.fillWidth: true
                spacing: 6
                Titulo { text: "Imágenes" }
                Fila { nombre: "Carpeta"; CampoCaptura { Layout.fillWidth: true; texto: panel.a.carpeta; pista: "Imágenes / Screenshots"; onAceptado: t => panel.cap.poner("carpeta", t) } }
                Fila { nombre: "Nombre"; CampoCaptura { Layout.fillWidth: true; texto: panel.a.nombre; pista: "Screenshot from %Y-%m-%d %H-%M-%S"; onAceptado: t => panel.cap.poner("nombre", t.trim() || panel.cap.fabrica.nombre) } }
                Letra { Layout.fillWidth: true; wrapMode: Text.Wrap; text: "%Y año · %m mes · %d día · %H hora · %M minuto · %S segundo"; osu: 13; tono: Tema.panel.textoTenue }
                Fila { nombre: "Formato"; Segmentos { opciones: [{ valor: "png", texto: "PNG" }, { valor: "jpg", texto: "JPG" }, { valor: "webp", texto: "WebP" }]; valor: panel.a.formato; onElegido: v => panel.cap.poner("formato", v) } }
            }
            ColumnLayout {
                visible: panel.parte === "video"
                Layout.fillWidth: true
                spacing: 6
                Titulo { text: "Al grabar" }
                Si { icono: "󰍽"; texto: "Mostrar el puntero"; clave: "punteroVideo" }
                Si { icono: "󰕾"; texto: "Sonido del equipo"; clave: "sonido" }
                Si { icono: "󰍬"; texto: "Micrófono"; clave: "microfono" }
                Si { icono: "󰈉"; texto: "Respetar apps ocultas"; detalle: "Las que marcaste con «Ocultar al compartir» no salen"; clave: "privado" }
                Si { visible: panel.cap.prendida("camara"); icono: "󰖠"; texto: "Mi cámara en la esquina"; detalle: "Se prende solo mientras grabas"; clave: "conCamara" }
                Fila {
                    visible: panel.cap.prendida("camara") && panel.a.conCamara
                    nombre: "Esquina de abajo"
                    Segmentos { opciones: [{ valor: "izquierda", texto: "Izquierda" }, { valor: "derecha", texto: "Derecha" }]; valor: panel.a.camara; onElegido: v => panel.cap.poner("camara", v) }
                }
            }
            GridLayout {
                visible: panel.parte === "funciones"
                Layout.fillWidth: true
                Layout.topMargin: 10
                columns: 2
                columnSpacing: 8
                rowSpacing: 6
                Repeater {
                    model: panel.cap.herramientas.filter(h => !h.fija).concat(panel.cap.extras, panel.cap.funciones)
                    Renglon {
                        required property var modelData
                        Layout.preferredWidth: 1
                        icono: modelData.i
                        texto: modelData.t
                        detalle: modelData.d ?? ""
                        interruptor: true
                        elegida: panel.cap.prendida(modelData.v)
                        onPulsada: panel.cap.prender(modelData.v, !elegida)
                    }
                }
            }
        }
    }
}
