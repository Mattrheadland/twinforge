// Star Bridge deck: glass panels over open space.
// Round 3 (review: "reads as flat blue tiles, not glass; Spooky Tree vanishes
// into the navy floor"):
// - Space below has real depth: two star layers on planes under the deck (so
//   they slide against the panels as the camera moves) over a far nebula.
// - Glass cues: fresnel brightening toward grazing angles, a soft sky and
//   castle-glow reflection, the rail lanterns mirrored as long gold streaks, a few broad diagonal sheen streaks, thin bright
//   anti-aliased seams with a narrow bevel lip, scuffs and smudges.
// - The fight lane and the deck behind the fighters are calmer: fewer stars,
//   dimmer seams and a lighter, warmer lavender haze, so dark fighters separate.
// Round 4: seam light down about 30%, and the calm zone shifted from lavender
// toward a cooler blue, so lavender fighters (Spooky Tree) separate from it.
// Round 5: that 30% did not read in the render (the seams sit near white after
// tonemap and glow), so seam light is cut to under half of round 4 (gain 0.3)
// and further still in the calm zone, and a darker, cooler value band runs
// across the deck right behind the lane so lavender fighters stand off it.
// Lamp pools as the kit floor.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 glass : source_color = vec3(0.05, 0.06, 0.16);
uniform vec3 frost : source_color = vec3(0.16, 0.17, 0.34);
uniform vec3 seam_col : source_color = vec3(0.45, 0.9, 1.0);
uniform vec3 neb_a : source_color = vec3(0.7, 0.25, 0.85);
uniform vec3 neb_b : source_color = vec3(0.15, 0.5, 0.95);
uniform vec3 sky_col : source_color = vec3(0.36, 0.28, 0.7);
uniform vec3 castle_col : source_color = vec3(1.0, 0.74, 0.42);
uniform vec3 haze_col : source_color = vec3(0.34, 0.37, 0.62);
uniform float haze_em = 0.17;
// Round 4: the seams were the brightest thing in the lane; all seam light
// (line, lip, halo and the travelling pulse) is scaled by this.
uniform float seam_gain = 0.3;
uniform float band_dark = 0.6;
uniform vec3 lant[10];
uniform int lant_n = 0;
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
// One layer of stars on a plane `depth` below the deck, seen along d.
float star_layer(vec2 at, vec3 d, float depth, float cell, float thr, float rad, float seed) {
	vec2 p = (at + d.xz * (depth / max(-d.y, 0.03))) / cell;
	vec2 ci = floor(p);
	float h = hash(ci + seed);
	vec2 o = fract(p) - 0.5 - (vec2(hash(ci + seed + 2.0), hash(ci + seed + 5.0)) - 0.5) * 0.55;
	float px = fwidth(p.x) + fwidth(p.y);
	float r = max(rad, px * 0.6);
	float tw = 0.65 + 0.35 * sin(TIME * (1.0 + h * 3.0) + h * 60.0);
	// widen with the pixel footprint but keep the energy, fade once a cell is sub-pixel
	return step(thr, h) * smoothstep(r, r * 0.2, length(o)) * min(1.0, (rad * rad) / (r * r)) * tw * (1.0 - smoothstep(0.35, 0.7, px));
}
void fragment() {
	vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
	float dn = max(-v.y, 0.03);
	vec2 g = wpos.xz / vec2(1.6, 1.0);
	vec2 gi = floor(g); vec2 gf = fract(g);
	float ex = min(gf.x, 1.0 - gf.x) * 1.6; float ez = min(gf.y, 1.0 - gf.y);
	float e = min(ex, ez);
	float id = hash(gi);
	float fw = fwidth(wpos.z) + fwidth(wpos.x) * 0.5;
	// calm zone: the lane the fighters stand in and the deck behind them
	float lane = 1.0 - smoothstep(1.1, 2.7, abs(wpos.z - 0.15));
	float back = 1.0 - smoothstep(-1.2, 0.8, wpos.z);
	float calm = clamp(max(lane, back * 0.85), 0.0, 1.0) * (1.0 - smoothstep(6.0, 9.8, abs(wpos.x)));
	// ---- space below, with a tiny per-panel refraction ----
	vec3 d = normalize(v + vec3((id - 0.5) * 0.025, 0.0, (hash(gi + 3.1) - 0.5) * 0.025));
	float s1 = star_layer(wpos.xz, d, 1.6, 0.55, 0.9, 0.07, 11.0);
	float s2 = star_layer(wpos.xz, d, 6.0, 0.8, 0.8, 0.05, 37.0);
	vec2 sg = vec2(atan(d.x, d.z) * 70.0, d.y * 110.0);
	float sh = hash(floor(sg));
	float s3 = step(0.965, sh) * smoothstep(0.45, 0.0, length(fract(sg) - 0.5)) * (0.6 + 0.4 * sin(TIME * (1.0 + sh * 3.0) + sh * 50.0));
	vec2 nuv = vec2(atan(d.x, d.z) * 0.32, d.y * 0.55);
	float n = texture(noise_tex, nuv * 1.4 + 0.2).r;
	float n2 = texture(noise_tex, nuv * 3.3 + 0.6).r;
	vec3 neb = mix(neb_a, neb_b, n2) * smoothstep(0.42, 0.85, n) * 0.6;
	vec3 space = neb + vec3(0.9, 0.95, 1.0) * (s1 * 2.4 + s2 * 1.5 + s3 * 0.9) + vec3(1.0, 0.85, 0.7) * s1 * step(0.97, hash(floor(g * 3.0))) * 0.6;
	// ---- glass reflection ----
	float fres = pow(1.0 - dn, 5.0);
	// the sky's violet horizon close to grazing, and the castle's warm glow
	// smeared down the glass straight ahead
	float ry = dn;
	vec3 skyr = mix(sky_col * 1.3, sky_col * 0.25, smoothstep(0.05, 0.45, ry));
	float caz = atan(-wpos.x, 48.0 + wpos.z);
	float az = atan(v.x, -v.z);
	float cs = exp(-pow((az - caz) * 6.0, 2.0)) * (1.0 - smoothstep(0.12, 0.4, ry));
	vec3 refl = skyr + castle_col * cs * 0.8;
	// rail lanterns mirrored in the glass: long soft streaks toward the camera
	float lr = 0.0;
	for (int i = 0; i < lant_n; i++) {
		vec3 tn = normalize(vec3(lant[i].x, -lant[i].y, lant[i].z) - wpos);
		float hx = atan(tn.x, -tn.z) - az;
		float vy = tn.y - v.y;
		lr += exp(-hx * hx * 1400.0) * exp(-vy * vy * 70.0);
	}
	// broad diagonal sheen streaks
	float u = fract((wpos.x * 0.5 - wpos.z * 0.85) * 0.085 + 0.37);
	float streak = smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.05, 0.16, u)) + 0.5 * smoothstep(0.22, 0.24, u) * (1.0 - smoothstep(0.24, 0.27, u));
	// ---- wear: smudged patches and fine scuffs on the walked glass ----
	float smudge = smoothstep(0.5, 0.82, texture(noise_tex, wpos.xz * 0.27 + 0.4).r) * (0.45 + 0.55 * lane);
	vec2 lc = (gf - 0.5) * vec2(1.6, 1.0);
	float ang = id * 6.2832;
	lc = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * lc;
	float scr = (1.0 - smoothstep(0.0, 0.006 + fw * 0.8, abs(lc.y - (hash(gi + 9.0) - 0.5) * 0.5)))
		* (1.0 - smoothstep(0.12, 0.4, abs(lc.x))) * step(0.5, hash(gi + 4.0)) * (1.0 - smoothstep(0.015, 0.05, fw));
	// round 7: the grid was still the brightest line in the lane. Under and
	// round the fighters the seams now fade almost out (a wide soft oval round
	// the lane and the deck behind it); toward the front lip and the far sides
	// they keep their full sparkle and pulse.
	float near_l = 1.0 - smoothstep(1.4, 3.3, abs(wpos.z - 0.15));
	float near_b = (1.0 - smoothstep(-2.6, -0.4, wpos.z)) * 0.75;
	float quiet = clamp(max(near_l, near_b), 0.0, 1.0) * (1.0 - smoothstep(5.2, 8.6, abs(wpos.x)));
	// ---- seams: a thin bright line, a narrow bevel lip and a faint halo ----
	float sw = max(0.012, fw * 0.9);
	float seam = 1.0 - smoothstep(sw * 0.5, sw * 1.6, e);
	float lip = (1.0 - smoothstep(sw * 1.6, sw * 1.6 + 0.04, e)) * (1.0 - seam);
	float halo = exp(-e / 0.08);
	float ph = fract(wpos.z * 0.09 + TIME * 0.32 + hash(vec2(gi.x, 0.0)) * 0.15);
	float pulse = smoothstep(0.0, 0.04, ph) * (1.0 - smoothstep(0.04, 0.22, ph)) * (1.0 - quiet * 0.8);
	vec3 sc = mix(seam_col, vec3(1.0), 0.3);
	float seam_k = mix(mix(1.0, 0.26, calm), 0.05, quiet) * seam_gain;
	// the dark band: deck just behind the lane, fading out to the sides
	float band = smoothstep(-0.6, -1.7, wpos.z) * (1.0 - smoothstep(-3.6, -4.6, wpos.z) * 0.4) * (1.0 - smoothstep(6.5, 9.8, abs(wpos.x))) * band_dark;
	// ---- compose ----
	vec3 alb = mix(glass, frost, 0.1 * id + smudge * 0.3);
	alb = mix(alb, haze_col * 0.65, calm * 0.5);
	alb = mix(alb, glass * 0.5, band);
	vec3 em = space * (1.0 - fres * 0.6) * mix(1.0, 0.45, calm) * (1.0 - seam) * (1.0 - smudge * 0.35);
	em += haze_col * calm * haze_em * (1.0 - band);
	em *= 1.0 - band * 0.45;
	em += refl * fres * 1.25;
	em += castle_col * lr * 0.7 * mix(1.0, 0.5, calm) * (1.0 - smudge * 0.4);
	em += sky_col * streak * 0.32 * (1.0 - calm * 0.7) * (1.0 - smudge * 0.5);
	em += sc * (seam * (1.1 + 2.0 * pulse) + lip * (0.14 + 0.5 * pulse) + halo * 0.05) * seam_k * (1.0 - band * 0.5);
	em += vec3(0.75, 0.8, 1.0) * scr * 0.08;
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
	ROUGHNESS = mix(0.07, 0.4, max(smudge, lane * 0.25));
	SPECULAR = 0.55;
	float slope = 1.0 - smoothstep(sw, sw + 0.06, e);
	vec2 tilt = vec2(gf.x < 0.5 ? 1.0 : -1.0, gf.y < 0.5 ? 1.0 : -1.0) * slope * 0.5;
	tilt *= vec2(step(ex, ez), step(ez, ex));
	NORMAL_MAP = normalize(vec3(-tilt.x, -tilt.y, 1.0)) * 0.5 + 0.5;
	EMISSION = em + glow_col * glow * glow_energy * 0.35;
}
