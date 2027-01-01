#version 440
// Fondo de TarjetaImagen.qml en una sola pieza, sin imagenes intermedias. Compilar tras cambiarlo:
//   qsb --qt6 -o tarjeta.frag.qsb tarjeta.frag      (paquete qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tamano;        // de la tarjeta; la pieza mide 2 mas por lado para que la orilla se suavice
    vec2 recorte;       // que parte de la imagen se ve; 0: no hay
    vec4 lugar;         // del dibujo: centro y medidas; 0: no hay
    vec2 oscuro;        // de la sombra en diagonal, sus dos primeros tramos
    vec4 base;          // los colores llegan multiplicados por su alfa
    vec4 luz;
};
layout(binding = 1) uniform sampler2D foto;
layout(binding = 2) uniform sampler2D dibujo;

float cubre(float d) { return clamp(0.5 - d / max(length(vec2(dFdx(d), dFdy(d))), 0.0001), 0.0, 1.0); }
vec4 sobre(vec4 abajo, vec4 arriba) { return arriba + abajo * (1.0 - arriba.a); }

void main() {
    vec2 q = qt_TexCoord0 * (tamano + 4.0) - 2.0, m = tamano * 0.5, e = abs(q - m) - m + 10.0;
    float d = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 10.0;
    vec4 c = base;
    vec4 f = texture(foto, (q / tamano - 0.5) * recorte + 0.5);
    if (recorte.x > 0.0) c = sobre(c, f);
    vec2 u = (q - lugar.xy) / max(lugar.zw, vec2(0.001)) + 0.5;
    vec4 i = texture(dibujo, u);
    if (lugar.z > 0.0 && all(greaterThan(u, vec2(0.0))) && all(lessThan(u, vec2(1.0)))) c = sobre(c, i);
    float g = clamp((q.x + 0.8 * q.y) / (tamano.x * 1.1), 0.0, 1.0);
    float s = g < 0.38 ? mix(oscuro.x, oscuro.y, g / 0.38) : g < 0.57 ? mix(oscuro.y, 0.3, (g - 0.38) / 0.19) : mix(0.3, 0.2, (g - 0.57) / 0.43);
    c = sobre(c, vec4(0.0, 0.0, 0.0, s));
    c = sobre(c, luz);
    fragColor = c * cubre(d) * qt_Opacity;
}
