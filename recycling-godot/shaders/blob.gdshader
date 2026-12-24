shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
// Weicher Kontaktschatten unter Hallen, Autos und Leuten
uniform vec2 size = vec2(1.0); uniform float edge = 1.0; uniform float strength = 0.4;
void fragment() { vec2 q = abs(UV - 0.5) * size - size * 0.5 + edge; float d = length(max(q, 0.0)) / edge; ALBEDO = vec3(0.07, 0.06, 0.16); ALPHA = strength * pow(clamp(1.0 - d, 0.0, 1.0), 1.4); }
