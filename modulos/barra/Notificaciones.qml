import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Lista de notificaciones, como la de osu!: pegada a la orilla derecha y de alto completo. Primero los avisos (los
// de una misma app, apilados); al pie, fijo, como avisan. Lo demas se cambia en los ajustes.
Cajon {
    id: panel
    forma: "lateral"

    property var avisos
    property bool compartiendo: false
    signal cerrar

    // Las apps en orden (la mas reciente primero), fijo mientras el panel esta abierto: si no, borrar
    // una notificacion podria cambiar los montones de lugar. Las apps nuevas van arriba.
    property var orden: []
    function ordenar() {
        const hay = avisos.grupos.map(g => g.app);
        const o = [...hay.filter(a => !orden.includes(a)), ...orden.filter(a => hay.includes(a))];
        if (o.join("\n") !== orden.join("\n")) orden = o;
    }
    Component.onCompleted: ordenar()
    Connections { target: panel.avisos; function onGruposChanged() { panel.ordenar(); } }
    property bool asentado: false           // ya abierto: los montones nuevos entran con animacion
    Timer { interval: 600; running: true; onTriggered: panel.asentado = true }
    function borrarTodas() {
        let ms = 0;
        for (let i = 0; i < montones.count; i++) ms = Math.max(ms, montones.itemAt(i)?.despedir(i * 60) ?? 0);
        avisos.cerrarTras(avisos.lista, ms);
    }

    cabeza: Rubro {
        x: 16
        width: parent.width - 32
        height: 46
        titulo: "Notificaciones"
        y: 10
        cuenta: panel.avisos.lista.length > 0 ? panel.avisos.lista.length : -1
        acciones: panel.avisos.lista.length > 0 ? [{ texto: "Borrar todas", hacer: () => panel.borrarTodas() }] : []
    }

    ColumnLayout {
        visible: panel.orden.length === 0
        Layout.fillWidth: true
        Layout.topMargin: 90
        spacing: 8
        Icono { Layout.alignment: Qt.AlignHCenter; text: "󰂚"; tam: "gigante"; tono: Tema.panel.textoTenue }
        Letra { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: "No tienes avisos"; osu: 16; peso: Font.DemiBold; tono: Tema.panel.textoSuave }
    }
    Repeater {
        id: montones
        // ScriptModel: solo se crea o se quita lo que cambio; lo demas sigue igual.
        model: ScriptModel { values: panel.orden }
        Monton {
            required property string modelData
            app: modelData
            avisos: panel.avisos
            asentado: panel.asentado
            onAbrio: panel.cerrar()
        }
    }

    pie: Rectangle {
        width: parent.width
        height: modos.implicitHeight + 24
        color: Tema.panel.fondo
        ColumnLayout {
            id: modos
            x: 16
            y: 12
            width: parent.width - 32
            spacing: 8
            NotaCajon { visible: panel.compartiendo && !panel.avisos.privado; text: "Estás compartiendo tu pantalla y tus avisos se ven."; tono: "#ffcc22" }
            Franja {
                Layout.fillWidth: true
                color: Tema.panel.fondoAlto
                opciones: [
                    { valor: "normal", icono: "󰂚", texto: "Normal", ayuda: "Salen en la esquina" },
                    { valor: "discreto", icono: "󰂠", texto: "Discreto", ayuda: "Una pestañita en la orilla con cuántas hay" },
                    { valor: "nomolestar", icono: "󰂛", texto: "No molestar", ayuda: "Se guardan sin avisar" }
                ]
                valor: panel.avisos.modo
                onElegido: v => panel.avisos.ponerModo(v)
            }
        }
    }
}
