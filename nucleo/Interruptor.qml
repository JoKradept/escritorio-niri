import QtQuick
import qs.nucleo

Item {
    id: interruptor

    property bool activo: false
    property bool habilitado: true
    property real radio: Tema.radioForma
    // Tipo "relieve" estilo osu!: apagado, degradado afuera y el riel un hueco mas chico adentro.
    property bool relieve: false
    // Tipo "relieve lateral": el degradado va de lado a lado y se aclara del lado del
    // indicador (izquierda apagado, derecha prendido, con el acento); se queda prendido.
    property bool relieveLateral: false
    // Los dos tipos de relieve se quedan al prender; el lado claro cambia al acento.
    readonly property bool enRelieve: (relieve || relieveLateral) && !pildora
    // Tipo "pildora" como en osu!: sin agarradera; apagado solo el contorno, prendido lleno;
    // con el raton encima se aclara casi a blanco.
    property bool pildora: false
    readonly property alias agarradera: indicador      // para pruebas
    property color tono: Tema.acento
    signal cambiado(bool valor)

    implicitWidth: pildora ? Tema.anchoPildora : 48
    implicitHeight: pildora ? Tema.altoPildora : 24
    opacity: habilitado ? 1 : 0.4

    // Capa de afuera del relieve (de arriba a abajo).
    Relieve {
        visible: interruptor.enRelieve && !interruptor.relieveLateral
        anchors.fill: parent
        radius: interruptor.radio
        abajo: interruptor.activo ? Qt.lighter(Tema.acento, area.containsMouse ? 1.1 : 1.0)
                                  : Tema.degradadoRelieve(area.containsMouse)
    }
    // Capa de afuera del relieve lateral: claro del lado del indicador.
    Forma {
        id: lateral
        visible: interruptor.relieveLateral
        anchors.fill: parent
        radius: interruptor.radio
        readonly property color claro: interruptor.activo ? Qt.lighter(Tema.acento, area.containsMouse ? 1.1 : 1.0)
                                                          : Tema.degradadoRelieve(area.containsMouse)
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0.0
                color: interruptor.activo ? Tema.superficie : lateral.claro
                Behavior on color { Tinte {} }
            }
            GradientStop {
                position: 1.0
                color: interruptor.activo ? lateral.claro : Tema.superficie
                Behavior on color { Tinte {} }
            }
        }
    }
    // Pildora
    // Apagada es mas chica. Al prenderse crece con rebote; al apagarse se encoge sin rebote.
    // Presionada se aplasta un poco.
    Resorte {
        id: tamanoPil
        meta: interruptor.activo ? 1 : 0
        respuesta: interruptor.activo ? 0.2 : 0.3
        freno: interruptor.activo ? 0.42 : 1
    }
    Rectangle {
        id: pil
        visible: interruptor.pildora
        anchors.centerIn: parent
        width: parent.width * (0.78 + 0.22 * tamanoPil.valor)
        height: parent.height * (0.85 + 0.15 * tamanoPil.valor)
        Apriete { objetivo: pil; presionado: area.pressed }
        radius: height / 2
        readonly property color claro: Qt.lighter(interruptor.tono, 1.6)
        color: interruptor.activo ? (area.containsMouse ? claro : interruptor.tono)
                                  : "transparent"
        border.width: 1.5
        border.color: area.containsMouse ? claro : interruptor.tono
        Behavior on color { Tinte {} }
        Behavior on border.color { Tinte {} }
    }

    Forma {
        visible: !interruptor.pildora
        anchors.fill: parent
        anchors.margins: interruptor.enRelieve ? Tema.huecoRelieve : 0
        radius: interruptor.enRelieve ? Tema.radioDentro(interruptor.radio, Tema.huecoRelieve) : interruptor.radio
        // En relieve lateral el interior es opaco (si no, se ve el degradado a traves).
        color: interruptor.activo
             ? (interruptor.enRelieve ? Qt.tint(Tema.superficie, Tema.alfa(Tema.acento, Tema.fichaRelleno))
                                           : Tema.alfa(Tema.acento, Tema.fichaRelleno))
             : (interruptor.enRelieve ? Tema.superficie : Tema.superficie2)
        border.width: interruptor.activo && !interruptor.enRelieve ? Tema.fichaBorde : 0
        border.color: Tema.acento
        Behavior on color { Tinte {} }
    }
    // Indicador: mismo hueco por los cuatro lados y radio = radio del riel - hueco.
    // Se mueve por sus dos orillas (Orillas): se estira en el camino, igual en los dos
    // sentidos. Al presionar se estira hacia donde va a ir.
    Orillas {
        id: orillas
        readonly property real largo: area.pressed ? 27 : 20
        izqMeta: interruptor.activo ? interruptor.width - Tema.hueco - largo : Tema.hueco
        derMeta: interruptor.activo ? interruptor.width - Tema.hueco : Tema.hueco + largo
        adelante: 0.17
        atras: 0.3
    }
    Forma {
        id: indicador
        visible: !interruptor.pildora
        x: orillas.izq
        width: orillas.ancho
        height: interruptor.height - 2 * Tema.hueco
        y: Tema.hueco
        radius: Tema.radioDentro(interruptor.radio, Tema.hueco)
        color: interruptor.activo ? Tema.acento : area.containsMouse ? Tema.texto : Tema.textoSuave
        Behavior on color { Tinte {} }
    }

    Suena { target: area; prendido: interruptor.activo }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: interruptor.habilitado
        cursorShape: Qt.PointingHandCursor
        onClicked: interruptor.cambiado(!interruptor.activo)
    }

    // Teclado: Tab llega aqui; Enter o Espacio lo pulsa (ver Enfoque).
    activeFocusOnTab: interruptor.habilitado
    Keys.onPressed: e => Tema.tecla(e, interruptor, () => { if (interruptor.habilitado) interruptor.cambiado(!interruptor.activo); })
    Enfoque {}
}
