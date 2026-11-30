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
// Round 6: sharper near the camera. The soft oval flecks are replaced by
// pointed leaves with a crisp anti-aliased margin, a midrib, a folded half and
// a small contact shadow; the soil gets crumbs and pebbles, and fallen twigs
// lie across the litter. All of it is sized for this camera (a pixel covers
// 2-4 cm of floor) and fades by screen footprint, and the packed lane under
// the fighters keeps only a trampled, low-contrast version.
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
// sin-free hashes (round 6): the old sin() hash lost precision on the small
// cells far from the origin and went blocky in whole rectangles of floor
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 h22(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.103, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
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
// pointed leaf (vesica) of half length L and half width w along y; signed distance
float sd_leaf(vec2 q, float L, float w) {
	float r = (L * L / w + w) * 0.5;
	float d = r - w;
	q = abs(q);
	return ((q.y - L) * d > q.x * L) ? length(q - vec2(0.0, L)) : length(q - vec2(-d, 0.0)) - r;
}
// leaf litter on a jittered grid. out: coverage, id, shade (fold, midrib,
// margin) and the contact shadow it throws on whatever lies under it.
void leaves(vec2 p, float cell, float density, float px, out float cov, out float lid, out float shade, out float shadow) {
	vec2 g = p / cell;
	vec2 gi = floor(g);
	vec2 f = fract(g);
	cov = 0.0; lid = 0.0; shade = 1.0; shadow = 0.0;
	float top = -1.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		vec2 id = gi + o;
		vec2 rnd = h22(id);
		if (rnd.x > density) continue;
		float h = h2(id + 7.0);
		float s = 0.7 + 0.45 * h2(id + 2.3);
		vec2 c = (f - o - 0.15 - 0.7 * vec2(h2(id + 4.1), h2(id + 9.7))) / s;
		float a = h * 6.283;
		float ca = cos(a); float sa = sin(a);
		vec2 q = vec2(c.x * ca - c.y * sa, c.x * sa + c.y * ca);
		float w = mix(0.11, 0.2, h2(id + 5.5));
		float d = sd_leaf(q, 0.42, w) * s;
		float pw = px * 0.85;
		// contact shadow: the same leaf nudged toward the camera, soft edged
		float ds = sd_leaf(q - vec2(0.03, -0.05) / s, 0.42, w) * s;
		shadow = max(shadow, 1.0 - smoothstep(-0.02, 0.07 + pw, ds));
		float v = 1.0 - smoothstep(-pw, pw, d);
		if (v > 0.001 && h > top) {
			top = h;
			cov = v;
			lid = h2(id + 3.1);
			// one half of the blade turned to the moon, a dark midrib, a curled darker margin
			float side = q.x > 0.0 ? 1.0 : 0.8;
			float rib = (1.0 - smoothstep(0.0, 0.012 + pw * 1.2, abs(q.x))) * step(abs(q.y), 0.4);
			float stem = (1.0 - smoothstep(0.0, 0.014 + pw, abs(q.x))) * step(0.38, q.y) * step(q.y, 0.52);
			float marg = smoothstep(-0.045 - pw, 0.0, d);
			shade = side * (1.0 - 0.32 * rib) * (1.0 - 0.25 * marg);
			cov = max(cov, stem * (1.0 - smoothstep(-pw, pw, sd_leaf(q, 0.52, 0.03) * s)));
		}
	}
}
// fallen twigs: slightly bent sticks, some forked. out: coverage, shade, shadow
void twigs(vec2 p, float cell, float density, float px, out float cov, out float shade, out float shadow) {
	vec2 g = p / cell;
	vec2 gi = floor(g);
	vec2 f = fract(g);
	cov = 0.0; shade = 1.0; shadow = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		vec2 id = gi + o + 31.0;
		if (h2(id) > density) continue;
		vec2 c = f - o - vec2(h2(id + 1.3), h2(id + 2.9));
		float a = h2(id + 4.7) * 3.1416;
		vec2 dir = vec2(cos(a), sin(a));
		vec2 nrm = vec2(-dir.y, dir.x);
		float L = (0.2 + 0.22 * h2(id + 6.1));
		float T = (0.016 + 0.01 * h2(id + 8.3)) / cell;
		for (int k = 0; k < 2; k++) {
			vec2 cc = c;
			vec2 dd = dir; vec2 nn = nrm; float LL = L; float TT = T;
			if (k == 1) {
				if (h2(id + 9.9) > 0.55) break;
				// a short fork off the far third
				float fa = a + (h2(id + 3.3) > 0.5 ? 0.6 : -0.6);
				vec2 fd = vec2(cos(fa), sin(fa));
				LL = L * 0.4; TT = T * 0.75;
				cc = c - dir * L * 0.35 - fd * LL;
				dd = fd; nn = vec2(-fd.y, fd.x);
			}
			float al = dot(cc, dd);
			float pe = dot(cc, nn) + 0.03 * sin(al / LL * 3.1416) * (h2(id + 5.2) - 0.5) * 2.0;
			float tt = TT * (1.0 - 0.35 * (al / LL * 0.5 + 0.5));
			float d = (abs(al) > LL ? length(vec2(abs(al) - LL, pe)) : abs(pe)) - tt;
			float v = 1.0 - smoothstep(-px, px, d);
			if (v > cov) { cov = v; shade = 0.7 + 0.5 * clamp(-pe / max(tt, 1e-4), -1.0, 1.0); }
			float ds = (abs(al) > LL ? length(vec2(abs(al) - LL, pe - tt * 1.8)) : abs(pe - tt * 1.8)) - tt;
			shadow = max(shadow, 1.0 - smoothstep(-px, px + tt, ds));
		}
	}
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
	// soil crumbs and pebbles near the camera; trampled flat on the lane
	float calm = clamp(lane / max(lane_amt, 0.01), 0.0, 1.0);
	{
		float gc = 0.085;
		float gpx = fp / gc;
		if (gpx < 0.45) {   // perf: crumbs are faded to nothing past this footprint
		vec2 gg = p / gc; vec2 gid = floor(gg); vec2 gf = fract(gg) - 0.5;
		vec2 go = (h22(gid + 13.0) - 0.5) * 0.4;
		float gr = 0.12 + 0.16 * h2(gid + 2.0);
		float gd = length(gf - go) - gr;
		float gv = (1.0 - smoothstep(-gpx, gpx, gd)) * (1.0 - smoothstep(0.18, 0.45, gpx)) * step(h2(gid + 6.0), 0.55);
		float tone = h2(gid + 8.0);
		vec3 crumb = tone > 0.5 ? c * 1.38 + vec3(0.012, 0.01, 0.014) : c * 0.6;
		c = mix(c, crumb, gv * mix(0.7, 0.3, calm) * (1.0 - moss * 0.7));
		}
		float pc = 0.24;
		vec2 pg = p / pc; vec2 pid = floor(pg); vec2 pf = fract(pg) - 0.5;
		vec2 po = (h22(pid + 21.0) - 0.5) * 0.36;
		float pr = 0.1 + 0.12 * h2(pid + 4.0);
		float ppx = fp / pc;
		vec2 pq = (pf - po) * vec2(1.0, 1.25);
		float pd = length(pq) - pr;
		float pv = (1.0 - smoothstep(-ppx, ppx, pd)) * step(h2(pid + 7.0), mix(0.32, 0.12, calm)) * (1.0 - smoothstep(0.2, 0.5, ppx));
		// lit on the moon side (away from the camera), a dark lip toward it
		float plit = clamp(-(pq.y) / max(pr, 0.01) * 0.8 + 0.5, 0.0, 1.0);
		vec3 peb = mix(vec3(0.07, 0.065, 0.085), vec3(0.24, 0.22, 0.27), plit) * (0.8 + 0.4 * h2(pid + 9.0));
		float pshad = (1.0 - smoothstep(-ppx, ppx + 0.05, length(pq - vec2(0.0, 0.07)) - pr)) * (1.0 - pv);
		c *= 1.0 - pshad * 0.35 * step(h2(pid + 7.0), mix(0.32, 0.12, calm));
		c = mix(c, peb, pv * (1.0 - moss * 0.5) * mix(1.0, 0.6, calm));
	}
	// leaf litter: thick along the edges of the path, thin and trampled on it
	float edge_band = smoothstep(0.7, 1.7, abs(wpos.z - 0.2)) * (1.0 - smoothstep(3.0, 6.0, abs(wpos.z - 0.2)));
	float dens = leaf_amt * mix(0.18, 1.0, max(edge_band * (1.0 - lane * 0.6), ring * 0.55));
	float lc1; float lid1; float ls1; float lsh1;
	float lc2; float lid2; float ls2; float lsh2;
	float lfine = 1.0 - smoothstep(0.035, 0.08, fp);
	// perf: the small leaf layer is faded out entirely past lfine, skip its loop there
	lc1 = 0.0; lid1 = 0.0; ls1 = 1.0; lsh1 = 0.0;
	if (lfine > 0.0) {
		leaves(p, 0.2, dens * 0.95, fp / 0.2, lc1, lid1, ls1, lsh1);
	}
	leaves(p + 17.3, 0.34, dens * 0.7, fp / 0.34, lc2, lid2, ls2, lsh2);
	lc1 *= lfine; lsh1 *= lfine;
	// the smaller leaves lie on top of the bigger ones
	float lcov = max(lc1, lc2);
	float lid = lc1 > 0.5 ? lid1 : lid2;
	float lsh = lc1 > 0.5 ? ls1 : ls2;
	float shad = max(lsh1 * (1.0 - lc1), lsh2 * (1.0 - lcov));
	c *= 1.0 - shad * 0.38 * (1.0 - calm * 0.5);
	vec3 leafc = mix(c4, c4 * vec3(0.7, 0.5, 0.45), step(0.45, lid));
	leafc = mix(leafc, vec3(0.32, 0.2, 0.12), step(0.72, lid));
	leafc = mix(leafc, c4 * vec3(1.2, 1.08, 0.66), step(0.9, lid));
	leafc = mix(leafc, vec3(0.2, 0.17, 0.2), step(0.96, lid));   // a few grey, rotted
	leafc *= lsh;
	// trampled into the lane: flatter, darker, pressed into the dirt
	leafc = mix(leafc, mix(leafc, c, 0.55) * 0.85, calm);
	c = mix(c, leafc * (0.9 + 0.18 * clod), lcov * (1.0 - max(moss, gm) * 0.55) * 0.95);
	// fallen twigs over everything, few on the lane
	float tc; float ts; float tsh;
	float tfine = 1.0 - smoothstep(0.03, 0.07, fp);
	tc = 0.0; ts = 1.0; tsh = 0.0;
	if (tfine > 0.0) {
		twigs(p, 0.62, mix(0.36, 0.06, calm) * (1.0 - gm * 0.7), fp / 0.62, tc, ts, tsh);
	}
	c *= 1.0 - tsh * (1.0 - tc) * 0.4 * tfine;
	vec3 twc = mix(vec3(0.07, 0.05, 0.05), vec3(0.46, 0.36, 0.32), clamp(ts - 0.5, 0.0, 1.0)) * (0.85 + 0.3 * mac);
	c = mix(c, twc, tc * tfine * (1.0 - moss * 0.4));
	float r = mix(mix(0.93, 0.84, lane), 0.78, lcov);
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
	if (fine > 0.0) {
		nm += vnd(p * 6.5 + 1.3).yz * 0.06 * fine;
	}
	nm += hz.yz * 0.12 * humus;
	nm *= 1.0 - lane * 0.7;
	nm *= 1.0 - lcov * 0.5;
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
