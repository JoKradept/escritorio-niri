import QtQuick
import qs.nucleo
import "util.js" as Util

// Pestana Equipo de la ficha: procesador, memoria, grafica, red y disco, con sus ultimos 10 minutos,
// y cuanto espacio queda en el almacenamiento.
Grid {
    id: equipo
    property var monitor
    readonly property var d: monitor.dato
    readonly property var b: monitor.barras
    readonly property var e: d?.espacio ?? null
    function gb(x) { return Math.round(x / 1073741824) + " GB"; }
    function pares(a, c) { return a.map((x, i) => [x, c[i] ?? 0]); }
    readonly property real ancho: (width - 2 * columnSpacing) / 3
    function parte(serie) { return i => monitor.cuando(i) + ": " + Math.round(100 * (serie[i] ?? 0)) + " %"; }

    columns: 3
    columnSpacing: 18
    rowSpacing: 9

    Medida { width: equipo.ancho; titulo: "CPU"; valor: equipo.d ? Math.round(100 * equipo.d.cpu) + " %" : "—"; extra: equipo.d?.temp ? equipo.d.temp + "°" : ""; valores: equipo.b.cpu; tono: Tema.rosa; rotulo: equipo.parte(equipo.b.cpu) }
    Medida { width: equipo.ancho; titulo: "MEMORIA"; valor: equipo.d ? Util.memoria(Math.round(equipo.d.ram)) : "—"; extra: equipo.d ? "de " + Math.round(equipo.d.ramTotal / 1024) : ""; valores: equipo.b.ram; tono: Tema.lima; rotulo: equipo.parte(equipo.b.ram) }
    Medida { width: equipo.ancho; titulo: "GPU"; valor: equipo.d?.gpu ? Math.round(100 * equipo.d.gpu.uso) + " %" : "—"; extra: equipo.d?.gpu ? Util.memoria(Math.round(equipo.d.gpu.vram)) + " · " + equipo.d.gpu.temp + "°" : ""; valores: equipo.b.gpu; tono: Tema.azul; rotulo: equipo.parte(equipo.b.gpu) }
    Medida {
        width: equipo.ancho
        titulo: "RED"
        valor: equipo.d ? "↓ " + Util.velocidad(equipo.d.baja) : "—"
        extra: equipo.d ? "↑ " + Util.velocidad(equipo.d.sube) : ""
        pares: equipo.pares(equipo.b.baja, equipo.b.sube)
        minimoTope: 100000          // sin trafico, que el ruido no llene la grafica
        tono: Tema.morado
        tono2: Tema.naranja
        rotulo: i => equipo.monitor.cuando(i) + ": ↓ " + Util.velocidad(equipo.b.baja[i]) + "  ↑ " + Util.velocidad(equipo.b.sube[i])
    }
    Medida {
        width: equipo.ancho
        titulo: "DISCO"
        valor: equipo.d ? "Lee " + Util.velocidad(equipo.d.lee) : "—"
        extra: equipo.d ? "escribe " + Util.velocidad(equipo.d.escribe) : ""
        pares: equipo.pares(equipo.b.lee, equipo.b.escribe)
        minimoTope: 1000000
        tono: Tema.exito
        tono2: Tema.amarillo
        rotulo: i => equipo.monitor.cuando(i) + ": lee " + Util.velocidad(equipo.b.lee[i]) + ", escribe " + Util.velocidad(equipo.b.escribe[i])
    }
    Medida {
        width: equipo.ancho
        titulo: "ALMACENAMIENTO"
        valor: equipo.e ? equipo.gb(equipo.e.usado) + " usados" : "—"
        extra: equipo.e ? "de " + equipo.gb(equipo.e.total) : ""
        lleno: equipo.e ? equipo.e.usado / equipo.e.total : 0
        tono: lleno > 0.9 ? Tema.rojo : lleno > 0.75 ? Tema.naranja : Tema.azul
    }
}
