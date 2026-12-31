import QtQuick
import QtQuick.Shapes
import qs.nucleo

// El fondo del menu principal de osu!: gris calido, lados oscuros hechos de triangulos rellenos y
// contornos: oscuros por todos lados y de color al centro (verde azulado abajo a la izquierda,
// naranja arriba a la derecha). Es fijo a proposito: moviendose gastaba 13-16 % de un nucleo.
Item {
    id: lienzo
    property string nombre: ""                          // cada nombre da su propio acomodo
    readonly property real u: height / 1080     // medidas pensadas para 1080 de alto
    readonly property real fuerza: Preferencias.leer("fondo.lineas", 1)      // ajustes > Fondo: 0 sin lineas de color

    // Azar fijo por pantalla: cada una tiene su acomodo y siempre es el mismo.
    function azar(sal) {
        let s = 7 + sal * 7919;
        for (const c of lienzo.nombre) s = (s * 31 + c.charCodeAt(0)) % 2147483647;
        const f = () => { s = (s * 48271) % 2147483647; return s / 2147483647; };
        for (let i = 0; i < 4; i++) f();
        return f;
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Tema.gris("#282225") }
            GradientStop { position: 1; color: Tema.gris("#150f13") }
        }
    }

    // Lados: una franja dentada en cada orilla y triangulos encimados. Con OddEvenFill lo que se
    // encima se alterna entre claro y oscuro, y la orilla queda dentada.
    Shape {
        anchors.fill: parent
        // Sin CurveRenderer: se equivoca con figuras que se cruzan. Es fijo: queda como imagen.
        layer.enabled: true
        layer.samples: 4
        ShapePath {
            strokeWidth: -1
            fillColor: Qt.rgba(0, 0, 0, 0.27)
            fillRule: ShapePath.OddEvenFill
            PathSvg {
                path: {
                    const w = lienzo.width, h = lienzo.height, u = lienzo.u, f = lienzo.azar(1), franja = 165 * u;
                    if (w <= 0) return "";
                    let t = "";
                    for (const lado of [0, 1]) {
                        const X = x => lado ? w - x : x;
                        // Orilla en sierra, a 60 grados como los triangulos: sale en diagonal y
                        // regresa derecho, o al reves.
                        let y = -40 * u, x = franja * (0.4 + f() * 0.6);
                        t += `M ${X(0)} ${y} L ${X(x)} ${y} `;
                        while (y < h) {
                            const dy = (90 + f() * 190) * u, dx = dy * 0.577, vuelve = franja * (0.25 + f() * 0.6);
                            if (f() < 0.5) t += `L ${X(x + dx)} ${y + dy} L ${X(vuelve)} ${y + dy} `;
                            else t += `L ${X(vuelve + dx)} ${y} L ${X(vuelve)} ${y + dy} `;
                            x = vuelve;
                            y += dy;
                        }
                        t += `L ${X(0)} ${y} Z `;
                        const n = 9;
                        for (let i = 0; i < n; i++) {
                            const l = (110 + f() * f() * 330) * u, a = l * 0.866 * (f() < 0.5 ? 1 : -1);
                            const x = franja + (f() - 0.45) * 230 * u, y = (i + f()) / n * h;
                            t += `M ${X(x)} ${y - a / 2} L ${X(x + l / 2)} ${y + a / 2} L ${X(x - l / 2)} ${y + a / 2} Z `;
                        }
                    }
                    return t;
                }
            }
        }
    }

    // Color de un contorno del centro segun donde esta.
    function mezcla(a, b, t) { return [0, 1, 2].map(i => a[i] + (b[i] - a[i]) * t); }
    function tinte(x, y) {
        const h = Math.max(0, Math.min(1, (x / width - 0.36) / 0.27)), v = Math.max(0, Math.min(1, (y / height - 0.2) / 0.55));
        const c = mezcla(mezcla([57, 94, 73], [132, 94, 46], h), mezcla([24, 97, 94], [67, 130, 119], h), v);
        const q = Tema.girar(Qt.rgba(c[0] / 255, c[1] / 255, c[2] / 255, 1));
        return fuerza > 1 ? Qt.lighter(q, fuerza) : Tema.alfa(q, fuerza);
    }

    Repeater {
        // El reparto es parejo a lo alto (i / n) para que no se junten todos.
        model: {
            const f = lienzo.azar(2), lista = [], oscuros = 24, vivos = 19;
            for (let i = 0; i < oscuros; i++)
                lista.push({ vivo: false, x: 0.08 + f() * 0.84, y: (i + f()) / oscuros, lado: 150 + f() * 270 });
            for (let i = 0; i < vivos; i++)
                lista.push({ vivo: true, x: 0.33 + f() * 0.38, y: (i + f()) / vivos, lado: 66 + f() * f() * 170 });
            return lista;
        }
        Shape {
            id: tri
            required property var modelData
            readonly property real lado: modelData.lado * lienzo.u
            readonly property real alto: lado * 0.866
            x: modelData.x * lienzo.width - lado / 2
            y: modelData.y * (lienzo.height + alto) - alto
            width: lado
            height: alto
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: (tri.modelData.vivo ? 2 : 2.5) * lienzo.u
                strokeColor: tri.modelData.vivo ? lienzo.tinte(tri.x + tri.lado / 2, tri.y + tri.alto / 2) : Qt.rgba(0, 0, 0, 0.3)
                fillColor: "transparent"
                joinStyle: ShapePath.MiterJoin
                PathSvg { path: `M ${tri.lado / 2} 0 L ${tri.lado} ${tri.alto} L 0 ${tri.alto} Z` }
            }
        }
    }
}
