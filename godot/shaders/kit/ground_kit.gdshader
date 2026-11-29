// Arena floor (graphics thread). One shader, several surfaces picked by `pattern`:
// 0 grass and earth, 1 floorboards (+ optional rug), 2 cobbles, 3 sand,
// 4 glowing deck panels, 5 soil rows. Hills rise outside the fight ring as in
// the forest floor (camera side +z stays flat longer, from the port thread).
// `island` sinks the ground under the water outside an ellipse.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform int pattern = 0;
uniform vec3 c1 : source_color = vec3(0.3, 0.5, 0.2);
uniform vec3 c2 : source_color = vec3(0.4, 0.6, 0.25);
uniform vec3 c3 : source_color = vec3(0.45, 0.35, 0.25);
uniform vec3 c4 : source_color = vec3(0.9, 0.9, 0.7);
uniform float hill = 2.0;
uniform float scale = 1.0;
uniform vec2 island = vec2(0.0);
uniform vec2 island_c = vec2(0.0);
uniform float island_sink = 1.4;
uniform float rug = 0.0;            // rug ellipse x radius (0 = none)
uniform vec3 rug_a : source_color = vec3(0.7, 0.2, 0.25);
uniform vec3 rug_b : source_color = vec3(0.95, 0.85, 0.6);
uniform float seam_glow = 0.0;
uniform vec4 glow_pts[12];
uniform int glow_count = 0;
uniform float glow_energy = 1.2;
uniform vec3 glow_col : source_color = vec3(1.0, 0.6, 0.25);
#include "res://shaders/kit/kit_common.gdshaderinc"
// Ground wear: scuffs, stains, dust drifts, puddles and a wet band at the shore.
uniform float wear = 0.0;
uniform float puddles = 0.0;
uniform vec3 dust : source_color = vec3(0.6, 0.55, 0.45);
uniform float shore_wet = 0.0;
// Art-review additions: a packed path down the fight lane, sun dapple, large-scale
// breakup so no surface reads as a repeating pattern, and raised soil furrows.
uniform vec3 lane_col : source_color = vec3(0.45, 0.36, 0.27);
uniform float lane_amt = 0.0;
uniform float dapple = 0.0;
uniform float breakup = 0.0;
uniform float furrow_h = 0.0;
// Large-scale colour variation (2 to 5 m) on every ground so no surface tiles.
uniform float macro = 0.6;
varying vec3 wpos;
varying vec3 lpos;
varying float ring;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float nz(vec2 p) { return texture(noise_tex, p).r; }
// soil rows: wide, curving gently across the field (mirrored in arena_kit.gd ground_y)
float furrow_ph(vec2 w) { return w.y * 3.0 + sin(w.x * 0.35) * 0.9; }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(vec2(w.x * 0.55, w.z > 0.0 ? w.z * 0.42 : w.z));
	ring = smoothstep(4.5, 9.0, d);
	float n = texture(noise_tex, w.xz * 0.035).r;
	VERTEX.y += ((n - 0.35) * hill * ring + ring * ring * 1.2 * sign(hill)) ;
	if (furrow_h > 0.0) {
		float inlane = (1.0 - smoothstep(1.4, 2.6, abs(w.z - 0.2))) * (1.0 - smoothstep(5.0, 7.5, abs(w.x)));
		VERTEX.y += max(sin(furrow_ph(w.xz)), -0.4) * furrow_h * (1.0 - inlane * 0.85);
	}
	if (island.x > 0.0) {
		float e = length((w.xz - island_c) / island);
		VERTEX.y -= smoothstep(0.92, 1.12, e) * island_sink;
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
}
void fragment() {
	vec2 p = wpos.xz * scale;
	vec3 c = c1; float r = 0.85; vec3 nm = vec3(0.0); vec3 em = vec3(0.0);
	float n1 = nz(p * 0.11); float n2 = nz(p * 0.6); float n3 = nz(p * 2.4);
	if (pattern == 0) {
		float n4 = nz(p * 7.7);
		c = mix(c1, c2, smoothstep(0.3, 0.75, n2));
		c = mix(c, c1 * 0.7, smoothstep(0.55, 0.8, nz(p * 0.23 + 0.4)) * 0.6);
		float bare = smoothstep(0.62, 0.8, n1 + (n3 - 0.5) * 0.35) * (1.0 - ring * 0.5);
		c = mix(c, c3 * (0.8 + 0.4 * n4), bare);
		float fleck = smoothstep(0.82, 0.86, nz(p * 5.3));
		c = mix(c, c4, fleck * (1.0 - bare) * 0.8);
		c *= 0.72 + 0.4 * n3 * (0.7 + 0.6 * n4);
		nm.xy = vec2(nz(p * 2.4 + vec2(0.02, 0.0)) - n3, nz(p * 2.4 + vec2(0.0, 0.02)) - n3) * 5.0;
	} else if (pattern == 1) {
		float bw = 0.42;
		float row = floor(wpos.z / bw);
		float off = h2(vec2(row, 3.0)) * 4.0;
		float plank = floor((wpos.x + off) / 2.4);
		float id = h2(vec2(row, plank));
		float gz = fract(wpos.z / bw); float gx = fract((wpos.x + off) / 2.4);
		float wz = max(0.025, fwidth(gz) * 1.2); float wx = max(0.006, fwidth(gx) * 1.2);
		float seam = (1.0 - smoothstep(0.0, wz, gz) * smoothstep(1.0, 1.0 - wz, gz)) + (1.0 - smoothstep(0.0, wx, gx) * smoothstep(1.0, 1.0 - wx, gx));
		seam *= 1.0 - smoothstep(0.08, 0.3, fwidth(gz)) * 0.6;
		float grainl = nz(vec2(wpos.x * 0.15, wpos.z * 4.0 + id * 7.0));
		c = mix(c1, c2, id) * (0.82 + 0.35 * grainl);
		c = mix(c, c3, clamp(seam, 0.0, 1.0) * 0.6);
		r = 0.55 + grainl * 0.2;
		nm.y = (smoothstep(0.0, 0.06, gz) - smoothstep(0.94, 1.0, gz)) * 0.6;
		if (rug > 0.0) {
			float e = length(vec2(wpos.x / rug, wpos.z / (rug * 0.55)));
			float inr = 1.0 - smoothstep(0.98, 1.0, e);
			float band = step(0.5, fract(e * 4.0 + 0.1));
			vec3 rc = mix(rug_a, rug_b, band * smoothstep(0.35, 0.36, e));
			float border = smoothstep(0.84, 0.86, e) * (1.0 - smoothstep(0.92, 0.94, e));
			rc = mix(rc, rug_b * 0.9, border);
			float fuzz = nz(wpos.xz * 9.0);
			rc *= 0.85 + 0.3 * fuzz;
			c = mix(c, rc, inr);
			r = mix(r, 0.95, inr);
			nm.xy = mix(nm.xy, vec2(fuzz - 0.5) * 0.8, inr);
		}
	} else if (pattern == 2) {
		vec2 g = wpos.xz * 2.2 * scale;
		vec2 gi = floor(g); vec2 gf = fract(g);
		float md = 8.0; float md2 = 8.0; vec2 mid = vec2(0.0);
		for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 pt = o + 0.15 + 0.7 * h22(gi + o) - gf;
			float dd = dot(pt, pt);
			if (dd < md) { md2 = md; md = dd; mid = gi + o; } else if (dd < md2) { md2 = dd; }
		}
		float edge = sqrt(md2) - sqrt(md);
		float stone = smoothstep(0.03, 0.13, edge);
		float id = h2(mid);
		c = mix(c1, c2, id) * (0.8 + 0.4 * n3);
		c = mix(c3, c, stone);
		float moss = smoothstep(0.55, 0.75, n1) * (1.0 - stone);
		c = mix(c, c4, moss * 0.8);
		r = mix(0.95, 0.7, stone);
		nm.xy = (vec2(nz(p * 2.4 + vec2(0.02, 0.0)) - n3, nz(p * 2.4 + vec2(0.0, 0.02)) - n3) * 2.0) + (1.0 - stone) * vec2(0.0, -0.3);
	} else if (pattern == 3) {
		float rph = wpos.x * 0.9 + wpos.z * 0.35 + n1 * 6.0;
		float rcalm = smoothstep(0.25, 1.0, fwidth(rph));
		float rip = sin(rph) * (1.0 - rcalm);
		float dune = nz(p * 0.06 + 3.0);
		c = mix(c1, c2, smoothstep(0.25, 0.8, n2 * 0.6 + dune * 0.4)) * (0.9 + 0.06 * rip + 0.08 * n3);
		c = mix(c, c3, smoothstep(0.6, 0.85, n1) * 0.35);
		if (island.x > 0.0) {
			float e = length((wpos.xz - island_c) / island);
			float wet = smoothstep(0.78, 0.95, e + (n3 - 0.5) * 0.1);
			c = mix(c, c3, wet);
			r = mix(0.9, 0.35, wet);
		}
		float shell = smoothstep(0.86, 0.9, nz(p * 4.1));
		c = mix(c, c4, shell * 0.8);
		nm.xy = vec2(cos(rph) * 0.16 * (1.0 - rcalm), (dune - 0.5) * 0.3);
	} else if (pattern == 4) {
		vec2 g = wpos.xz / vec2(1.6, 1.0);
		vec2 gf = fract(g); vec2 gi = floor(g);
		float sx = min(gf.x, 1.0 - gf.x); float sz = min(gf.y, 1.0 - gf.y);
		float seam = 1.0 - smoothstep(0.0, 0.05, min(sx * 1.6, sz));
		float id = h2(gi);
		c = mix(c1, c2, id * 0.6) * (0.9 + 0.2 * n3);
		c = mix(c, c3, seam);
		r = 0.35;
		float pulse = 0.6 + 0.4 * sin(TIME * 1.5 + gi.x * 0.7 + gi.y * 1.3);
		em = c4 * seam * seam_glow * pulse;
		nm.xy = vec2(step(0.5, gf.x) * 2.0 - 1.0, step(0.5, gf.y) * 2.0 - 1.0) * seam * 0.4;
	} else {
		float fwz = fwidth(furrow_ph(wpos.xz));
		float calm = smoothstep(0.35, 1.4, fwz);
		float rowv = sin(furrow_ph(wpos.xz)) * (1.0 - calm);
		float furrow = smoothstep(-0.5, 0.95, rowv + (n2 - 0.5) * 0.5);
		c = mix(mix(c1, c2, 0.45), mix(c1, c2, furrow), 1.0 - calm * 0.8) * (0.86 + 0.26 * n3);
		float straw = smoothstep(0.82, 0.86, nz(vec2(wpos.x * 2.0, wpos.z * 7.0)));
		c = mix(c, c4, straw * 0.7);
		float grass = smoothstep(0.62, 0.8, n1) * ring;
		c = mix(c, c3, grass);
		nm.y = cos(furrow_ph(wpos.xz)) * 0.45 * (1.0 - calm);
	}
	if (macro > 0.0) {
		float m1 = nz(wpos.xz * 0.045 + 11.0) * 0.6 + nz(wpos.xz * 0.12 + 7.0) * 0.4;
		float m2 = nz(wpos.xz * 0.07 + 41.0);
		c *= mix(1.0, 0.84 + 0.32 * m1, macro);
		c = mix(c, c * vec3(1.06, 1.0, 0.9), smoothstep(0.5, 0.8, m2) * macro * 0.6);
		c = mix(c, c * vec3(0.92, 0.98, 1.06), smoothstep(0.5, 0.8, 1.0 - m2) * macro * 0.4);
	}
	{
		float far = smoothstep(0.03, 0.12, length(fwidth(wpos.xz)));
		nm *= 1.0 - far * 0.75;
	}
	if (breakup > 0.0) {
		float b1 = nz(wpos.xz * 0.045 + 21.0); float b2 = nz(wpos.xz * 0.13 + 4.0);
		c *= mix(1.0, 0.72 + 0.5 * b1 * (0.6 + 0.8 * b2), breakup);
		c = mix(c, c * vec3(1.05, 0.97, 0.9), smoothstep(0.55, 0.8, b2) * breakup * 0.5);
	}
	if (lane_amt > 0.0) {
		float ln = (1.0 - smoothstep(0.9 + n2 * 0.6, 2.4 + n2 * 0.8, abs(wpos.z - 0.2))) * (1.0 - smoothstep(4.5, 7.5, abs(wpos.x) + n1 * 1.5));
		c = mix(c, lane_col * (0.82 + 0.3 * n3), ln * lane_amt);
		r = mix(r, 0.92, ln * lane_amt);
		nm *= 1.0 - ln * lane_amt * 0.7;
	}
	if (wear > 0.0) {
		float sc = nz(wpos.xz * 0.31 + 13.0); float sc2 = nz(wpos.xz * 1.9 + 3.0);
		float lane = (1.0 - smoothstep(1.0, 2.8, abs(wpos.z - 0.2))) * (1.0 - smoothstep(4.5, 7.0, abs(wpos.x)));
		float scuff = smoothstep(0.5, 0.8, sc) * (0.4 + 0.6 * sc2) + lane * 0.35 * smoothstep(0.3, 0.7, sc2);
		c *= 1.0 - wear * 0.32 * clamp(scuff, 0.0, 1.0);
		float stain = smoothstep(0.7, 0.74, nz(wpos.xz * 0.47 + 7.1)) * (0.6 + 0.4 * sc2);
		c = mix(c, c * 0.5, stain * wear * 0.7);
		float drift = smoothstep(0.35, 0.9, nz(wpos.xz * 0.09 + 2.0)) * (0.5 + ring * 0.5);
		c = mix(c, dust * (0.85 + 0.3 * sc2), wear * 0.3 * drift);
		r = clamp(r + stain * wear * 0.1, 0.0, 1.0);
	}
	if (puddles > 0.0) {
		float pd = smoothstep(0.63, 0.67, nz(wpos.xz * 0.16 + 5.0) + (n3 - 0.5) * 0.08) * puddles * (1.0 - ring);
		c *= mix(1.0, 0.55, pd);
		r = mix(r, 0.04, pd);
		nm *= 1.0 - pd;
	}
	if (shore_wet > 0.0 && island.x > 0.0) {
		float e = length((wpos.xz - island_c) / island);
		float band = smoothstep(0.7, 0.93, e) * shore_wet;
		c *= mix(1.0, 0.62, band);
		r = mix(r, 0.12, band);
	}
	if (dapple > 0.0) {
		float d1 = nz(wpos.xz * 0.21 + vec2(TIME * 0.004, 0.0));
		float d2 = nz(wpos.xz * 0.53 - vec2(0.0, TIME * 0.006));
		float lit = smoothstep(0.42, 0.62, d1 * 0.65 + d2 * 0.45);
		c *= mix(1.0, mix(0.62, 1.22, lit), dapple);
	}
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = r;
	NORMAL_MAP = normalize(vec3(-nm.x, -nm.y, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		vec4 g = glow_pts[i];
		float d = distance(lpos, g.xyz);
		float a = clamp(1.0 - d / g.w, 0.0, 1.0);
		glow += a * a;
	}
	EMISSION = em + c * glow_col * glow * glow_energy;
}
