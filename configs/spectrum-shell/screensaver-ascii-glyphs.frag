#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float slots;
    vec2 grid;
    vec4 backgroundColor;
};
layout(binding = 1) uniform sampler2D cells;
layout(binding = 2) uniform sampler2D atlas;
void main() {
    vec2 position = qt_TexCoord0 * grid;
    vec4 value = texture(cells, (floor(position) + 0.5) / grid);
    float glyph = floor(value.a * 255.0 + 0.5);
    float ink = texture(atlas, vec2((glyph + fract(position.x)) / slots, fract(position.y))).a;
    // Un velo tenue del color detrás de cada símbolo une las celdas en una sola imagen.
    fragColor = vec4(mix(backgroundColor.rgb, value.rgb, 0.13 + 0.87 * ink), 1.0) * qt_Opacity;
}
