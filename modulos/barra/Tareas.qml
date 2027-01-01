import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.nucleo

// Las ventanas del espacio activo, como los modos de la barra de osu!: solo el icono, y la raya blanca
// en la enfocada. El titulo sale debajo (jk: con titulos la barra quedaba muy llena).
// Clic: enfocarla. Clic con la rueda: cerrarla. Si no caben, se encogen todas por igual.
Item {
    id: tareas

    property var niri
    property int espacio: -1
    readonly property var lista: niri && espacio >= 0 ? niri.ventanasDe(espacio) : []
    readonly property real anchoUna: lista.length ? Math.min(40, width / lista.length) : 0

    function icono(appId) {
        const e = appId ? DesktopEntries.heuristicLookup(appId) : null;
        const i = e?.icon ?? appId ?? "";
        return i === "" ? "" : i.startsWith("/") ? "file://" + i : Quickshell.iconPath(i, true);
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        Repeater {
            model: ScriptModel { values: tareas.lista; objectProp: "id" }      // un titulo nuevo no rehace las demas
            Item {
                id: tarea
                required property var modelData
                // ScriptModel no cambia modelData al mover una fila: el dato vivo esta en la lista.
                readonly property var dato: tareas.lista.find(v => v.id === modelData.id) ?? modelData
                width: tareas.anchoUna
                height: 40
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    anchors.bottomMargin: 5
                    radius: 6
                    color: Qt.rgba(1, 1, 1, 0.24)
                    opacity: zona.containsMouse ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Movimiento.ms(200); easing.type: Easing.OutQuint } }
                }
                IconImage {
                    id: imagen
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -1
                    implicitSize: 20
                    source: tareas.icono(tarea.dato.app_id)
                    visible: source != "" && status !== Image.Error
                }
                Icono { anchors.centerIn: parent; visible: !imagen.visible; text: "󰖯"; tono: Tema.textoSuave }
                RotuloArriba { mostrar: zona.containsMouse; titulo: tarea.dato.title || tarea.dato.app_id || "ventana"; detalle: tarea.dato.app_id ?? "" }
                Suena { target: zona }
                MouseArea {
                    id: zona
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: e => {
                        if (e.button === Qt.MiddleButton) tareas.niri.cerrarVentana(tarea.dato.id);
                        else tareas.niri.enfocarVentana(tarea.dato.id);
                    }
                }
            }
        }
    }
    RayaModo {
        readonly property int cual: tareas.lista.findIndex(v => v.is_focused)
        visible: cual >= 0
        centro: (Math.max(0, cual) + 0.5) * tareas.anchoUna
    }
}
