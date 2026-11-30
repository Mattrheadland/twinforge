// Pumpkin Patch soil (round 4 art pass). Replaces the pink-mauve felt with its
// fine diagonal hatching: dark brown tilled earth broken into Voronoi clods
// (0.3 to 0.5 m) with darkened cracks between them, drier and lighter on the
// furrow ridges, damp and dark in the troughs, and a cool moonlit blue-grey
// sheen only where the surface faces up toward the sky. The furrow mounds get
// real normals from the same sine the vertex lift uses (the kit floor lifted
// them but lit them flat). The fight lane is packed, smoother and a little
// lighter so dark toys read. Broad 3 to 5 m colour drifts stop any tiling.
// Same vertex lift as ground_kit, so ArenaKit.ground_y() still matches.
// Round 5 (review: "reads as a crackle-glaze mosaic, thin Voronoi lines on
// flat bands"): no more drawn lines. The tilth is a field of raised clods:
// rounded lumps of varied size scattered with loose soil between them, each
// lit by its own analytic normal, lighter and drier on the crown, with a soft
// contact shadow round its foot and a cast shadow on the side away from the
// moon. The relief fades out with distance so far rows never shimmer.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float hill = 1.4;
uniform float furrow_h = 0.18;
uniform vec3 c1 : source_color = vec3(0.13, 0.08, 0.05);   // damp dark earth
uniform vec3 c2 : source_color = vec3(0.3, 0.2, 0.13);     // dry earth
uniform vec3 c3 : source_color = vec3(0.16, 0.24, 0.13);   // weeds at the edges
uniform vec3 moon_col : source_color = vec3(0.5, 0.55, 0.75);
uniform vec3 lane_col : source_color = vec3(0.4, 0.29, 0.2);
uniform float lane_amt = 0.85;
uniform vec4 glow_pts[12];
uniform int glow_count = 0;
uniform float glow_energy = 1.2;
uniform vec3 glow_col : source_color = vec3(1.0, 0.5, 0.15);
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
varying vec3 lpos;
varying vec3 wnrm;
varying float ring;
float ps_h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 ps_h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float pp_dss(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0.0, 1.0); return 6.0 * t * (1.0 - t) / (b - a); }
float nb(vec2 p, float lod) { return textureLod(noise_tex, p, lod).r; }
float furrow_ph(vec2 w) { return w.y * 3.0 + sin(w.x * 0.35) * 0.9; }
float inlane(vec2 w) { return (1.0 - smoothstep(1.4, 2.6, abs(w.y - 0.2))) * (1.0 - smoothstep(5.0, 7.5, abs(w.x))); }
// the kit floor's lift, furrows included (mirrored in arena_kit.gd ground_y)
float lift(vec2 w) {
	float d = length(vec2(w.x * 0.55, w.y > 0.0 ? w.y * 0.42 : w.y));
	float rg = smoothstep(4.5, 9.0, d);
	float n = textureLod(noise_tex, w * 0.035, 0.0).r;
	float y = (n - 0.35) * hill * rg + rg * rg * 1.2 * sign(hill);
	if (furrow_h > 0.0) {
		y += max(sin(furrow_ph(w)), -0.4) * furrow_h * (1.0 - inlane(w) * 0.85);
	}
	return y;
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(vec2(w.x * 0.55, w.z > 0.0 ? w.z * 0.42 : w.z));
	ring = smoothstep(4.5, 9.0, d);
	VERTEX.y += lift(w.xz);
	float e = 0.08;
	float hx = lift(w.xz + vec2(e, 0.0)) - lift(w.xz - vec2(e, 0.0));
	float hz = lift(w.xz + vec2(0.0, e)) - lift(w.xz - vec2(0.0, e));
	NORMAL = normalize(vec3(-hx, 2.0 * e, -hz));
	wnrm = NORMAL;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
}
// Raised clods: x = height (0..1 of the clod's own height), yz = slope (dh/dp,
// in units of 1/cell), w = how near the foot of a clod we are (for contact
// shade). One clod per cell at most, some cells left empty for loose soil.
vec4 clod_field(vec2 p) {
	vec2 gi = floor(p); vec2 gf = fract(p);
	float hb = 0.0; vec2 gb = vec2(0.0); float foot = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		vec2 hc = kh22(gi + o);      // perf: lattice texture instead of 3 sin() hashes
		float hid = kh21(gi + o);
		if (hid < 0.22) continue;
		vec2 d = o + 0.15 + 0.7 * hc - gf;
		float r = 0.38 + 0.32 * fract(hid * 7.31);
		float hk = 0.55 + 0.45 * fract(hid * 3.17);
		float dl = length(d);
		float t = clamp(1.0 - dl / r, 0.0, 1.0);
		float h = hk * t * t * (3.0 - 2.0 * t);
		foot = max(foot, smoothstep(r * 1.45, r * 0.95, dl) * (1.0 - t));
		if (h > hb) {
			hb = h;
			// dh/dp = hk * 6t(1-t) * (-1/r) * (-d/dl) -> points toward the centre
			gb = hk * 6.0 * t * (1.0 - t) / r * (d / max(dl, 0.001));
		}
	}
	return vec4(hb, gb, foot);
}
void fragment() {
	vec2 p = wpos.xz;
	float pw = length(fwidth(p));
	float fine = 1.0 - smoothstep(0.015, 0.06, pw);
	float mid = 1.0 - smoothstep(0.04, 0.16, pw);
	float m1 = nb(p * 0.024 + vec2(2.1, 7.7), 4.0);
	float m2 = nb(p * 0.05 + vec2(5.3, 1.1), 4.0);
	float n1 = nb(p * 0.09 + 1.3, 3.0);
	float n2 = nb(p * 0.3 + 4.4, 3.0);
	// ridge (1) / trough (0) from the furrow sine, calm in the lane
	float lnm = inlane(p);
	float fs = sin(furrow_ph(p));
	float ridge = smoothstep(-0.3, 0.9, fs) * (1.0 - lnm * 0.85);
	vec3 c = mix(c1, c2, clamp(0.25 + 0.55 * ridge + (m1 - 0.5) * 0.5, 0.0, 1.0));
	// broad drifts: a warmer reddish loam here, a cooler grey one there
	c = mix(c, c * vec3(1.1, 1.0, 0.86), smoothstep(0.45, 0.75, m2) * 0.6);
	c = mix(c, c * vec3(0.9, 0.95, 1.08), smoothstep(0.55, 0.8, 1.0 - m2) * 0.5);
	// raised clods, ~0.22 m cells, warped so they never tile; height h and
	// slope g feed both the colour and a real per-pixel normal
	float cell = 0.22;
	vec2 wp = p + (vec2(nb(p * 0.6 + 3.3, 2.0), nb(p * 0.6 + 8.1, 2.0)) - 0.5) * 0.3;
	vec2 cp = wp / cell + vec2(0.0, fs * 0.2);
	float cl = (1.0 - lnm * 0.8) * mid;
	// perf: every clod term is scaled by cl, so skip both cell searches where it is 0
	vec4 cf = vec4(0.0);
	vec4 cs = vec4(0.0);
	if (cl > 0.0) {
		cf = clod_field(cp);
		// cast shadow: is a clod higher a little way toward the moon (behind right)?
		vec2 ldir = normalize(vec2(0.79, -0.62));
		cs = clod_field(cp + ldir * 0.32);
	}
	float ch = cf.x * cl;
	float shadow = smoothstep(0.05, 0.3, cs.x - cf.x * 0.85 - 0.05) * cl * (1.0 - cf.x * 0.6);
	c *= mix(1.0, 0.86 + 0.34 * ch, cl);
	// dry, pale crowns: the top of each clod catches the light
	c = mix(c, c2 * 1.3, smoothstep(0.35, 0.95, ch) * 0.5);
	c *= 1.0 - 0.22 * cf.w * cl;
	c *= 1.0 - 0.3 * shadow;
	// fine crumbs: noise only, no lines
	c *= 1.0 - 0.12 * smoothstep(0.55, 0.8, nb(p * 7.0 + 2.0, 0.0)) * fine * (1.0 - lnm * 0.7);
	// the packed lane (round 7): a trodden dirt path. Two cart-wheel ruts with
	// damp dark troughs and pressed-up lips, boot prints walking along it,
	// small pebbles with contact shadows, darker damp patches, and weedy,
	// crumbly soil where it meets the beds. Everything is quieter in the
	// middle third where the fighters stand.
	float lane0 = (1.0 - smoothstep(0.9 + n1 * 0.6, 2.3 + n1 * 0.8, abs(p.y - 0.2))) * (1.0 - smoothstep(4.6, 7.4, abs(p.x) + n1 * 1.6));
	float lane = lane0 * lane_amt;
	vec2 pg = vec2(0.0);
	float wetk = 0.0;
	if (lane0 > 0.002) {
		float lz = p.y - 0.2;
		float az = abs(lz);
		float calm = mix(0.3, 1.0, smoothstep(0.3, 0.8, az));
		vec3 pc = lane_col * (0.8 + 0.16 * n2) * (0.93 + 0.14 * nb(p * vec2(0.16, 0.45) + 9.0, 3.0));
		// damp, darker patches (more of them toward the edges)
		float dmp = smoothstep(0.55, 0.7, nb(p * vec2(0.2, 0.42) + vec2(3.7, 1.9), 3.0) + 0.15 * (n2 - 0.5));
		dmp *= mix(0.45, 1.0, smoothstep(0.3, 0.9, az));
		// the ruts
		for (int i = 0; i < 2; i++) {
			float fi = float(i);
			float rc = mix(-0.84, 0.76, fi) + 0.07 * sin(p.x * 0.43 + fi * 2.0) + 0.025 * sin(p.x * 1.3 + fi);
			float dz = lz - rc;
			float w = 0.15 + 0.025 * sin(p.x * 0.7 + fi * 3.0);
			float on = smoothstep(0.22, 0.42, nb(vec2(p.x * 0.07 + fi * 5.0, 0.3 + fi), 2.0));
			float ad = abs(dz);
			float tr = 1.0 - smoothstep(w * 0.45, w, ad);
			float lp = smoothstep(w * 0.85, w * 1.15, ad) * (1.0 - smoothstep(w * 1.15, w * 1.9, ad));
			float dtr = -pp_dss(w * 0.45, w, ad);
			float dlp = pp_dss(w * 0.85, w * 1.15, ad) * (1.0 - smoothstep(w * 1.15, w * 1.9, ad)) - smoothstep(w * 0.85, w * 1.15, ad) * pp_dss(w * 1.15, w * 1.9, ad);
			float dh = (-0.6 * dtr + 0.3 * dlp) * sign(dz) * on;
			pg.y += dh * 0.022;
			pc *= 1.0 - tr * on * (0.34 + 0.1 * dmp);
			pc = mix(pc, pc * 1.16 + vec3(0.012, 0.01, 0.005), lp * on * 0.7);
			// pressed streaks along the trough
			pc *= 1.0 - tr * on * 0.08 * smoothstep(0.45, 0.7, nb(vec2(p.x * 0.6, dz * 9.0 + fi), 1.0)) * fine;
			wetk = max(wetk, tr * on * 0.55);
		}
		// boot prints walking along the path, one per cell at most
		{
			vec2 cs = vec2(0.46, 0.3);
			vec2 g = vec2(p.x, lz) / cs;
			vec2 gi = floor(g);
			float hid = ps_h(gi + 31.0);
			if (hid < 0.5 && az < 1.55) {
				vec2 hc = ps_h22(gi + 7.0);
				vec2 ctr = (gi + 0.5 + (hc - 0.5) * 0.35) * cs;
				float ang = (fract(hid * 13.7) < 0.5 ? 0.0 : 3.14159) + (hc.x - 0.5) * 0.6;
				vec2 dq = vec2(p.x, lz) - ctr;
				vec2 q = vec2(cos(ang) * dq.x + sin(ang) * dq.y, -sin(ang) * dq.x + cos(ang) * dq.y);
				vec2 r1 = vec2(0.052, 0.036); vec2 o1 = vec2(0.045, 0.0);
				vec2 r2 = vec2(0.034, 0.03); vec2 o2 = vec2(-0.062, 0.002);
				vec2 e1 = (q - o1) / r1; vec2 e2 = (q - o2) / r2;
				float l1 = length(e1); float l2 = length(e2);
				float e = min(l1, l2);
				vec2 de = l1 < l2 ? e1 / (r1 * max(l1, 0.001)) : e2 / (r2 * max(l2, 0.001));
				float k = calm * mid * (0.6 + 0.4 * fract(hid * 7.1));
				float tr = 1.0 - smoothstep(0.7, 1.0, e);
				float dhe = 0.5 * pp_dss(0.7, 1.0, e) + 0.18 * (pp_dss(1.0, 1.15, e) * (1.0 - smoothstep(1.15, 1.45, e)) - smoothstep(1.0, 1.15, e) * pp_dss(1.15, 1.45, e));
				vec2 gq = dhe * de;
				pg += vec2(cos(ang) * gq.x - sin(ang) * gq.y, sin(ang) * gq.x + cos(ang) * gq.y) * 0.006 * k;
				float tread = 0.5 + 0.5 * sin(q.x * 150.0);
				pc *= 1.0 - tr * k * (0.32 + 0.08 * tread * fine);
				pc = mix(pc, pc * 1.12, smoothstep(1.0, 1.12, e) * (1.0 - smoothstep(1.12, 1.4, e)) * k * 0.6);
			}
		}
		// pebbles: little domes with a contact shadow, fewer in the middle
		{
			float cs = 0.17;
			vec2 g = p / cs + 3.1;
			vec2 gi = floor(g);
			float hid = ps_h(gi + 77.0);
			if (hid < 0.13 * mix(0.25, 1.0, calm)) {
				vec2 hc = ps_h22(gi + 5.0);
				float rr = (0.012 + 0.018 * fract(hid * 31.0)) / cs;
				vec2 d = fract(g) - (0.3 + 0.4 * hc);
				float dl = length(d * vec2(1.0, 1.25));
				float t = clamp(1.0 - dl / rr, 0.0, 1.0);
				float dome = sqrt(max(0.0, 1.0 - pow(dl / rr, 2.0)));
				vec3 pb = mix(vec3(0.34, 0.31, 0.27), vec3(0.52, 0.48, 0.4), fract(hid * 17.0)) * (0.8 + 0.3 * dome);
				float cont = smoothstep(rr * 1.7, rr, dl) * (1.0 - step(0.001, t));
				pc *= 1.0 - 0.35 * cont * mid;
				pc = mix(pc, pb, step(0.001, t) * mid);
				pg += -(d / max(dl, 0.0001)) * (dl / rr) / max(dome, 0.3) * step(0.001, t) * 0.6 * mid;
			}
		}
		pc *= mix(1.0, 0.66, dmp);
		wetk = max(wetk, dmp);
		// weedy, crumbly soil where the path meets the beds
		float edge = smoothstep(0.12, 0.45, lane0) * (1.0 - smoothstep(0.55, 0.92, lane0));
		pc *= 1.0 - 0.18 * edge * smoothstep(0.4, 0.7, nb(p * 2.3 + 1.0, 1.0));
		float weed = edge * smoothstep(0.42, 0.68, nb(p * 1.6 + 6.0, 2.0) * 0.7 + n2 * 0.3);
		pc = mix(pc, c3 * (0.9 + 0.5 * nb(p * 5.0, 1.0)) * vec3(1.0, 1.15, 0.85), weed * 0.75);
		pg *= mid;
		c = mix(c, pc, lane);
		pg *= lane;
		wetk *= lane;
	}
	// weeds creeping in on the far hills
	c = mix(c, c3 * (0.8 + 0.4 * n2), smoothstep(0.55, 0.8, n1 * 0.6 + m1 * 0.4) * ring * 0.7);
	// moonlit sheen on up-facing surfaces only: ridge tops and clod crowns
	vec3 wn = normalize(wnrm);
	float up = smoothstep(0.93, 0.995, wn.y);
	float sheen = up * (0.35 + 0.65 * ridge) * (0.6 + 0.5 * ch);
	c = mix(c, c * 0.6 + moon_col * 0.16, sheen * 0.45 * (1.0 - lane * 0.5));
	// damp ground on the path holds a faint cool moonlit sheen
	c = mix(c, c * 0.8 + moon_col * 0.07, wetk * up * 0.55);
	// the clod relief bends the real normal (world space -> view space); the
	// mesh carries no tangents, so no normal map
	vec2 cg = cf.yz / cell * 0.045 * cl;
	vec2 gn = (vec2(nb(p * 0.3 + vec2(0.01, 0.0) + 4.4, 3.0), nb(p * 0.3 + vec2(0.0, 0.01) + 4.4, 3.0)) - n2) * 2.0 * mid;
	vec3 pn = normalize(wn + vec3(-cg.x - gn.x * 0.3 - pg.x, 0.0, -cg.y - gn.y * 0.3 - pg.y));
	float r = mix(mix(0.95, 0.85, lane), 0.48, wetk);
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = r;
	SPECULAR = 0.3;
	NORMAL = normalize((VIEW_MATRIX * vec4(pn, 0.0)).xyz);
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		vec4 g = glow_pts[i];
		float gd = distance(lpos, g.xyz);
		float a = clamp(1.0 - gd / g.w, 0.0, 1.0);
		glow += a * a;
	}
	EMISSION = c * glow_col * glow * glow_energy;
}
