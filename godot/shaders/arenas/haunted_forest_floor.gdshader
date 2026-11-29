// Haunted Forest floor (graphics thread, art-review pass). Replaces the old
// knitted look: dark brown-violet soil in clumps, a lighter packed-dirt path
// down the fight lane, moss creeping in from the edges, painted leaf litter
// under the 3D leaves, moon dapple through the canopy and warm lantern pools.
// Same vertex lift as ground_kit, so ArenaKit.ground_y() still matches.
// Round 3: calmer and richer. Broad 2-5 m colour drifts (cool violet loam,
// warm rust, mossy patches) carry the variation; clods, speckle and the
// painted leaves are larger, softer and fade out before they can shimmer.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 c1 : source_color = vec3(0.12, 0.09, 0.11);   // dark soil
uniform vec3 c2 : source_color = vec3(0.2, 0.14, 0.13);    // lighter soil
uniform vec3 c3 : source_color = vec3(0.12, 0.2, 0.15);    // moss
uniform vec3 c4 : source_color = vec3(0.55, 0.26, 0.1);    // leaf litter
uniform vec3 lane_col : source_color = vec3(0.3, 0.23, 0.19);
uniform float lane_amt = 0.85;
uniform float hill = 1.6;
uniform float moss_amt = 0.8;
uniform float leaf_amt = 0.8;
uniform float dapple = 0.4;
uniform vec3 dapple_col : source_color = vec3(0.75, 0.85, 1.0);
uniform vec4 glow_pts[12];
uniform int glow_count = 0;
uniform float glow_energy = 1.2;
uniform float pool_gain = 3.5;
uniform vec3 glow_col : source_color = vec3(1.0, 0.6, 0.25);
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
varying vec3 lpos;
varying float ring;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float nz(vec2 p) { return texture(noise_tex, p).r; }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(vec2(w.x * 0.55, w.z > 0.0 ? w.z * 0.42 : w.z));
	ring = smoothstep(4.5, 9.0, d);
	float n = texture(noise_tex, w.xz * 0.035).r;
	VERTEX.y += (n - 0.35) * hill * ring + ring * ring * 1.2 * sign(hill);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
}
// scattered oval flecks (leaves) on a jittered grid: returns coverage, id in .y
vec2 flecks(vec2 p, float cell, float density) {
	vec2 g = p / cell;
	vec2 gi = floor(g);
	float best = 0.0; float bid = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		vec2 id = gi + o;
		vec2 rnd = h22(id);
		if (rnd.x > density) continue;
		vec2 c = o + 0.2 + 0.6 * rnd - fract(g);
		float a = h2(id + 7.0) * 6.283;
		vec2 q = vec2(c.x * cos(a) - c.y * sin(a), c.x * sin(a) + c.y * cos(a));
		float e = length(q / vec2(0.42, 0.2));
		float aw = clamp(fwidth(e) * 1.5, 0.0, 0.5);
		float v = 1.0 - smoothstep(0.75 - aw, 1.0 + aw, e);
		if (v > best) { best = v; bid = h2(id + 3.1); }
	}
	return vec2(best, bid);
}
void fragment() {
	vec2 p = wpos.xz;
	float n1 = nz(p * 0.06); float n2 = nz(p * 0.31); float n3 = nz(p * 1.3); float n4 = nz(p * 4.7);
	// fine detail fades with distance / screen size so it never sparkles
	float fine = 1.0 - smoothstep(0.25, 0.9, length(fwidth(p * 4.7)));
	n4 = mix(0.5, n4, fine);
	float m1 = nz(p * 0.021 + 5.3); float m2 = nz(p * 0.043 + 1.7);
	float lane = (1.0 - smoothstep(0.9 + n2 * 0.7, 2.5 + n2 * 0.9, abs(wpos.z - 0.2))) * (1.0 - smoothstep(4.0, 7.5, abs(wpos.x) + n1 * 2.0));
	lane *= lane_amt;
	// soil: big dark-light zones, then clods with crevice darkening
	vec3 c = mix(c1, c2, smoothstep(0.25, 0.75, n2 * 0.5 + n1 * 0.5 + m2 * 0.2));
	// broad drifts: cool violet loam / warm rusty earth / a hint of old moss
	c = mix(c, c * vec3(0.86, 0.84, 1.22), smoothstep(0.4, 0.7, m1) * 0.8);
	c = mix(c, c * vec3(1.3, 1.02, 0.78), smoothstep(0.5, 0.78, m2) * 0.7);
	c = mix(c, mix(c, c3, 0.55), smoothstep(0.6, 0.8, m1 * 0.6 + n1 * 0.5) * (1.0 - smoothstep(1.0, 2.6, abs(wpos.z - 0.2)) * 0.8) * 0.6);
	float clod = smoothstep(0.35, 0.7, n3);
	c *= 0.8 + 0.3 * clod * (0.85 + 0.3 * n4);
	// moss creeping in from the edges, never on the path
	float mz = smoothstep(0.45, 0.7, n1 * 0.6 + nz(p * 0.17 + 3.0) * 0.6) * (0.35 + 0.65 * ring);
	float moss = mz * moss_amt * (1.0 - lane) * (0.6 + 0.4 * smoothstep(0.3, 0.6, n4));
	c = mix(c, c3 * (0.8 + 0.4 * n4), moss);
	// packed path: lighter, smoother, scuffed by feet
	float scuff = smoothstep(0.4, 0.8, nz(vec2(p.x * 0.8, p.y * 2.6) + 9.0));
	vec3 lc = lane_col * (0.82 + 0.28 * n3) * (1.0 - 0.18 * scuff);
	c = mix(c, lc, lane);
	// leaf litter, thick at the edges of the path, thin on it
	float edge_band = smoothstep(0.6, 1.8, abs(wpos.z - 0.2)) * (1.0 - smoothstep(6.0, 12.0, abs(wpos.z + 3.0)));
	float dens = leaf_amt * mix(0.15, 0.85, max(edge_band * (1.0 - lane * 0.7), ring * 0.6));
	vec2 lf = flecks(p, 0.3, dens * 0.8);
	vec2 lf2 = flecks(p + 17.3, 0.5, dens * 0.55);
	lf.x *= mix(0.35, 1.0, fine);
	lf2.x *= mix(0.6, 1.0, fine);
	if (lf2.x > lf.x) lf = lf2;
	vec3 leafc = mix(c4, c4 * vec3(0.7, 0.5, 0.45), step(0.5, lf.y));
	leafc = mix(leafc, vec3(0.32, 0.2, 0.12), step(0.78, lf.y));
	leafc = mix(leafc, c4 * vec3(1.15, 1.05, 0.7), step(0.94, lf.y));
	leafc = mix(leafc, c, 0.25);
	c = mix(c, leafc * (0.85 + 0.25 * n4), lf.x * (1.0 - moss * 0.6) * 0.85);
	float r = mix(0.92, 0.8, lf.x);
	// moon dapple through the canopy (very slow drift)
	float d1 = nz(p * 0.19 + vec2(TIME * 0.003, 0.0));
	float d2 = nz(p * 0.47 - vec2(0.0, TIME * 0.004));
	float lit = smoothstep(0.45, 0.66, d1 * 0.65 + d2 * 0.45);
	c *= mix(vec3(1.0), mix(vec3(0.7), dapple_col * 1.35, lit), dapple);
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = r;
	vec2 nm = vec2(nz(p * 1.3 + vec2(0.015, 0.0)) - n3, nz(p * 1.3 + vec2(0.0, 0.015)) - n3) * 3.0;
	nm += vec2(nz(p * 4.7 + vec2(0.01, 0.0)) - nz(p * 4.7), nz(p * 4.7 + vec2(0.0, 0.01)) - nz(p * 4.7)) * 0.4 * fine;
	nm *= mix(0.3, 1.0, 1.0 - smoothstep(0.2, 0.7, length(fwidth(p * 1.3))));
	nm *= 1.0 - lane * 0.75;
	nm *= 1.0 - lf.x * 0.5;
	NORMAL_MAP = normalize(vec3(-nm.x, -nm.y, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		vec4 g = glow_pts[i];
		float d = distance(lpos, g.xyz);
		float a = clamp(1.0 - d / g.w, 0.0, 1.0);
		glow += a * a;
	}
	EMISSION = (c + vec3(0.02)) * glow_col * glow * glow_energy * pool_gain;
}
