// Grandma's Woods meadow floor (round 4 art pass). Replaces the busy kit grass
// noise that read as knitted blankets: three broad grass tones (sunlit
// yellow-green, deep shade green, olive) drift across the clearing at 3 to 6 m,
// fine blade detail fades out by screen derivative so it never shimmers, a worn
// tan footpath with clover edges runs down the fight lane (calm and a little
// lighter so dark toys read), a fainter trail leads to grandma's door, and her
// window throws a warm pool of light on the grass. The hills get real normals
// (the kit floor lifts them but lights them flat) and become smooth gradients.
// Same vertex lift as ground_kit, so ArenaKit.ground_y() still matches.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float hill = 1.6;
uniform vec3 sun_g : source_color = vec3(0.62, 0.76, 0.3);    // sunlit yellow-green
uniform vec3 shade_g : source_color = vec3(0.17, 0.33, 0.13);  // deep shade green
uniform vec3 olive : source_color = vec3(0.42, 0.46, 0.2);     // olive
uniform vec3 path_col : source_color = vec3(0.7, 0.6, 0.42);   // worn tan dirt
uniform vec3 clover_col : source_color = vec3(0.24, 0.47, 0.18);
uniform vec3 flower_col : source_color = vec3(0.97, 0.96, 0.9);
uniform float dapple = 0.35;
uniform vec4 win_pool = vec4(0.0, -10.0, 2.5, 0.0);   // x, z, radius, strength
uniform vec3 win_col : source_color = vec3(1.0, 0.72, 0.38);
uniform vec4 glow_pts[12];
uniform int glow_count = 0;
uniform float glow_energy = 1.2;
uniform vec3 glow_col : source_color = vec3(1.0, 0.8, 0.5);
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
varying vec3 lpos;
varying float ring;
float gm_h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 gm_h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float nz(vec2 p) { return texture(noise_tex, p).r; }
// blurred sample: the noise texture has five octaves, so a low frequency read
// still carries fine speckle unless the small octaves are filtered away
float nb(vec2 p, float lod) { return textureLod(noise_tex, p, lod).r; }
// the kit floor's lift (mirrored in arena_kit.gd ground_y)
float lift(vec2 w) {
	float d = length(vec2(w.x * 0.55, w.y > 0.0 ? w.y * 0.42 : w.y));
	float rg = smoothstep(4.5, 9.0, d);
	float n = textureLod(noise_tex, w * 0.035, 0.0).r;
	return (n - 0.35) * hill * rg + rg * rg * 1.2 * sign(hill);
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(vec2(w.x * 0.55, w.z > 0.0 ? w.z * 0.42 : w.z));
	ring = smoothstep(4.5, 9.0, d);
	VERTEX.y += lift(w.xz);
	// real normals for the hills, from the same lift
	float e = 0.35;
	float hx = lift(w.xz + vec2(e, 0.0)) - lift(w.xz - vec2(e, 0.0));
	float hz = lift(w.xz + vec2(0.0, e)) - lift(w.xz - vec2(0.0, e));
	NORMAL = normalize(vec3(-hx, 2.0 * e, -hz));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
}
// little clover heads on a jittered grid: coverage
float clover(vec2 p, float cell) {
	vec2 g = p / cell;
	vec2 gi = floor(g);
	float best = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		vec2 r = gm_h22(gi + o);
		vec2 c = o + 0.2 + 0.6 * r - fract(g);
		float a = r.x * 6.283;
		float lobes = 0.0;
		for (int k = 0; k < 3; k++) {
			float ak = a + float(k) * 2.094;
			lobes = max(lobes, 1.0 - smoothstep(0.13, 0.2, length(c - vec2(cos(ak), sin(ak)) * 0.14)));
		}
		best = max(best, lobes * step(0.35, r.y));
	}
	return best;
}
void fragment() {
	vec2 p = wpos.xz;
	float pw = length(fwidth(p));
	// how much fine detail this pixel can hold (1 near, 0 far / grazing)
	float fine = 1.0 - smoothstep(0.012, 0.05, pw);
	float mid = 1.0 - smoothstep(0.05, 0.2, pw);
	// broad tones, 3 to 6 m
	float m1 = nb(p * 0.021 + vec2(3.1, 1.7), 4.0);
	float m2 = nb(p * 0.034 + vec2(7.3, 2.2), 4.0);
	float m3 = nb(p * 0.052 + vec2(1.9, 5.4), 4.0);
	vec3 c = mix(shade_g, olive, smoothstep(0.26, 0.62, m1));
	c = mix(c, sun_g, smoothstep(0.36, 0.68, m2 * 0.65 + m3 * 0.35) * 0.9);
	// faint warm / cool drift so the tones never look like one flat dye
	float m4 = nb(p * 0.015 + vec2(9.1, 4.2), 4.0);
	c *= mix(vec3(1.05, 1.02, 0.9), vec3(0.94, 1.0, 1.04), smoothstep(0.3, 0.7, m4));
	// clumps half a metre across, soft
	float n2 = nb(p * 0.21 + 4.0, 4.5);
	c *= 0.94 + 0.12 * mix(0.5, n2, mid);
	// blade streaks near the camera only
	float n4 = nb(vec2(p.x * 2.6, p.y * 1.1) + 9.0, 3.0);
	float n5 = nb(p * 5.3 + 2.0, 3.5);
	c *= 1.0 + (n4 - 0.5) * 0.16 * fine + (n5 - 0.5) * 0.1 * fine;
	// the hills: smooth, a touch lighter and yellower toward the crests
	float crest = smoothstep(0.6, 2.4, wpos.y);
	c = mix(c, mix(olive * 1.05, sun_g * 0.9, crest), ring * 0.45);
	// worn tan footpath down the fight lane, clover crowding its edges
	float n1 = nb(p * 0.09 + 1.3, 3.0);
	float pe = abs(wpos.z - 0.25) - (1.05 + (n1 - 0.5) * 0.9 + (n2 - 0.5) * 0.25);
	float px = 1.0 - smoothstep(4.6, 7.0, abs(wpos.x) + (n1 - 0.5) * 2.0);
	float path = (1.0 - smoothstep(-0.25, 0.15, pe)) * px;
	float edge = (1.0 - smoothstep(0.1, 0.9, abs(pe - 0.25))) * px;
	// grandma's trail from the lane to her door
	float tx = -3.0 + (wpos.z + 2.2) * 0.16;
	float trail = (1.0 - smoothstep(0.3, 0.75, abs(wpos.x - tx) + (n2 - 0.5) * 0.4)) * smoothstep(-11.2, -10.2, wpos.z) * (1.0 - smoothstep(-2.4, -1.4, wpos.z));
	vec3 dirt = path_col * (0.88 + 0.2 * nb(p * 0.55 + 6.0, 3.0));
	dirt *= 1.0 - 0.1 * smoothstep(0.55, 0.75, nb(p * 1.7 + 3.0, 2.0)) * mid;
	// bits of grass surviving in the path
	dirt = mix(dirt, olive * 1.1, smoothstep(0.62, 0.8, nb(p * 0.8 + 11.0, 3.0)) * 0.3);
	vec3 cl = mix(c, clover_col * (0.85 + 0.3 * n2), 0.55);
	float cv = clover(p, 0.16) * fine;
	cl = mix(cl, clover_col * 1.45, cv * 0.7);
	float fl = smoothstep(0.86, 0.9, nz(p * 2.3 + 5.0)) * fine;
	cl = mix(cl, flower_col, fl * 0.8);
	c = mix(c, cl, edge * 0.85);
	c = mix(c, dirt, path);
	c = mix(c, mix(c, dirt * 0.92, 0.6), trail);
	// dappled sun drifting slowly over the meadow, never the lane
	float d1 = nb(p * 0.2 + vec2(TIME * 0.004, 0.0), 3.5);
	float d2 = nb(p * 0.5 - vec2(0.0, TIME * 0.006), 3.5);
	float lit = smoothstep(0.42, 0.62, d1 * 0.65 + d2 * 0.45);
	c *= mix(1.0, mix(0.82, 1.1, lit), dapple * (1.0 - path));
	// soft normal detail, near only, calm in the lane
	float nn = nb(p * 0.8, 2.5);
	// (kept gentle: strong normal noise is what made the old floor read as knit)
	vec2 nm = vec2(nb(p * 0.8 + vec2(0.01, 0.0), 2.5) - nn, nb(p * 0.8 + vec2(0.0, 0.01), 2.5) - nn) * 2.5 * mid;
	nm += vec2(n4 - 0.5, n5 - 0.5) * 0.06 * fine;
	nm *= 1.0 - path * 0.7;
	// warm window light on the grass in front of the cottage
	float wd = distance(p, win_pool.xy) / max(win_pool.z, 0.01);
	float pool = pow(clamp(1.0 - wd, 0.0, 1.0), 2.0) * win_pool.w;
	vec3 base = c;
	c *= 1.0 + win_col * pool * 0.6;
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = mix(0.88, 0.96, path);
	SPECULAR = mix(0.4, 0.25, path);
	NORMAL_MAP = normalize(vec3(-nm.x, -nm.y, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		vec4 g = glow_pts[i];
		float gd = distance(lpos, g.xyz);
		float a = clamp(1.0 - gd / g.w, 0.0, 1.0);
		glow += a * a;
	}
	EMISSION = base * glow_col * glow * glow_energy + base * win_col * pool * 0.35;
}
