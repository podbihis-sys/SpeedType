shader_type spatial;
render_mode cull_back;
// Ein Material für alle Modelle. UV.x = Farbnummer, UV.y = Oberfläche. row = Farbreihe der Welt.
uniform sampler2D pal : source_color, filter_nearest, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float row = 5.0;
uniform float wall_id = -1.0; // Farbnummer der Hallenwand
uniform vec3 wall : source_color = vec3(1.0);
uniform float dirt = 0.0;      // Schmutz auf Fahrzeugen, bis zur Bürste bei dirt_x
uniform float dirt_x = 0.0;
uniform vec2 dirt_dir = vec2(1.0, 0.0); // Fahrtrichtung durch die Waschstraße
global uniform float day_glow;
varying vec3 wpos;
varying vec3 wnor;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wnor = normalize(MODEL_NORMAL_MATRIX * NORMAL); }
void fragment() {
	int kind = int(UV.y * 16.0);
	vec3 c = texture(pal, vec2(UV.x, (row + 0.5) / 8.0)).rgb;
	if (abs(UV.x * 512.0 - 0.5 - wall_id) < 0.4) c = wall;
	float rough = 0.72, metal = 0.0, spec = 0.4; vec3 glow = vec3(0.0);
	float up = smoothstep(0.6, 0.95, wnor.y), low = 1.0 - smoothstep(0.0, 0.25, wpos.y);
	float n = texture(noise, wpos.xz * 0.11).r, fine = texture(noise, wpos.xz * 0.9).r;
	if (kind == 1) { rough = 0.34; spec = 0.5; }
	else if (kind == 2) { rough = 0.3; metal = 0.45; }
	else if (kind == 3) { rough = 0.1; spec = 0.8; }
	else if (kind == 4) { glow = c * 0.9; }
	else if (kind == 5) { // Wasser
		float w = texture(noise, wpos.xz * 0.16 + TIME * vec2(0.012, 0.018)).r + texture(noise, wpos.xz * 0.23 - TIME * vec2(0.017, 0.008)).r;
		c = mix(c * 0.78, c * 1.12, smoothstep(0.7, 1.3, w)); c += vec3(0.22) * smoothstep(1.18, 1.4, w); rough = 0.12; spec = 0.7;
	} else if (kind == 6) { rough = 0.08; spec = 0.9; c = mix(c, vec3(0.55, 0.8, 1.0), 0.15) * (0.75 + 0.35 * smoothstep(-0.2, 0.5, sin(wpos.x * 1.7 + wpos.y * 2.6))); glow = vec3(1.0, 0.78, 0.4) * day_glow; }
	else if (kind == 7) { glow = c * (0.25 + day_glow); }
	else if (kind == 8) { // gemähte Wiese in Streifen
		c *= 0.97 + 0.05 * smoothstep(-0.25, 0.25, sin((wpos.x + wpos.z) * 1.1)) + (n - 0.5) * 0.14 + (fine - 0.5) * 0.16; rough = 0.95; spec = 0.1;
	} else if (kind == 9) { c *= 0.9 + n * 0.2 + (fine - 0.5) * 0.14; rough = 0.95; spec = 0.1; }
	if (kind == 0 && up > 0.5) c *= 1.0 + (fine - 0.5) * 0.1 * low + (n - 0.5) * 0.12 * low;
	if (dirt > 0.0) { // vor der Bürste schlammig, danach blank
		float mud = dirt * (1.0 - smoothstep(dirt_x - 0.25, dirt_x + 0.25, dot(wpos.xz, dirt_dir)));
		float spots = 0.62 + 0.38 * smoothstep(0.35, 0.6, texture(noise, vec2(wpos.y, wpos.z) * 0.45).r);
		c = mix(c, vec3(0.2, 0.115, 0.05) * (0.8 + fine * 0.5), mud * spots * 0.96); rough = mix(0.16, 1.0, mud); spec = mix(0.8, 0.1, mud); glow *= 1.0 - mud; metal *= 1.0 - mud;
	}
	// Weiche Abdunklung am Boden, ohne teure Berechnung
	c *= mix(mix(0.66, 1.0, smoothstep(-0.05, 1.1, wpos.y)), 1.0, up);
	// Langsam ziehende Wolkenschatten
	c *= 1.0 - 0.13 * smoothstep(0.52, 0.66, texture(noise, wpos.xz * 0.012 + TIME * vec2(0.004, 0.002)).r);
	ALBEDO = c; ROUGHNESS = rough; METALLIC = metal; SPECULAR = spec;
	EMISSION = glow + c * 0.16 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
}
