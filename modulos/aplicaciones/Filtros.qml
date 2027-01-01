import QtQuick
import qs.nucleo

// Buscador y filtros de arriba a la derecha (FilterControl).
Item {
    id: filtros
    property var v
    property alias texto: buscador.texto
    property alias teclas: buscador.antes
    signal aceptado
    function enfocar() { buscador.enfocar(); }

    readonly property real k: Tema.inclinacion
    readonly property real ancho: v.colDer - 45
    readonly property real izq: width + 7 - ancho               // orillas en y = 0
    readonly property real der: width + 7
    function izqEn(y) { return izq - k * y; }
    height: 174
    transform: Translate { x: entra.corrida }
    opacity: entra.opacidad
    Llegada { id: entra; distancia: 150; respuesta: 0.5; freno: 1 }
    Component.onCompleted: entra.entrar(0)

    Cuna { volteada: true; y: -12; height: parent.height + 12; x: filtros.izqEn(y + height / 2) - 3; width: filtros.ancho + 60 }
    MouseArea { x: filtros.izqEn(87); width: parent.width; height: parent.height; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton }

    Buscador {
        id: buscador
        x: filtros.izqEn(y + height / 2)
        y: 47
        width: filtros.ancho
        height: 54
        conBorde: false
        pista: "buscar…"
        detalle: filtros.v.modoEmojis ? "emojis" : filtros.v.cuenta ? "cuenta" : filtros.v.cuantas === 1 ? "1 aplicación" : filtros.v.cuantas + " aplicaciones"
        onAceptado: filtros.aceptado()
    }
    Rango {
        y: 106
        x: filtros.izqEn(y + height / 2)
        height: 30
        width: filtros.ancho - ocultas.width - 5
        activeFocusOnTab: false
        etiqueta: "Veces abierta"
        unidad: "veces"
        minimo: 0
        maximo: Math.max(10, filtros.v.masUsos)
        paso: 1
        decimales: 0
        colores: Tema.estrellas.map(c => [c[0] / 7.7 * maximo, c[1]])
        desde: filtros.v.desde
        hasta: Math.min(maximo, filtros.v.hasta)
        onMovido: (a, b) => { filtros.v.desde = a; filtros.v.hasta = b >= maximo ? Infinity : b; filtros.v.enfocar(); }
    }
    Boton {
        id: ocultas
        y: 106
        height: 30
        x: filtros.der - filtros.k * (y + 15) - width
        texto: "Mostrar ocultas"
        alternable: true
        marcado: filtros.v.conOcultas
        activeFocusOnTab: false
        onPulsado: { filtros.v.conOcultas = !filtros.v.conOcultas; filtros.v.enfocar(); }
    }
    Row {
        y: 141
        x: filtros.izqEn(y + 15)
        spacing: 6
        Selector {
            titulo: "Ordenar"
            implicitHeight: 30
            anchoTotal: 192
            escala: filtros.v.u
            opciones: [{ valor: "usos", texto: "Más usadas" }, { valor: "reciente", texto: "Recientes" }, { valor: "nombre", texto: "Nombre" }]
            valor: filtros.v.orden
            onElegido: x => filtros.v.ponerOrden(x)
        }
        Selector {
            titulo: "Agrupar"
            implicitHeight: 30
            anchoTotal: 204
            escala: filtros.v.u
            opciones: [{ valor: "no", texto: "Sin agrupar" }, { valor: "categoria", texto: "Por categoría" }, { valor: "letra", texto: "Por letra" }]
            valor: filtros.v.agrupar
            onElegido: x => filtros.v.ponerGrupo(x)
        }
        Selector {
            titulo: "Colección"
            implicitHeight: 30
            anchoTotal: filtros.ancho - 192 - 204 - 12
            escala: filtros.v.u
            opciones: [{ valor: "", texto: "Todas" }, { valor: "favoritas", texto: "Favoritas" }, { valor: "abiertas", texto: "Abiertas" }, { valor: "nuevas", texto: "Sin usar" }]
            valor: filtros.v.coleccion
            onElegido: x => { filtros.v.coleccion = x; filtros.v.enfocar(); }
        }
    }
}
