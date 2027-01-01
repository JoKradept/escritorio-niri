#version 440
// Fondo de FilaPuesto.qml en una sola pieza, sin imagenes intermedias. Compilar tras cambiarlo:
//   qsb --qt6 -o fila.frag.qsb fila.frag      (paquete qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tamano;        // de la fila; la pieza mide 2 mas por lado para que la orilla se suavice
    vec2 recorte;       // que parte de la portada se ve
    float anchoRango;
    float anchoNumero;
    float conPortada;
    float propia;
    float borde;
    vec4 base;          // los colores llegan multiplicados por su alfa
    vec4 centro;
    vec4 tapa0;
    vec4 tapa1;
    vec4 caja;
    vec4 rango;
    vec4 numero0;
    vec4 numero1;
    vec4 orilla;
};
layout(binding = 1) uniform sampler2D portada;
vec2 q;

float lejos(float x, float ancho) {      // distancia a un rectangulo de todo el alto con esquinas de 10
    vec2 m = vec2(ancho, tamano.y) * 0.5, e = abs(q - vec2(x, 0.0) - m) - m + 10.0;
    return length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 10.0;
}
float cubre(float d) { return clamp(0.5 - d / max(length(vec2(dFdx(d), dFdy(d))), 0.0001), 0.0, 1.0); }
vec4 sobre(vec4 abajo, vec4 arriba) { return arriba + abajo * (1.0 - arriba.a); }

void main() {
    q = qt_TexCoord0 * (tamano + 4.0) - 2.0;
    float w = tamano.x, todo = lejos(0.0, w);
    vec4 c = base;
    if (propia > 0.5) c = sobre(c, mix(vec4(0.4, 1.0, 0.8, 1.0), vec4(0.318, 0.639, 0.533, 1.0), clamp(q.x / 50.0, 0.0, 1.0)) * cubre(q.x - 50.0));

    float ancho = w - 30.0 - anchoNumero, dc = cubre(lejos(40.0, ancho));
    vec2 uv = vec2((q.x - 40.0) / ancho, q.y / tamano.y);
    vec4 m = centro;
    if (conPortada > 0.5) m = sobre(m, texture(portada, (uv - 0.5) * recorte + 0.5) * 0.5);
    m = sobre(m, mix(tapa0, tapa1, clamp(uv.x / 0.75, 0.0, 1.0)));
    m = sobre(m, caja * cubre(lejos(40.0, 52.0)));
    c = sobre(c, m * dc);

    float x = q.x - (w - anchoNumero), largo = anchoNumero - anchoRango;
    c = sobre(c, rango * clamp(x / (largo + 10.0), 0.0, 1.0));
    c = sobre(c, mix(numero0, numero1, clamp(x / largo, 0.0, 1.0)) * cubre(lejos(w - anchoNumero, largo)));
    if (borde > 0.0) c = sobre(c, orilla * (1.0 - cubre(todo + borde)));
    fragColor = c * cubre(todo) * qt_Opacity;
}
