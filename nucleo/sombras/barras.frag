#version 440
// Las barras de musica alrededor de la galleta (LogoVisualisation.cs): 200 barras por vuelta, cinco vueltas
// encimadas y corridas 72 grados. Compilar tras cambiarlo:
//   qsb --qt6 -o barras.frag.qsb barras.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float lado;         // del cuadro que se dibuja
    float radio;        // donde nacen
    float largo;        // de una barra llena
    mat4 b0; mat4 b1; mat4 b2; mat4 b3; mat4 b4; mat4 b5; mat4 b6; mat4 b7; mat4 b8; mat4 b9; mat4 b10; mat4 b11; mat4 b12;
};
// i en decimales: qsb tambien saca GLSL 120, que no tiene operaciones con enteros.
float pieza(mat4 m, float i) {
    vec4 c = i < 4.0 ? m[0] : i < 8.0 ? m[1] : i < 12.0 ? m[2] : m[3];
    float r = mod(i, 4.0);
    return r < 0.5 ? c.x : r < 1.5 ? c.y : r < 2.5 ? c.z : c.w;
}
float barra(float i) {
    float k = floor(i / 16.0), r = i - k * 16.0;
    if (k < 1.0) return pieza(b0, r);
    if (k < 2.0) return pieza(b1, r);
    if (k < 3.0) return pieza(b2, r);
    if (k < 4.0) return pieza(b3, r);
    if (k < 5.0) return pieza(b4, r);
    if (k < 6.0) return pieza(b5, r);
    if (k < 7.0) return pieza(b6, r);
    if (k < 8.0) return pieza(b7, r);
    if (k < 9.0) return pieza(b8, r);
    if (k < 10.0) return pieza(b9, r);
    if (k < 11.0) return pieza(b10, r);
    if (k < 12.0) return pieza(b11, r);
    return pieza(b12, r);
}
void main() {
    vec2 p = (qt_TexCoord0 - 0.5) * lado;
    float px = max(fwidth(p.x), 0.0001), r = length(p), suma = 0.0;
    if (r > radio - 2.0 && r < radio + largo) {
        const float paso = 6.2831853 / 200.0;
        float n = floor(atan(p.y, p.x) / paso + 0.5), a = n * paso;
        vec2 eje = vec2(cos(a), sin(a));
        float sube = dot(p, eje) - radio, lejos = abs(p.y * eje.x - p.x * eje.y);
        float ancho = clamp(0.5 + (radio * paso * 0.5 - lejos) / px, 0.0, 1.0);
        for (int j = 0; j < 5; j++) {
            float alto = barra(mod(n + 400.0 - float(j) * 40.0, 200.0)) * largo;
            if (alto > 1.0) suma += clamp(0.5 + (alto - sube) / px, 0.0, 1.0);
        }
        suma *= 0.2 * ancho;
    }
    fragColor = vec4(vec3(suma), 0.0) * qt_Opacity;     // alfa 0: se suma a lo de atras
}
