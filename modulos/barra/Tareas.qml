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
    readonly property real anchoUna: lista.length ? Math.min(42, width / lista.length) : 0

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
                readonly property bool enfocada: dato.is_focused
                width: tareas.anchoUna
                height: 42
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    radius: 6
                    color: Tema.alfa(Tema.texto, zona.containsMouse ? 0.24 : tarea.enfocada ? 0.05 : 0)
                    Behavior on color { Tinte {} }
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    width: Math.max(0, raya.valor)
                    height: 3
                    radius: 1.5
                    color: Tema.texto
                    opacity: tarea.enfocada ? 1 : 0.5
                    visible: width > 0.5
                    Resorte { id: raya; meta: tarea.enfocada ? 24 : zona.containsMouse ? 8 : 0; tipo: "vivo" }
                }
                IconImage {
                    id: imagen
                    anchors.centerIn: parent
                    implicitSize: 22
                    source: tareas.icono(tarea.dato.app_id)
                    visible: source != "" && status !== Image.Error
                    opacity: tarea.enfocada || zona.containsMouse ? 1 : 0.7
                    Behavior on opacity { Fundido {} }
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
}
