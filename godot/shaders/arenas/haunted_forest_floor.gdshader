// Haunted Forest floor (graphics thread, art-review pass). Dark violet-brown
// soil, a lighter packed-dirt path down the fight lane, moss creeping in from
// the edges, painted leaf litter under the 3D leaves, moon dapple through the
// canopy and warm lantern pools. Same vertex lift as ground_kit, so
// ArenaKit.ground_y() still matches.
// Round 4: the knitted crosshatch is gone. It came from bump normals taken by
// finite differences of the 8-bit noise texture (every quantisation step
// became a ridge). Now the mounds get real normals from the height field in
// the vertex stage, and surface bump comes from analytic value noise (smooth
// derivatives, no texture), faded by screen footprint. Colour: 3-5 m macro
// drifts of violet loam and rusty earth, darker humus pockets, blue-green moss
// pooling round the glowing mushroom clusters (moss_pts), a packed path with
// fine scuffs and thick leaf litter piled along the lane edges.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 c1 : source_color = vec3(0.12, 0.09, 0.11);   // dark soil
uniform vec3 c2 : source_color = vec3(0.2, 0.14, 0.13);    // lighter soil
uniform vec3 c3 : source_color = vec3(0.12, 0.2, 0.15);    // moss
uniform vec3 c4 : source_color = vec3(0.55, 0.26, 0.1);    // leaf litter
uniform vec3 lane_col : source_color = vec3(0.3, 0.23, 0.19);
uniform vec3 humus_col : source_color = vec3(0.07, 0.05, 0.07);
uniform vec3 glow_moss : source_color = vec3(0.1, 0.32, 0.3);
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
uniform vec4 moss_pts[10];          // world x, z, radius, strength: mushroom clusters
uniform int moss_count = 0;
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
varying vec3 lpos;
varying float ring;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float nz(vec2 p) { return texture(noise_tex, p).r; }
// value noise with analytic derivatives (quintic fade: smooth slopes, no grid ridges)
vec3 vnd(vec2 x) {
	vec2 i = floor(x); vec2 f = fract(x);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 du = 30.0 * f * f * (f * (f - 2.0) + 1.0);
	float a = h2(i); float b = h2(i + vec2(1.0, 0.0)); float c = h2(i + vec2(0.0, 1.0)); float d = h2(i + vec2(1.0, 1.0));
	float k1 = b - a; float k2 = c - a; float k4 = a - b - c + d;
	return vec3(a + k1 * u.x + k2 * u.y + k4 * u.x * u.y, du * vec2(k1 + k4 * u.y, k2 + k4 * u.x));
}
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
	float h0 = lift(w.xz);
	VERTEX.y += h0;
	// real normals for the mounds, from the same height field (wide taps, so
	// the 8-bit noise never shows as terraces)
	float e = 0.7;
	float hx = lift(w.xz + vec2(e, 0.0)) - lift(w.xz - vec2(e, 0.0));
	float hz = lift(w.xz + vec2(0.0, e)) - lift(w.xz - vec2(0.0, e));
	NORMAL = normalize(vec3(-hx, 2.0 * e, -hz));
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
	float n1 = nz(p * 0.06); float n2 = nz(p * 0.31); float n3 = nz(p * 1.3);
	// screen footprint: fine detail fades out before it can shimmer or weave
	float fp = length(fwidth(p));
	float fine = 1.0 - smoothstep(0.02, 0.07, fp);
	float mid = 1.0 - smoothstep(0.06, 0.2, fp);
	float m1 = nz(p * 0.021 + 5.3); float m2 = nz(p * 0.043 + 1.7);
	float mac = nz(p * 0.24 + 2.9);        // ~4 m colour drifts
	float mac2 = nz(p * 0.17 + 7.1);       // ~6 m
	float lane = (1.0 - smoothstep(0.9 + n2 * 0.7, 2.5 + n2 * 0.9, abs(wpos.z - 0.2))) * (1.0 - smoothstep(4.0, 7.5, abs(wpos.x) + n1 * 2.0));
	lane *= lane_amt;
	// soil: violet loam and warmer rusty earth in broad 3-5 m drifts
	vec3 c = mix(c1, c2, smoothstep(0.25, 0.75, n2 * 0.45 + mac * 0.45 + m2 * 0.2));
	c = mix(c, c * vec3(0.9, 0.82, 1.28), smoothstep(0.42, 0.66, mac2) * 0.9);
	c = mix(c, c * vec3(1.32, 1.04, 0.78), smoothstep(0.5, 0.72, mac) * smoothstep(0.35, 0.6, m1) * 0.8);
	// darker humus pockets: damp rotted leaf mould in the hollows
	vec3 hz = vnd(p * 0.9 + 3.0);
	float humus = smoothstep(0.55, 0.78, n2 * 0.55 + hz.x * 0.45) * (1.0 - lane);
	c = mix(c, humus_col * (0.85 + 0.3 * n3), humus * 0.75);
	// clods: soft light/dark lumps
	vec3 cl = vnd(p * 2.2);
	float clod = mix(0.5, cl.x, mid);
	c *= 0.84 + 0.28 * clod;
	// moss creeping in from the edges, never on the path
	float mz = smoothstep(0.45, 0.7, n1 * 0.6 + nz(p * 0.17 + 3.0) * 0.6) * (0.35 + 0.65 * ring);
	float moss = mz * moss_amt * (1.0 - lane) * (0.65 + 0.35 * clod);
	c = mix(c, c3 * (0.8 + 0.4 * clod), moss);
	// blue-green moss pooling round each glowing mushroom cluster
	float gm = 0.0;
	for (int i = 0; i < moss_count; i++) {
		vec4 mp = moss_pts[i];
		float dd = distance(p, mp.xy) / mp.z;
		gm = max(gm, (1.0 - smoothstep(0.35, 1.0, dd + (n3 - 0.5) * 0.5)) * mp.w);
	}
	gm *= 1.0 - lane * 0.85;
	c = mix(c, glow_moss * (0.75 + 0.5 * clod), gm * 0.8);
	// packed path: lighter, smoother, fine scuffs and footprints
	vec3 sc = vnd(vec2(p.x * 1.4, p.y * 4.0) + 9.0);
	float scuff = smoothstep(0.45, 0.8, sc.x);
	vec3 lc = lane_col * (0.86 + 0.22 * n3) * (1.0 - 0.14 * scuff * mid);
	lc *= 0.92 + 0.16 * mac;
	c = mix(c, lc, lane);
	// leaf litter: thick along the edges of the path, thin on it
	float edge_band = smoothstep(0.7, 1.7, abs(wpos.z - 0.2)) * (1.0 - smoothstep(3.0, 6.0, abs(wpos.z - 0.2)));
	float dens = leaf_amt * mix(0.18, 1.0, max(edge_band * (1.0 - lane * 0.6), ring * 0.55));
	vec2 lf = flecks(p, 0.28, dens * 0.85);
	vec2 lf2 = flecks(p + 17.3, 0.46, dens * 0.6);
	lf.x *= mix(0.3, 1.0, fine);
	lf2.x *= mix(0.55, 1.0, mid);
	if (lf2.x > lf.x) lf = lf2;
	vec3 leafc = mix(c4, c4 * vec3(0.7, 0.5, 0.45), step(0.5, lf.y));
	leafc = mix(leafc, vec3(0.32, 0.2, 0.12), step(0.78, lf.y));
	leafc = mix(leafc, c4 * vec3(1.15, 1.05, 0.7), step(0.94, lf.y));
	leafc = mix(leafc, c, 0.25);
	c = mix(c, leafc * (0.88 + 0.2 * clod), lf.x * (1.0 - max(moss, gm) * 0.6) * 0.85);
	float r = mix(mix(0.93, 0.84, lane), 0.78, lf.x);
	r = mix(r, 0.7, gm * 0.5);
	// moon dapple through the canopy (very slow drift)
	float d1 = nz(p * 0.19 + vec2(TIME * 0.003, 0.0));
	float d2 = nz(p * 0.47 - vec2(0.0, TIME * 0.004));
	float lit = smoothstep(0.45, 0.66, d1 * 0.65 + d2 * 0.45);
	c *= mix(vec3(1.0), mix(vec3(0.7), dapple_col * 1.35, lit), dapple);
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = r;
	// surface bump from analytic noise: clods, then grit, both fading with footprint
	vec2 nm = cl.yz * 0.22 * mid;
	nm += vnd(p * 6.5 + 1.3).yz * 0.06 * fine;
	nm += hz.yz * 0.12 * humus;
	nm *= 1.0 - lane * 0.7;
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
	// faint cyan bounce on the moss round the mushrooms
	EMISSION += glow_moss * gm * gm * 0.12;
}
