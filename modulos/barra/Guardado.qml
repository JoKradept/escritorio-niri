import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Ventanita de la canasta (ver Canasta): se suelta en cualquier parte de ella, y cada renglon se arrastra a otra app.
Cajon {
    id: panel

    property var canasta
    readonly property bool recibe: zona.containsDrag        // para Tablero: no se cierra
    readonly property var vivas: canasta.cosas.filter(c => !canasta.faltan.includes(c.id))

    function pegar() { canasta.pegar(); }       // Ctrl+V (lo llama Tablero)
    Component.onCompleted: { canasta.aviso = ""; canasta.revisar(); }
    DropArea {
        id: zona
        parent: panel
        anchors.fill: parent
        onEntered: e => { e.accepted = panel.canasta.sirve(e); }
        onDropped: e => panel.canasta.recibir(e)
    }

    Rubro {
        titulo: "Canasta"
        plegable: false
        cuenta: panel.canasta.cosas.length || -1
        ayuda: "Arrastra un renglón a otra app. Los archivos originales no se mueven ni se borran."
        acciones: [{ texto: "Pegar", hacer: () => panel.pegar() }]
            .concat(panel.canasta.cosas.length > 0 ? [{ texto: "Vaciar", hacer: () => panel.canasta.quitar(panel.canasta.cosas) }] : [])
        Aparece { mostrar: panel.canasta.aviso !== ""; NotaCajon { text: panel.canasta.aviso; tono: "#ffcc22" } }
        Aparece {
            mostrar: panel.canasta.cosas.length === 0 || panel.recibe
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 96
                radius: 5
                color: Tema.barra.fondo
                border.width: 2
                border.color: panel.recibe ? Tema.barra.acento : Tema.barra.orilla
                Behavior on border.color { Tinte {} }
                Column {
                    anchors.centerIn: parent
                    width: parent.width - 32
                    spacing: 6
                    Icono { anchors.horizontalCenter: parent.horizontalCenter; text: "󱆁"; tam: "grande"; tono: panel.recibe ? Tema.barra.acento : Tema.barra.textoSuave }
                    Letra {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        osu: 14
                        tono: Tema.barra.contenido
                        text: panel.recibe ? "Suéltalo aquí" : "Arrastra aquí archivos, imágenes, texto o enlaces, o pégalos con Ctrl+V. Luego arrástralos a otra app."
                    }
                }
            }
        }
        Aparece {
            mostrar: panel.vivas.length > 1
            Renglon {
                icono: "󰒆"
                texto: "Todo junto"
                detalle: "Arrastra las " + panel.vivas.length + " cosas a la vez"
                pulsable: false
                Asa { dueno: panel.canasta; datos: () => panel.canasta.datos(panel.vivas) }
            }
        }
        Vivos {
            clave: c => c.id
            valores: panel.canasta.cosas
            Renglon {
                id: fila
                required property var modelData
                readonly property bool falta: panel.canasta.faltan.includes(modelData.id)
                readonly property bool imagen: modelData.tipo === "archivo" && /\.(png|jpe?g|webp|gif|bmp|svg|avif)$/i.test(modelData.valor)
                icono: modelData.tipo === "texto" ? "󰦨" : modelData.tipo === "enlace" ? "󰌷" : imagen ? "󰋩" : modelData.valor.endsWith("/") ? "󰉋" : "󰈔"
                texto: panel.canasta.nombre(modelData)
                detalle: falta ? "Ya no está en su carpeta" : modelData.tipo === "texto" ? "Texto" : modelData.tipo === "enlace" ? "Enlace" : modelData.propia ? "Copia guardada en la canasta"
                       : panel.canasta.ruta(modelData.valor).replace(/\/[^\/]+\/?$/, "") || "/"
                pulsable: false
                accesorios: BotonFila { icono: "󰅖"; texto: "Quitar de la canasta"; onPulsado: panel.canasta.quitar([fila.modelData]) }
                Foto {
                    x: 2; y: 2; width: 38; height: parent.height - 4
                    visible: fila.imagen && !fila.falta && status === Image.Ready
                    source: fila.imagen && !fila.falta ? fila.modelData.valor : ""
                    sourceSize.width: 96
                    radio: 4
                }
                Asa { enabled: !fila.falta; dueno: panel.canasta; datos: () => panel.canasta.datos([fila.modelData]) }
            }
        }
    }
}
