#version 440
// Fondo de FilaPuesto.qml en una sola pieza: BeatmapLeaderboardScore de osu!, con sus triangulos (TrianglesV2).
// Compilar tras cambiarlo, con otro nombre: Qt guarda el shader por nombre y al recargar en vivo usaria el viejo.
//   qsb --qt6 -o puesto.frag.qsb puesto.frag      (paquete qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tamano;        // de la fila; la pieza mide 2 mas por lado para que la orilla se suavice
    vec2 recorte;       // que parte de la portada se ve
    vec2 velo;          // transparencia arriba y abajo: la fila se desvanece en las orillas de la lista
    float conPortada;
    float propia;
    float semilla;
    float t;            // segundos, para los triangulos
    vec4 base;          // los cuatro, opacos
    vec4 centro;
    vec4 caja;
    vec4 rango;
};
layout(binding = 1) uniform sampler2D portada;
const float PUESTO = 40.0, DERECHA = 170.0, LETRA = 35.0, SESGO = 0.2;
vec2 q;
float px;

float lejos(float x, float ancho) {      // distancia a un rectangulo de todo el alto con esquinas de 10
    vec2 m = vec2(ancho, tamano.y) * 0.5, e = abs(q - vec2(x, 0.0) - m) - m + 10.0;
    return length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 10.0;
}
float cubre(float d) { return clamp(0.5 - d / max(length(vec2(dFdx(d), dFdy(d))), 0.0001), 0.0, 1.0); }
vec4 sobre(vec4 abajo, vec4 arriba) { return arriba + abajo * (1.0 - arriba.a); }
vec4 con(vec3 c, float a) { return vec4(c * a, a); }
float azar(float n) { return fract(sin(n * 12.9898 + semilla) * 43758.5453); }

// Seis triangulos de 100 de lado que suben derechos; al salir por arriba vuelven por abajo en otro lugar.
float triangulos(vec2 p) {
    float libre = 1.0, vuelta = tamano.y + 86.6, suave = 1.5 * px / 86.6;
    for (int i = 0; i < 6; i++) {
        float n = float(i), v = 35.0 * max(0.5, 0.5 + 0.16 * sqrt(-2.0 * log(1.0 - azar(n + 0.3))) * sin(6.2832 * azar(n + 0.6)));
        float va = t * v / vuelta + azar(n), sube = fract(va);
        vec2 u = vec2((p.x - azar(n + floor(va) * 7.0 + 0.9) * DERECHA) / 100.0 + 0.5, (p.y - tamano.y + sube * vuelta) / 86.6);
        u.x = 0.5 - abs(u.x - 0.5);
        float lado = dot(vec2(u.x, u.y - 1.0), vec2(0.8944, 0.4472)), d = min(1.0 - u.y, lado);
        if (d > 0.0) libre *= 1.0 - (d < suave ? smoothstep(0.0, suave, d) : 1.0 - smoothstep(0.0, suave, d - 0.02));
    }
    return 1.0 - libre;
}

void main() {
    q = qt_TexCoord0 * (tamano + 4.0) - 2.0;
    px = max(abs(dFdy(q.y)), 0.0001);
    float w = tamano.x, recto = q.x - SESGO * q.y;       // recto: lo que va dentro sin inclinarse
    vec4 c = base * 0.4;
    if (propia > 0.5) c = sobre(c, mix(vec4(0.4, 1.0, 0.8, 1.0), vec4(0.318, 0.639, 0.533, 1.0), q.x / PUESTO) * cubre(q.x - PUESTO - 10.0));

    // Centro: la portada va derecha, del 50 % a nada.
    float ancho = w - PUESTO - DERECHA;
    vec2 uv = vec2((recto - PUESTO + SESGO * tamano.y) / ancho, q.y / tamano.y);
    vec4 m = centro * 0.4;
    float g = clamp(uv.x, 0.0, 1.0);
    if (conPortada > 0.5) m = sobre(m, texture(portada, (uv - 0.5) * recorte + 0.5) * vec4(mix(vec3(1.0), vec3(0.133, 0.165, 0.153), g), 1.0) * mix(0.5, 0.004, g));
    else m = sobre(m, vec4(0.0, 0.0, 0.0, g > uv.y ? 0.05 * (1.0 - g) + 0.003 * uv.y : 0.05 + 0.325 * uv.y - 0.372 * g));    // sin portada, una sombra; osu! la reparte en dos triangulos
    // El cuadro de la imagen: la misma, grande y borrosa; el icono nitido va encima.
    vec4 cuadro = caja;
    if (conPortada > 0.5) cuadro = sobre(cuadro, texture(portada, (vec2(recto - PUESTO + SESGO * 25.0, q.y) / 50.0 - 0.5) / 1.1 + 0.5) * 0.6);
    m = sobre(m, cuadro * cubre(lejos(PUESTO, 50.0)));
    c = sobre(c, m * cubre(lejos(PUESTO, ancho)));

    // Derecha: el color del rango entra poco a poco, los triangulos, y encima la caja del numero.
    float x = q.x - w + DERECHA, caja0 = DERECHA - LETRA, dentro = cubre(lejos(w - DERECHA, caja0));
    if (x > 0.0) {
        float a = clamp(x / caja0, 0.0, 1.0), b = clamp((recto - w + DERECHA) / DERECHA, 0.0, 1.0);
        c = sobre(c, con(mix(base.rgb, rango.rgb, a), a));
        c = sobre(c, con(mix(base.rgb, rango.rgb / 1.2, b), b * triangulos(vec2(recto - w + DERECHA, q.y))));
        c = sobre(c, con(base.rgb, a * dentro));
        c = sobre(c, con(mix(base.rgb, rango.rgb, a), a * 0.5 * dentro));
    }
    fragColor = c * cubre(lejos(0.0, w)) * clamp(mix(velo.x, velo.y, q.y / tamano.y), 0.0, 1.0) * qt_Opacity;
}
