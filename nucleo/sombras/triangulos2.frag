#version 440
// Los triangulos de Triangulos.qml, ya recortados con esquinas redondas. Compilar tras cambiarlo:
//   qsb --qt6 -o triangulos2.frag.qsb triangulos2.frag      (paquete qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 tono;          // Qt lo manda ya multiplicado por su alfa
    vec4 tonoAbajo;     // del tono de arriba pasa a este
    vec2 tamano;
    vec3 va;            // cuanto ha subido cada capa, 0..1 de su paso
    float paso;
    float radio;
    float sesgo;        // deshace la inclinacion de la Forma que lo contiene
    float trazo;        // 0: rellenos; si no, ancho de la orilla
    float cuantos;
    mat4 t0; mat4 t1; mat4 t2; mat4 t3; mat4 t4; mat4 t5; mat4 t6; mat4 t7; mat4 t8; mat4 t9;
};
float libre = 1.0;      // lo que dejan pasar los que ya van encimados
vec2 p;
float px;
vec4 color;

// d: x (parte del ancho), y (parte del paso), lado, capa * 2 + fuerza
void uno(vec4 d) {
    if (d.z <= 0.0) return;
    float capa = floor(d.w / 2.0), fuerza = d.w - capa * 2.0, alto = d.z * 0.866;
    float sube = capa < 0.5 ? va.x : capa < 1.5 ? va.y : va.z;
    float x = abs(p.x - d.x * tamano.x), y = mod(p.y - (d.y - sube) * paso + 2.0, paso) - 2.0;
    float fuera = max(y - alto, (x * alto - y * d.z * 0.5) / d.z);
    float cubre = clamp(0.5 - (fuera - trazo * 0.5) / px, 0.0, 1.0);
    if (trazo > 0.0) cubre *= clamp(0.5 + (fuera + trazo * 0.5) / px, 0.0, 1.0);
    libre *= 1.0 - cubre * fuerza * color.a;
}
void cuatro(mat4 m) { uno(m[0]); uno(m[1]); uno(m[2]); uno(m[3]); }

void main() {
    vec2 q = qt_TexCoord0 * tamano;
    px = max(fwidth(q.y), 0.0001);
    color = mix(tono, tonoAbajo, qt_TexCoord0.y);
    p = vec2(q.x - sesgo * (q.y - tamano.y * 0.5), q.y);
    cuatro(t0);
    if (cuantos > 4.0) cuatro(t1);
    if (cuantos > 8.0) cuatro(t2);
    if (cuantos > 12.0) cuatro(t3);
    if (cuantos > 16.0) { cuatro(t4); cuatro(t5); cuatro(t6); cuatro(t7); cuatro(t8); cuatro(t9); }
    vec2 e = abs(q - tamano * 0.5) - tamano * 0.5 + radio;
    float borde = length(max(e, 0.0)) + min(max(e.x, e.y), 0.0) - radio;
    float dentro = radio > 0.0 ? clamp(0.5 - borde / px, 0.0, 1.0) : 1.0;
    fragColor = color / max(color.a, 0.0001) * (1.0 - libre) * dentro * qt_Opacity;
}
