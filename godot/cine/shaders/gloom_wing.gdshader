// Czernobog's folded wings (cine/sets/gloom.gd): thin leathery membrane, charcoal grey, with
// veins running along the finger bones and a faint grey glow where a back light comes through
// the thin parts. UV: x across a panel (0 at one bone, 1 at the next), y down its length.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 base_col : source_color = vec3(0.11, 0.105, 0.115);
uniform vec3 thin_col : source_color = vec3(0.3, 0.29, 0.32);
uniform vec3 sheen_col : source_color = vec3(0.42, 0.4, 0.46);
uniform vec3 rim_col : source_color = vec3(0.5, 0.5, 0.56);
uniform float rim_k = 0.9;
uniform vec3 glow_pos = vec3(0.0);
uniform vec3 glow_col : source_color = vec3(1.0, 0.16, 0.06);
uniform float glow_e = 0.0;
uniform float glow_r = 9.0;
uniform float shade = 0.0;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 uv = UV;
	float n1 = texture(noise, uv * vec2(2.0, 3.0)).r;
	float n2 = texture(noise, uv * vec2(9.0, 14.0) + 0.3).r;
	// veins: a few lines along the panel, branching a little
	float v = 0.0;
	for (int i = 1; i < 4; i++) {
		float x = float(i) / 4.0 + (n1 - 0.5) * 0.12 + sin(uv.y * 9.0 + float(i)) * 0.015;
		v = max(v, smoothstep(0.012, 0.0, abs(uv.x - x)) * smoothstep(0.0, 0.25, uv.y));
	}
	float edge = smoothstep(0.08, 0.0, min(uv.x, 1.0 - uv.x));     // thicker near the bones
	float thin = (1.0 - edge) * smoothstep(0.1, 0.9, uv.y);
	vec3 c = mix(base_col, base_col * 0.6, v * 0.8) * (0.85 + 0.3 * n2);
	c *= 1.0 - shade;
	ALBEDO = c;
	ROUGHNESS = 0.55 - 0.2 * n2;
	SPECULAR = 0.45;
	vec3 n = normalize(wn);
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.4);
	vec3 em = rim_col * fres * rim_k;
	em += sheen_col * pow(fres, 2.0) * 0.35 * (1.0 - shade);
	// back light coming through the thin skin
	em += thin_col * thin * 0.25 * (1.0 - v) * (0.6 + 0.4 * n1) * (1.0 - shade * 0.7);
	vec3 d = glow_pos - wp;
	float att = glow_r * glow_r / (dot(d, d) + glow_r * glow_r);
	em += glow_col * glow_e * att * att * (abs(dot(n, normalize(d))) * 0.8 + 0.2) * (c + 0.04) * (1.0 - shade);
	EMISSION = em;
}
