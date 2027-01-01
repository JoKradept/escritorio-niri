#version 440
// El arco de Perilla.qml con su riel y su brillo. Compilar tras cambiarlo:
//   qsb --qt6 -o arco.frag.qsb arco.frag      (paquete qt6-shadertools)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float lado;         // el cuadro que ocupa la perilla, sin el margen
    float margen;
    float radio;
    float grosor;
    float inicio;       // radianes, 0 a la derecha y creciendo como el reloj
    float giro;
    float redondo;      // puntas redondas
    float difuso;
    vec4 tono;
    vec4 riel;
    vec4 brillo;
};
float campana(float x) { return 0.5 - 0.5 * sign(x) * sqrt(1.0 - exp(-x * x * (1.2732 + 0.14 * x * x) / (1.0 + 0.14 * x * x))); }
float suave(float d) { return 0.55 * campana(d / (0.1414 * difuso)) + 0.45 * campana(d / (0.6364 * difuso)); }
void main() {
    vec2 p = qt_TexCoord0 * (lado + 2.0 * margen) - margen - lado * 0.5;
    float px = max(length(vec2(dFdx(p.x), dFdy(p.x))), 0.0001), r = length(p), fuera = abs(r - radio), medio = grosor * 0.5;
    // Angulo desde la mitad del arco: las dos puntas quedan iguales.
    float c = inicio + giro * 0.5, a = abs(atan(p.y * cos(c) - p.x * sin(c), p.x * cos(c) + p.y * sin(c))) - giro * 0.5;
    float d = fuera;                                            // al centro del trazo
    if (a > 0.0) {
        vec2 t = r * vec2(cos(min(a, 1.5708)), sin(min(a, 1.5708)));       // la punta, acostada
        d = a > 1.5708 ? length(p - radio * vec2(cos(c + giro * 0.5), sin(c + giro * 0.5))) : redondo > 0.5 ? length(t - vec2(radio, 0.0)) : max(length(vec2(max(abs(t.x - radio) - medio, 0.0), t.y)) + medio, 0.0);
        if (a > 1.5708) d = min(d, length(p - radio * vec2(cos(c - giro * 0.5), sin(c - giro * 0.5))));
    }
    vec4 o = brillo * (brillo.a > 0.0 ? suave(d - medio) - suave(d + medio) : 0.0);
    vec4 v = riel * clamp(0.5 - (fuera - medio) / px, 0.0, 1.0);
    o = v + o * (1.0 - v.a);
    v = tono * clamp(0.5 - (d - medio) / px, 0.0, 1.0);
    fragColor = (v + o * (1.0 - v.a)) * qt_Opacity;
}
