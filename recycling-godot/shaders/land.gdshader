shader_type spatial;
render_mode cull_back;
// Landschaft, Straßen und Häuser: Farbe je Ecke, UV.x = Oberfläche (0 matt, 1 Wasser, 2 Wiese/Boden, 3 Fenster, 4 leuchtet, 5 Asphalt, 6 Eis)
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float dim = 0.0; // unvermietetes Haus: blasser
global uniform float day_glow;
varying vec3 wpos;
varying vec3 wnor;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnor = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	int kind = int(UV.x + 0.5); vec3 c = COLOR.rgb; float rough = 0.8, spec = 0.3; vec3 glow = vec3(0.0);
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wpos.xz; float n = mix(texture(noise, wpos.xz * 0.031).r, texture(noise, q * 0.0127).r, 0.5), fine = mix(texture(noise, q * 0.21).r, texture(noise, wpos.xz * 0.37).r, 0.4); // zwei gedrehte Lagen, damit man keine Kacheln sieht
	if (kind == 1) {
		float w = texture(noise, wpos.xz * 0.13 + TIME * vec2(0.012, 0.018)).r + texture(noise, wpos.xz * 0.19 - TIME * vec2(0.017, 0.008)).r;
		c = mix(c * 0.8, c * 1.12, smoothstep(0.7, 1.3, w)); c += vec3(0.2) * smoothstep(1.2, 1.4, w); rough = 0.12; spec = 0.7;
	} else if (kind == 2) { c *= 0.84 + n * 0.32 + (fine - 0.5) * 0.1; rough = 0.95; spec = 0.1; }
	else if (kind == 3) { rough = 0.1; spec = 0.8; c *= 0.8 + 0.3 * smoothstep(-0.2, 0.5, sin((wpos.x + wpos.z) * 1.7 + wpos.y * 2.6)); glow = vec3(1.0, 0.78, 0.4) * day_glow; }
	else if (kind == 4) { glow = c * (0.3 + day_glow); }
	else if (kind == 5) { c *= 0.95 + (fine - 0.5) * 0.12; rough = 0.9; spec = 0.15; }
	else if (kind == 6) { c *= 0.92 + 0.2 * smoothstep(0.45, 0.6, texture(noise, wpos.xz * vec2(0.05, 0.3)).r); rough = 0.08; spec = 0.8; }
	c = mix(c, vec3(dot(c, vec3(0.35, 0.5, 0.15))) * vec3(1.05, 1.0, 0.92), dim);
	float up = smoothstep(0.6, 0.95, wnor.y); c *= mix(mix(0.72, 1.0, smoothstep(-0.05, 1.0, wpos.y)), 1.0, up);
	c *= 1.0 - 0.13 * smoothstep(0.52, 0.66, texture(noise, wpos.xz * 0.012 + TIME * vec2(0.004, 0.002)).r);
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = spec; EMISSION = glow + c * 0.12 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
}
