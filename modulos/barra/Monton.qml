import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.nucleo

// Los avisos de una app en la lista, todos a la vista. Si son varios, arriba va su nombre y como borrarlos juntos.
Item {
    id: monton

    property string app: ""
    property var avisos
    property bool asentado: false           // la lista ya abrio: lo nuevo entra con animacion
    readonly property var suyas: avisos.grupos.find(g => g.app === app)?.avisos ?? []
    readonly property bool varios: suyas.length > 1
    signal abrio

    Resorte { id: abre; inicio: monton.varios ? 1 : 0; meta: monton.varios ? 1 : 0; dura: 400 }

    // Irse: las tarjetas se desvanecen una tras otra y los de abajo cierran el hueco.
    property bool yendo: false
    Resorte { id: hueco; inicio: monton.asentado ? 0 : 1; meta: monton.yendo ? 0 : 1; dura: 600 }
    Timer { id: cerrarHueco; onTriggered: monton.yendo = true }
    // Si llego otra mientras se iba, el monton sigue aqui despues de borrar: regresa.
    Timer { id: volver; onTriggered: monton.yendo = false }
    // Regresa en cuantos ms ya no se ve nada.
    function despedir(ms) {
        const n = Math.min(tarjetas.count, 7);
        for (let i = 0; i < tarjetas.count; i++) tarjetas.itemAt(i)?.nota.despedir(ms + Math.min(i, n) * 35);
        cerrarHueco.interval = ms + n * 35 + 120;
        cerrarHueco.restart();
        volver.interval = cerrarHueco.interval + 700;
        volver.restart();
        return cerrarHueco.interval + 420;
    }
    function borrar() { avisos.cerrarTras(suyas, despedir(0)); }

    Layout.fillWidth: true
    readonly property real lugar: Math.max(0, Math.min(1, hueco.valor))
    implicitHeight: (columna.implicitHeight + 10) * lugar
    opacity: lugar

    ColumnLayout {
        id: columna
        width: parent.width
        spacing: 0
        Item {
            visible: abre.valor > 0.004
            Layout.fillWidth: true
            implicitHeight: 32 * Math.max(0, abre.valor)
            opacity: Math.max(0, Math.min(1, abre.valor))
            clip: true
            Letra { anchors.verticalCenter: parent.verticalCenter; width: parent.width - botones.width - 12; text: monton.app; osu: 16; peso: Font.Bold; elide: Text.ElideRight }
            Row {
                id: botones
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                AccionTarjeta { implicitHeight: 24; texto: "Borrar"; onPulsado: monton.borrar() }
            }
        }
        Repeater {
            id: tarjetas
            // ScriptModel: solo se crea o se quita lo que cambio; lo demas sigue igual.
            model: ScriptModel { values: monton.suyas }
            Item {
                id: puesto
                required property var modelData
                required property int index
                property alias nota: nota
                Layout.fillWidth: true
                implicitHeight: nota.implicitHeight + (index === 0 ? 0 : 6)
                Notificacion {
                    id: nota
                    y: puesto.index === 0 ? 0 : 6
                    width: parent.width
                    entra: monton.asentado
                    aviso: puesto.modelData
                    recibida: monton.avisos.recibidas[puesto.modelData.id] ?? 0
                    onAbrio: monton.abrio()
                    // La ultima de su app se lleva el monton.
                    onCerrar: if (!monton.varios) monton.borrar(); else monton.avisos.cerrar(puesto.modelData)
                    onSilenciar: app => monton.avisos.silenciar(app)
                }
            }
        }
    }
}
