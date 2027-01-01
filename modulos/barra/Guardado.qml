import QtQuick
import QtQuick.Layouts
import qs.nucleo

// Ventanita de la canasta: capturar y grabar, lo guardado (ver Canasta) y lo ultimo copiado. Se suelta en cualquier parte
// de ella, y cada renglon se arrastra a otra app. Al capturar se avisa con `cerrar`: la ventanita y la barra se van antes
// (el modulo grabar espera), asi no salen en la foto.
Cajon {
    id: panel

    seccion: "grabar"

    property var canasta
    property var niri
    property var tel
    signal cerrar
    readonly property var copiado: Paneles.portapapeles
    readonly property bool recibe: zona.containsDrag        // para Tablero: no se cierra
    readonly property var vivas: canasta.cosas.filter(c => !canasta.faltan.includes(c.id))

    function pegar() { canasta.pegar(); }       // Ctrl+V (lo llama Tablero)
    Component.onCompleted: { canasta.aviso = ""; tel.dicho = ""; tel.error = ""; canasta.revisar(); }
    DropArea {
        id: zona
        parent: panel
        anchors.fill: parent
        onEntered: e => { e.accepted = panel.canasta.sirve(e); }
        onDropped: e => {
            if (panel.alTelefono) panel.canasta.recibir(e, (urls, texto) => { if (urls.length > 0) panel.tel.enviar(urls); else panel.tel.enviarTexto(texto); });
            else panel.canasta.recibir(e);
        }
    }
    // Una sola zona que recibe; cual de las dos se ilumina lo dice donde va el raton.
    readonly property bool alTelefono: recibe && tel.conectado && zona.drag.y >= zTelefono.mapToItem(zona, 0, 0).y && zona.drag.y < zTelefono.mapToItem(zona, 0, zTelefono.height).y
    Aparece {
        mostrar: panel.recibe && panel.tel.conectado
        Item { implicitHeight: 2 }
        ZonaSoltar { icono: "󱆁"; texto: "Guardar en la canasta"; encima: !panel.alTelefono }
        ZonaSoltar { id: zTelefono; icono: "󰄜"; texto: "Enviar a " + (panel.tel.actual?.nombre ?? "tu teléfono"); encima: panel.alTelefono }
    }
    Aparece { mostrar: panel.tel.dicho !== "" || panel.tel.error !== ""; NotaCajon { text: panel.tel.error || panel.tel.dicho; tono: panel.tel.error !== "" ? "#ffcc22" : Tema.exito } }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 6
        spacing: 6
        Herramienta { icono: "󰆞"; texto: "Capturar"; onPulsado: { panel.cerrar(); Paneles.llamar("grabar", "tomar", "seccion"); } }
        Herramienta {
            readonly property bool graba: Paneles.grabando !== null
            icono: graba ? "󰓛" : "󰕧"
            texto: graba ? "Detener" : "Grabar"
            tono: graba ? Tema.rojo : Tema.texto
            onPulsado: { if (!graba) panel.cerrar(); Paneles.llamar("grabar", "alternar"); }
        }
        Herramienta { visible: panel.copiado !== null; icono: "󰅌"; texto: "Ver copiado"; onPulsado: { panel.cerrar(); Paneles.llamar("portapapeles", "abrir"); } }
    }
    Grabando { niri: panel.niri }

    Rubro {
        titulo: "Guardado"
        plegable: false
        cuenta: panel.canasta.cosas.length || -1
        ayuda: "Arrastra un renglón a otra app. Los archivos originales no se mueven ni se borran."
        acciones: [{ texto: "Pegar", hacer: () => panel.pegar() }]
            .concat(panel.canasta.cosas.length > 0 ? [{ texto: "Vaciar", hacer: () => panel.canasta.quitar(panel.canasta.cosas) }] : [])
        Aparece { mostrar: panel.canasta.aviso !== ""; NotaCajon { text: panel.canasta.aviso; tono: "#ffcc22" } }
        Aparece {
            mostrar: panel.recibe ? !panel.tel.conectado : panel.canasta.cosas.length === 0
            ZonaSoltar {
                icono: "󱆁"
                encima: panel.recibe
                texto: panel.recibe ? "Suéltalo aquí" : "Arrastra aquí archivos, imágenes, texto o enlaces, o pégalos con Ctrl+V. Luego arrástralos a otra app."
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
                accesorios: [
                    BotonFila {
                        visible: panel.tel.conectado && !fila.falta
                        icono: "󰕒"; texto: "Enviar a " + (panel.tel.actual?.nombre ?? "")
                        onPulsado: if (fila.modelData.tipo === "texto") panel.tel.enviarTexto(fila.modelData.valor); else panel.tel.enviar([fila.modelData.valor])
                    },
                    BotonFila { icono: "󰅖"; texto: "Quitar de la canasta"; onPulsado: panel.canasta.quitar([fila.modelData]) }
                ]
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

    Rubro {
        mostrar: (panel.copiado?.cosas.length ?? 0) > 0
        titulo: "Último copiado"
        plegable: false
        ayuda: "Clic para copiarlo otra vez, o arrástralo a otra app."
        Vivos {
            clave: c => c.clave
            valores: panel.copiado?.cosas.slice(0, 3) ?? []
            Renglon {
                id: copia
                required property var modelData
                readonly property var dice: panel.copiado.resumen(modelData)
                property bool hecho: false
                icono: dice.icono
                texto: dice.texto
                detalle: hecho ? "Copiado" : dice.detalle
                onPulsada: { panel.copiado.copiar(modelData); hecho = true; }
                Foto {
                    x: 2; y: 2; width: 38; height: parent.height - 4
                    visible: copia.modelData.tipo === "imagen" && status === Image.Ready
                    source: copia.modelData.tipo === "imagen" ? panel.canasta.aUrl(copia.modelData.archivo) : ""
                    sourceSize.width: 96
                    radio: 4
                }
                Asa { dueno: panel.canasta; datos: () => panel.copiado.paraLlevar(copia.modelData) }
            }
        }
    }
}
