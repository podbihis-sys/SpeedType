shader_type spatial;
uniform float shift = 0.0;
void fragment() { float s = fract(UV.x * 20.0 - shift); ALBEDO = mix(vec3(0.075, 0.05, 0.13), vec3(0.23, 0.18, 0.38), step(s, 0.19)); ROUGHNESS = 0.55; }
