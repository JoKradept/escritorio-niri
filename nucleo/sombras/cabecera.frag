#version 440
// El fondo de la cabecera de los detalles de un aviso (Notificacion.qml). Compilar tras cambiarlo:
//   qsb --qt6 -o cabecera.frag.qsb cabecera.frag      (paquete qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 tamano;
    vec2 recorte;       // que parte de la imagen se ve; 0: no hay
    float sesgo;        // donde empieza la orilla izquierda arriba
    float cae;          // cuanto se corre esa orilla por cada punto hacia abajo
    vec4 tono0;
    vec4 tono1;
};
layout(binding = 1) uniform sampler2D foto;
void main() {
    vec2 q = qt_TexCoord0 * tamano;
    float d = sesgo - cae * q.y - q.x, px = max(length(vec2(dFdx(d), dFdy(d))), 0.0001);
    vec4 c = mix(tono0, tono1, qt_TexCoord0.x), f = texture(foto, (qt_TexCoord0 - 0.5) * recorte + 0.5) * 0.35;
    if (recorte.x > 0.0) c = f + c * (1.0 - f.a);
    c.rgb *= 1.0 - 0.45 * clamp((qt_TexCoord0.y - 0.35) / 0.65, 0.0, 1.0);
    fragColor = c * clamp(0.5 - d / px, 0.0, 1.0) * qt_Opacity;
}
