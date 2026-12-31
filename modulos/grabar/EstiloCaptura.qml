import QtQuick
import qs.nucleo

// Opciones de la herramienta en uso o del trazo elegido: grosor, colores, fuerza, letra, numero y sombra.
BarraFlotante {
    id: barra
    property var cap
    readonly property var e: cap.estilo
    readonly property bool hay: Object.keys(e).length > 0
    component Rotulo: Letra { anchors.verticalCenter: parent?.verticalCenter; leftPadding: 8; rightPadding: 2; osu: 15; tono: Tema.textoSuave }

    Rotulo { visible: barra.e.g !== undefined; text: "Trazo" }
    PasoCaptura { visible: barra.e.g !== undefined; valor: barra.e.g ?? 1; unidad: " px"; ayuda: "Grosor"; onCambiado: v => barra.cap.estilizar("g", v) }
    ColorCaptura { visible: barra.e.c !== undefined; cap: barra.cap; clave: "c"; nombre: "Color del trazo" }
    Rotulo { visible: barra.e.r !== undefined; text: "Relleno" }
    ColorCaptura { visible: barra.e.r !== undefined; cap: barra.cap; clave: "r"; nombre: "Color del relleno"; conNinguno: true }
    Rotulo { visible: barra.e.f !== undefined; text: "Fuerza" }
    PasoCaptura { visible: barra.e.f !== undefined; valor: barra.e.f ?? 1; minimo: 4; maximo: 60; ayuda: "Cuánto se tapa"; onCambiado: v => barra.cap.estilizar("f", v) }
    Rotulo { visible: barra.e.l !== undefined; text: "Letra" }
    PasoCaptura { visible: barra.e.l !== undefined; valor: barra.e.l ?? 20; minimo: 8; maximo: 200; unidad: " px"; ayuda: "Tamaño de la letra"; onCambiado: v => barra.cap.estilizar("l", v) }
    ColorCaptura { visible: barra.e.cl !== undefined; cap: barra.cap; clave: "cl"; nombre: "Color de la letra" }
    BotonCaptura { visible: barra.e.s !== undefined; icono: "󰘷"; texto: "Sombra"; marcado: barra.e.s === true; onPulsado: barra.cap.estilizar("s", !barra.e.s) }
    BotonCaptura { visible: barra.cap.elegido >= 0; icono: "󰆴"; texto: "Borrar"; ayuda: "Supr"; onPulsado: barra.cap.borrar() }
}
