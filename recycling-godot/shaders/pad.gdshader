shader_type spatial;
// Bodenplatten der Grundstücke: feste Farbe mit feiner Körnung nach Weltposition
uniform vec3 color : source_color = vec3(1.0);
uniform sampler2D grain : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { ALBEDO = color * texture(grain, wpos.xz * 0.12).rgb; ROUGHNESS = 0.95; }
