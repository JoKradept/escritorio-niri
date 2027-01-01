#version 440
// La sombra o el brillo de Sombra.qml, sin desenfocar una imagen. Compilar tras cambiarlo:
//   qsb --qt6 -o sombra.frag.qsb sombra.frag      (paquete qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tamano;        // de la figura, sin el margen
    float margen;
    float radio;
    float difuso;
    float grosor;       // 0: figura llena; si no, solo su orilla de este ancho
    vec4 tono;
};
// Cuanto tapa a la distancia d de la orilla: suma de dos campanas, medida contra el desenfoque de MultiEffect.
float campana(float x) { return 0.5 - 0.5 * sign(x) * sqrt(1.0 - exp(-x * x * (1.2732 + 0.14 * x * x) / (1.0 + 0.14 * x * x))); }
float suave(float d) { return 0.55 * campana(d / (0.1414 * difuso)) + 0.45 * campana(d / (0.6364 * difuso)); }
void main() {
    vec2 q = qt_TexCoord0 * (tamano + 2.0 * margen) - margen, m = tamano * 0.5, e = abs(q - m) - m + radio;
    float d = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - radio;
    fragColor = tono * (suave(d) - (grosor > 0.0 ? suave(d + grosor) : 0.0)) * qt_Opacity;
}
