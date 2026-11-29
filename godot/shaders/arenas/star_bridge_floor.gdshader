// Star Bridge deck (art pass): dark glass panels over open space. The stars
// and nebula are looked up along the view ray (cheap fake transparency), the
// panels have bevelled glowing seams, grazing angles catch the sky, and a cyan
// pulse runs along the seams toward the castle. Lamp pools as the kit floor.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 glass : source_color = vec3(0.05, 0.06, 0.16);
uniform vec3 frost : source_color = vec3(0.16, 0.17, 0.34);
uniform vec3 seam_col : source_color = vec3(0.35, 0.85, 1.0);
uniform vec3 neb_a : source_color = vec3(0.7, 0.25, 0.85);
uniform vec3 neb_b : source_color = vec3(0.15, 0.5, 0.95);
uniform vec3 sky_col : source_color = vec3(0.3, 0.22, 0.6);
uniform vec3 edge_gold : source_color = vec3(1.0, 0.72, 0.3);
uniform vec2 deck = vec2(10.25, 4.3);
uniform vec2 deck_c = vec2(0.0, -0.6);
uniform vec4 glow_pts[12];
uniform int glow_count = 0;
uniform float glow_energy = 1.2;
uniform vec3 glow_col : source_color = vec3(1.0, 0.75, 0.35);
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	vec2 g = wpos.xz / vec2(1.6, 1.0);
	vec2 gi = floor(g); vec2 gf = fract(g);
	float ex = min(gf.x, 1.0 - gf.x) * 1.6; float ez = min(gf.y, 1.0 - gf.y);
	float e = min(ex, ez);
	float id = hash(gi);
	// space below, seen through each panel with a tiny per-panel refraction
	vec3 d = normalize(v + vec3((id - 0.5) * 0.03, 0.0, (hash(gi + 3.1) - 0.5) * 0.03));
	vec2 sg = vec2(atan(d.x, d.z) * 70.0, d.y * 110.0);
	vec2 cell = floor(sg); float s = hash(cell);
	float star = step(0.965, s) * smoothstep(0.45, 0.0, length(fract(sg) - 0.5)) * (0.6 + 0.4 * sin(TIME * (1.0 + s * 3.0) + s * 50.0));
	vec2 sg2 = vec2(atan(d.x, d.z) * 24.0, d.y * 38.0);
	float s2 = hash(floor(sg2) + 7.0);
	float big = step(0.985, s2) * smoothstep(0.35, 0.0, length(fract(sg2) - 0.5));
	vec2 nuv = vec2(atan(d.x, d.z) * 0.32, d.y * 0.55);
	float n = texture(noise_tex, nuv * 1.4 + 0.2).r;
	float n2 = texture(noise_tex, nuv * 3.3 + 0.6).r;
	vec3 space = mix(neb_a, neb_b, n2) * smoothstep(0.42, 0.85, n) * 0.55 + vec3(0.9, 0.95, 1.0) * (star * 1.6 + big * 2.6);
	// the fight lane is frosted a little so feet and shadows sit on something
	float lane = (1.0 - smoothstep(1.0, 2.4, abs(wpos.z - 0.15))) * (1.0 - smoothstep(4.5, 8.0, abs(wpos.x)));
	float fres = pow(1.0 - abs(v.y), 4.0);
	vec3 alb = mix(glass, frost, lane * 0.65 + 0.15 * id);
	// bevelled panel edges: a dark gap, a bright lip, a soft slope
	float gap = 1.0 - smoothstep(0.012, 0.03, e);
	float lip = (1.0 - smoothstep(0.03, 0.06, e)) * (1.0 - gap);
	float slope = 1.0 - smoothstep(0.03, 0.16, e);
	// a cyan pulse travelling along the seams toward the castle
	float ph = fract(wpos.z * 0.09 + TIME * 0.32 + hash(vec2(gi.x, 0.0)) * 0.15);
	float band = smoothstep(0.0, 0.04, ph) * (1.0 - smoothstep(0.04, 0.22, ph));
	vec3 em = space * (1.0 - fres * 0.7) * (1.0 - lane * 0.45) * (1.0 - gap);
	em += seam_col * (gap * (0.55 + 3.0 * band) + lip * (0.25 + 1.2 * band));
	em += sky_col * fres * 0.35;
	// warm gold underglow toward the deck rim
	float rim = length((wpos.xz - deck_c) / deck);
	em += edge_gold * smoothstep(0.82, 1.0, rim) * 0.35;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		vec4 gp = glow_pts[i];
		float dd = distance(wpos + vec3(0.0, 0.0, 12.0), gp.xyz);
		float a = clamp(1.0 - dd / gp.w, 0.0, 1.0);
		glow += vec3(a * a);
	}
	ALBEDO = alb;
	ROUGHNESS = mix(0.12, 0.45, lane * 0.6);
	SPECULAR = 0.6;
	vec2 tilt = vec2(gf.x < 0.5 ? 1.0 : -1.0, gf.y < 0.5 ? 1.0 : -1.0) * slope * 0.5;
	tilt *= vec2(step(ex, ez), step(ez, ex));
	NORMAL_MAP = normalize(vec3(-tilt.x, -tilt.y, 1.0)) * 0.5 + 0.5;
	EMISSION = em + glow_col * glow * glow_energy * 0.35;
}
