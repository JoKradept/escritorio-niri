#version 440
// Fondo de PanelCarrusel.qml en una sola pieza: Panel, PanelSetBackground y TrianglesV2 de osu! (MIT).
// Compilar tras cambiarlo, con otro nombre: Qt guarda el shader por nombre y al recargar en vivo usaria el viejo.
//   qsb --qt6 -o panel2.frag.qsb panel2.frag      (paquete qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tamano;        // del panel; la pieza mide 6 mas por lado, para la sombra
    float pestana;      // ancho del lomo
    float difuso;       // de la orilla
    float baja;         // cuanto baja la sombra
    float velada;       // 1: con la sombra en diagonal de las canciones
    float tinteAncho;
    vec2 recorte;       // que parte de la foto se ve; 0: no hay
    vec4 lugar;         // del dibujo: centro y medidas; 0: no hay
    vec4 lomo;          // los colores llegan multiplicados por su alfa
    vec4 desde;
    vec4 hasta;
    vec4 tinte;         // de la izquierda a nada
    vec4 orilla;
    vec4 triTono;
    vec4 tri;           // cuantos, escala, grosor, velocidad
    float triVertical;  // 1: se desvanecen hacia abajo; 0: hacia la derecha
    float semilla;
    float t;            // segundos
};
layout(binding = 1) uniform sampler2D foto;
layout(binding = 2) uniform sampler2D dibujo;
vec2 q;
float px;

float lejos(vec2 p, float x) {      // distancia a un rectangulo de esquinas de 10 que va de x a la orilla derecha
    vec2 m = vec2(tamano.x - x, tamano.y) * 0.5, e = abs(p - vec2(x, 0.0) - m) - m + 10.0;
    return length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 10.0;
}
float cubre(float d) { return clamp(0.5 - d / px, 0.0, 1.0); }
vec4 sobre(vec4 abajo, vec4 arriba) { return arriba + abajo * (1.0 - arriba.a); }
float azar(float n) { return fract(sin(n * 12.9898 + semilla) * 43758.5453); }

// Suben derechos, cada uno a su paso; al salir por arriba vuelven por abajo en otro lugar. `a`: lo que tapa cada uno.
float triangulos(vec2 p, float ancho, float a) {
    float lado = 100.0 * tri.y, alto = lado * 0.866, libre = 1.0, vuelta = tamano.y + alto, suave = 1.5 * px / alto;
    for (int i = 0; i < int(tri.x); i++) {
        float n = float(i), v = 50.0 * tri.w * max(0.1, 0.5 + 0.16 * sqrt(-2.0 * log(1.0 - azar(n + 0.3))) * sin(6.2832 * azar(n + 0.6)));
        float va = t * v / vuelta + azar(n);
        vec2 u = vec2((p.x - azar(n + floor(va) * 7.0 + 0.9) * ancho) / lado + 0.5, (p.y - tamano.y + fract(va) * vuelta) / alto);
        u.x = 0.5 - abs(u.x - 0.5);
        float d = min(1.0 - u.y, dot(vec2(u.x, u.y - 1.0), vec2(0.8944, 0.4472)));
        if (d > 0.0) libre *= 1.0 - a * (d < suave ? smoothstep(0.0, suave, d) : 1.0 - smoothstep(0.0, suave, d - tri.z));
    }
    return 1.0 - libre;
}

void main() {
    q = qt_TexCoord0 * (tamano + 12.0) - 6.0;
    px = max(abs(dFdy(q.y)), 0.0001);
    vec2 p = vec2(q.x - pestana, q.y), m = vec2(tamano.x - pestana, tamano.y);
    vec2 uf = (p / m - 0.5) * recorte + 0.5, ud = (p - lugar.xy) / max(lugar.zw, vec2(0.001)) + 0.5;
    vec4 f = texture(foto, uf), i = texture(dibujo, ud);        // fuera de los if: dentro no hay derivadas
    float g = clamp(p.x / m.x, 0.0, 1.0);
    vec4 c = mix(desde, hasta, g);
    if (recorte.x > 0.0) c = sobre(c, f);
    if (lugar.z > 0.0 && all(greaterThan(ud, vec2(0.0))) && all(lessThan(ud, vec2(1.0)))) c = sobre(c, i);
    if (velada > 0.5) {
        float s = (p.x + 0.8 * p.y) / m.x;
        c = sobre(c, vec4(0.0, 0.0, 0.0, s < 0.4 ? 0.5 : s < 0.6 ? mix(0.5, 0.3, (s - 0.4) / 0.2) : s < 1.05 ? mix(0.3, 0.2, (s - 0.6) / 0.45) : 0.0));     // la esquina de abajo queda sin sombra
    }
    c = sobre(c, tinte * max(0.0, 1.0 - g / tinteAncho));
    if (tri.x > 0.5) {
        float a = triTono.a * (1.0 - (triVertical > 0.5 ? clamp(p.y / m.y, 0.0, 1.0) : g));
        c = sobre(c, vec4(triTono.rgb / max(triTono.a, 0.0001), 1.0) * triangulos(p, m.x, a));
    }
    float d = lejos(q, 0.0), dentro = cubre(d), s = clamp(1.0 - max(lejos(q - vec2(0.0, baja), 0.0), 0.0) / difuso, 0.0, 1.0);
    // Entre `dentro`: en el contorno que comparten, el cuerpo tapa todo y el lomo no se asoma como una raya clara.
    c = sobre(lomo, c * min(1.0, cubre(lejos(q, pestana)) / max(dentro, 0.001))) * dentro;
    fragColor = (c + orilla * s * s * (1.0 - dentro)) * qt_Opacity;
}
