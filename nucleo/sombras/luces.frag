#version 440
// Las luces de PanelCarrusel.qml: se suman a lo que hay debajo (alfa 0), como las capas aditivas de osu!.
// Compilar tras cambiarlo, con otro nombre: Qt guarda el shader por nombre y al recargar en vivo usaria el viejo.
//   qsb --qt6 -o luces.frag.qsb luces.frag      (paquete qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tamano;
    vec4 raton;
    vec4 brillo;        // de nada a la mitad, en los cuatro quintos de la derecha
    float elegida;
    float destello;
};
void main() {
    vec2 q = qt_TexCoord0 * tamano, m = tamano * 0.5, e = abs(q - m) - m + 10.0;
    float d = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - 10.0;
    float g = clamp((qt_TexCoord0.x - 0.2) / 0.8, 0.0, 1.0);
    fragColor = vec4(raton.rgb + brillo.rgb * (g * 0.5 * elegida) + destello, 0.0) * clamp(0.5 - d / max(abs(dFdy(q.y)), 0.0001), 0.0, 1.0) * qt_Opacity;
}
