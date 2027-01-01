import QtQuick
import qs.nucleo

// Triangulos que suben, el fondo tipico de osu!. Rellenos, cada uno mas o menos marcado, como en sus
// ventanas y botones; con `relleno: false`, solo la orilla, como en la seleccion de canciones.
// Con `mover` suben despacio, en tres capas a distinta velocidad: los grandes van mas rapido.
// `semilla` (texto) decide el acomodo: el mismo texto da siempre el mismo dibujo.
// Se recorta solo, con esquinas de `radio`. No meterlo en ClippingRectangle ni en un layer: con algo que se
// mueve, Qt dibuja la ventana dos veces por paso. Lo pinta la grafica en una sola pieza (sombras/).
ShaderEffect {
    id: tri

    property string semilla: ""
    property color tono: Tema.texto
    property color tonoAbajo: tono          // en la orilla de abajo
    property bool mover: false
    property bool relleno: true
    property int cantidad: 7                // hasta 40
    property real vuelta: 14000             // ms en recorrer su propio alto
    property var lados: [100, 70, 45]       // de cada capa, mas hasta `varia`
    property real varia: 30
    property var demoras: [0.8, 1.15, 1.7]  // vueltas que tarda cada capa en recorrer un paso
    property real reloj: ritmo.t            // ms; con uno propio, `mover` sobra (ver Logo)
    property real radio: 0
    property real sesgo: 0                  // dentro de una Forma: su inclinacion, para que salgan derechos

    fragmentShader: Qt.resolvedUrl("sombras/triangulos2.frag.qsb")
    // Rellenos, si en un paso ni avanzan medio punto, con la mitad se ven igual. Las lineas no: se notan a saltos.
    Ritmo { id: ritmo; cada: tri.relleno && tri.paso / (tri.vuelta * 0.8) * Pulso.cada < 0.5 ? 2 : 1; activo: tri.mover && tri.visible && (tri.Window.window?.visible ?? false) }

    // El dibujo se repite cada `paso` de alto para que al dar la vuelta no se note.
    readonly property real paso: Math.max(140, height * 2)
    readonly property vector2d tamano: Qt.vector2d(width, height)
    readonly property vector3d va: Qt.vector3d(reloj / (vuelta * demoras[0]) % 1, reloj / (vuelta * demoras[1]) % 1, reloj / (vuelta * demoras[2]) % 1)
    property real trazo: relleno ? 0 : 1.2
    readonly property real cuantos: lista.length

    // x como parte del ancho, y como parte del paso, lado, y capa * 2 + que tan marcado va.
    readonly property var lista: {
        const todos = [];
        for (let capa = 0; capa < 3; capa++) {
            let s = 7 + capa * 101;
            for (const c of semilla) s = (s * 31 + c.charCodeAt(0)) % 2147483647;
            const azar = () => { s = (s * 48271) % 2147483647; return s / 2147483647; };
            for (let i = 0; i < 3; i++) azar();     // semillas parecidas empiezan parecido
            const n = Math.ceil((cantidad - capa) / 3);
            for (let i = 0; i < n; i++) {
                const lado = lados[capa] + azar() * varia, x = (i * 3 + capa + azar()) / cantidad, y = (i + azar()) / n;
                todos.push([x, y, lado, capa * 2 + (relleno ? 0.35 + 0.65 * ((i * 0.618 + capa * 0.37 + x) % 1) : 1)]);
            }
        }
        return todos;
    }
    readonly property matrix4x4 nada: Qt.matrix4x4(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
    function cuatro(i) {        // cuatro triangulos, uno por columna
        if (i * 4 >= lista.length) return nada;
        const d = k => lista[i * 4 + k] ?? [0, 0, 0, 0], a = d(0), b = d(1), c = d(2), e = d(3);
        return Qt.matrix4x4(a[0], b[0], c[0], e[0], a[1], b[1], c[1], e[1], a[2], b[2], c[2], e[2], a[3], b[3], c[3], e[3]);
    }
    readonly property matrix4x4 t0: cuatro(0)
    readonly property matrix4x4 t1: cuatro(1)
    readonly property matrix4x4 t2: cuatro(2)
    readonly property matrix4x4 t3: cuatro(3)
    readonly property matrix4x4 t4: cuatro(4)
    readonly property matrix4x4 t5: cuatro(5)
    readonly property matrix4x4 t6: cuatro(6)
    readonly property matrix4x4 t7: cuatro(7)
    readonly property matrix4x4 t8: cuatro(8)
    readonly property matrix4x4 t9: cuatro(9)
}
