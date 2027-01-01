#version 440
// La imagen de Foto.qml, que llena un rectangulo de esquinas redondas. Compilar tras cambiarlo:
//   qsb --qt6 -o foto.frag.qsb foto.frag      (paquete qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tamano;
    vec2 recorte;       // que parte de la imagen se ve; 0: no hay
    float radio;
    vec4 base;
};
layout(binding = 1) uniform sampler2D foto;
void main() {
    vec2 q = qt_TexCoord0 * tamano, m = tamano * 0.5, e = abs(q - m) - m + radio;
    float d = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - radio, px = max(length(vec2(dFdx(d), dFdy(d))), 0.0001);
    vec4 f = texture(foto, (qt_TexCoord0 - 0.5) * recorte + 0.5), c = base;
    if (recorte.x > 0.0) c = f + c * (1.0 - f.a);
    fragColor = c * (radio > 0.0 ? clamp(0.5 - d / px, 0.0, 1.0) : 1.0) * qt_Opacity;
}
