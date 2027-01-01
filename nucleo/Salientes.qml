import QtQuick
import qs.nucleo

// Los que se quitan de una lista se quedan al final 200 ms, para irse con animacion (Carousel.expirePanel de osu!).
//   Salientes { id: s; lista: filas }     model: ScriptModel { values: s.mostradas; objectProp: "clave" }
// Un elemento se esta yendo si su `index` >= lista.length.
Timer {
    id: salientes
    property var lista: []
    property var mostradas: []
    onListaChanged: {
        const van = new Set(lista.map(f => f.clave)), idos = Movimiento.anima ? mostradas.filter(f => !van.has(f.clave)) : [];
        mostradas = idos.length ? lista.concat(idos) : lista;
        if (idos.length) restart(); else stop();
    }
    interval: Movimiento.ms(200)
    onTriggered: mostradas = lista
}
