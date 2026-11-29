// Bog Shack ground (round 7). Off the lane it is the kit's grass-and-earth
// floor (same lift, island sink and wet shore band, so ArenaKit.ground_y()
// still matches). The fight lane is no longer one flat speckled olive field:
// it is wet, trampled bog mud broken up into
//  - puddles of standing water that mirror the dusk sky glow (warm misty
//    horizon, teal zenith) with a dark wet rim and a bright meniscus,
//  - cushions of moss with a lit crown and a darker foot,
//  - darker, glossier damp ground and lighter, drier crusted humps,
//  - squelched boot prints holding a little water.
// Contrast rises toward the lane edges and stays low in the middle band
// where the fighters stand, so they keep reading as the brightest things.
// The real normal gets the hill slope (from the lift) plus the small relief.
// Round 8 (review: "one flat speckled field, no shape, mud patches add speckle
// not structure, no banks"): the floor has real form, mirrored in
// ArenaKit/bog_shack ground_y(): a firm fight path at y = 0 with ragged edges,
// lower boggy margins that dip toward the pools, and every pool sunk into a
// hollow under soft earth banks. Colour follows that shape in big calm zones:
// packed warm earth on the path (a worn, drier walking line, a few damp
// patches), a dark grassy shoulder where it drops away, and in the margins
// broad moss mats over black wet peat with a few dark standing puddles. The
// fine speckle (boot prints, grain, flecks, small bright puddles) is gone.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform int pattern = 0;
uniform vec3 c1 : source_color = vec3(0.22, 0.32, 0.16);
uniform vec3 c2 : source_color = vec3(0.32, 0.41, 0.17);
uniform vec3 c3 : source_color = vec3(0.23, 0.17, 0.12);
uniform vec3 c4 : source_color = vec3(0.43, 0.44, 0.2);
uniform float hill = 0.6;
uniform vec2 island = vec2(0.0);
uniform vec2 island_c = vec2(0.0);
uniform float island_sink = 1.4;
uniform float shore_wet = 0.0;
uniform vec3 lane_col : source_color = vec3(0.29, 0.22, 0.15);
uniform float lane_amt = 0.7;
uniform float breakup = 0.0;
uniform vec3 sky_zen : source_color = vec3(0.145, 0.275, 0.35);
uniform vec3 sky_hor : source_color = vec3(0.95, 0.69, 0.44);
uniform vec3 mist : source_color = vec3(0.54, 0.64, 0.59);
uniform vec3 sun_dir = vec3(-0.35, 0.1, -0.93);
uniform vec3 moss_a : source_color = vec3(0.24, 0.34, 0.1);
uniform vec3 moss_b : source_color = vec3(0.55, 0.64, 0.22);
uniform vec4 glow_pts[12];
uniform int glow_count = 0;
uniform float glow_energy = 1.2;
uniform vec3 glow_col : source_color = vec3(1.0, 0.75, 0.35);
uniform vec4 pools[6];
uniform int pool_n = 0;
uniform float pool_wy = -0.27;
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
varying vec3 lpos;
varying vec3 wnrm;
varying float ring;
varying float vm;
varying float vpe;
float nz(vec2 p) { return texture(noise_tex, p).r; }
float nzl(vec2 p, float l) { return textureLod(noise_tex, p, l).r; }
float pool_e(vec2 w) {
	float pe = 9.0;
	for (int i = 0; i < pool_n; i++) {
		vec4 pl = pools[i];
		vec2 d = (w - pl.xy) / pl.zw;
		float l = length(d);
		if (l > 3.0) continue;
		float a = atan(d.y, d.x);
		float fi = float(i);
		float r = 1.0 + 0.12 * sin(3.0 * a + fi * 1.7) + 0.07 * sin(5.0 * a + fi * 2.9 + 1.0) + 0.04 * sin(9.0 * a + fi * 0.6 + 2.0);
		pe = min(pe, l / r);
	}
	return pe;
}
float bog_m(vec2 w) {
	float lz = w.y - 0.2;
	float wd = lz < 0.0 ? 1.25 + 0.2 * sin(w.x * 0.47 + 0.6) + 0.09 * sin(w.x * 1.31 + 2.1) : 1.2 + 0.18 * sin(w.x * 0.53 + 2.4) + 0.08 * sin(w.x * 1.17 + 0.3);
	return smoothstep(wd, wd + 0.85, abs(lz));
}
float bog_lift(vec2 w, float y) {
	float m = bog_m(w);
	y += m * (-0.11 + 0.03 * sin(w.x * 0.9 + w.y * 1.3) * sin(w.y * 0.7 - w.x * 0.4));
	float pe = pool_e(w);
	y -= 0.04 * (1.0 - smoothstep(1.4, 2.4, pe));
	y += 0.035 * exp(-pow((pe - 1.36) / 0.17, 2.0));
	float wt = 1.0 - smoothstep(0.97, 1.3, pe);
	return mix(y, min(y, pool_wy), wt);
}
float lift(vec2 w) {
	float d = length(vec2(w.x * 0.55, w.y > 0.0 ? w.y * 0.42 : w.y));
	float rg = smoothstep(4.5, 9.0, d);
	float n = textureLod(noise_tex, w * 0.035, 0.0).r;
	float y = (n - 0.35) * hill * rg + rg * rg * 1.2 * sign(hill);
	if (island.x > 0.0) {
		float e = length((w - island_c) / island);
		y -= smoothstep(0.92, 1.12, e) * island_sink;
	}
	return bog_lift(w, y);
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(vec2(w.x * 0.55, w.z > 0.0 ? w.z * 0.42 : w.z));
	ring = smoothstep(4.5, 9.0, d);
	VERTEX.y += lift(w.xz);
	vm = bog_m(w.xz);
	vpe = pool_e(w.xz);
	float e = 0.08;
	float hx = lift(w.xz + vec2(e, 0.0)) - lift(w.xz - vec2(e, 0.0));
	float hz = lift(w.xz + vec2(0.0, e)) - lift(w.xz - vec2(0.0, e));
	wnrm = normalize(vec3(-hx, 2.0 * e, -hz));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
}
void fragment() {
	vec2 p = wpos.xz;
	float pw = length(fwidth(p));
	float mid = 1.0 - smoothstep(0.04, 0.16, pw);
	float n1 = nz(p * 0.11); float n2 = nz(p * 0.6); float n3 = nz(p * 2.4);
	// ---- off the lane: the kit's grass and earth (calmer: round 8 halves
	// the fine mottling and the bright flecks) ----
	float n4 = nz(p * 7.7);
	vec3 c = mix(c1, c2, smoothstep(0.3, 0.75, n2));
	c = mix(c, c1 * 0.7, smoothstep(0.55, 0.8, nz(p * 0.23 + 0.4)) * 0.6);
	float bare = smoothstep(0.62, 0.8, n1 + (n3 - 0.5) * 0.35) * (1.0 - ring * 0.5);
	c = mix(c, c3 * (0.9 + 0.2 * n4), bare);
	float fleck = smoothstep(0.82, 0.86, nz(p * 5.3));
	c = mix(c, c4, fleck * (1.0 - bare) * 0.35);
	c *= 0.84 + 0.22 * n3 * (0.8 + 0.4 * n4);
	vec2 nm = vec2(nz(p * 2.4 + vec2(0.02, 0.0)) - n3, nz(p * 2.4 + vec2(0.0, 0.02)) - n3) * 3.0;
	float r = 0.85;
	{
		float m1 = nz(p * 0.045 + 11.0) * 0.6 + nz(p * 0.12 + 7.0) * 0.4;
		float m2 = nz(p * 0.07 + 41.0);
		c *= mix(1.0, 0.84 + 0.32 * m1, 0.6);
		c = mix(c, c * vec3(1.06, 1.0, 0.9), smoothstep(0.5, 0.8, m2) * 0.36);
	}
	if (breakup > 0.0) {
		float b1 = nz(p * 0.045 + 21.0); float b2 = nz(p * 0.13 + 4.0);
		c *= mix(1.0, 0.72 + 0.5 * b1 * (0.6 + 0.8 * b2), breakup);
	}
	// ---- the bog: shaped zones across the whole island interior ----
	float bogA = (1.0 - smoothstep(7.0, 9.5, abs(p.x) + n1 * 1.5)) * (1.0 - smoothstep(4.6, 6.4, -p.y + n1 * 1.2));
	bogA *= clamp(lane_amt * 1.4, 0.0, 1.0);
	vec3 emis = vec3(0.0);
	vec3 vd = normalize(wpos - CAMERA_POSITION_WORLD);
	if (bogA > 0.002) {
		float lz = p.y - 0.2;
		float m = clamp(vm, 0.0, 1.0);
		// big, calm fields (metres to tens of metres): no fine speckle
		float L1 = nzl(p * 0.05 + vec2(3.1, 7.7), 4.0);
		float L2 = nzl(p * 0.13 + vec2(8.3, 1.9), 3.0);
		float L3 = nzl(p * vec2(0.22, 0.5) + vec2(2.2, 5.5), 2.0);
		// -- the firm path: packed warm earth --
		vec3 earth = lane_col * vec3(1.06, 1.0, 0.94);
		earth = mix(earth * vec3(1.1, 1.03, 0.92), earth * vec3(0.8, 0.85, 0.88), smoothstep(0.3, 0.7, L2));
		earth *= 0.86 + 0.28 * L1;
		// the worn walking line: drier, a little lighter and smoother
		float walk = exp(-pow((lz + (L1 - 0.5) * 0.5) / 0.65, 2.0));
		earth = mix(earth, earth * vec3(1.16, 1.12, 1.04), walk * 0.6);
		// long soft smears pressed along the lane
		earth *= 0.94 + 0.12 * L3;
		// a few calm damp hollows (darker, slicker), away from the walking line
		float damp = smoothstep(0.56, 0.66, nzl(p * vec2(0.1, 0.22) + vec2(5.1, 2.7), 3.0)) * (1.0 - walk * 0.8);
		earth *= 1.0 - 0.22 * damp;
		float er = mix(0.82, 0.45, damp);
		// -- the shoulder: where the path drops away, dark and grass-lined --
		float sh = smoothstep(0.02, 0.3, m) * (1.0 - smoothstep(0.45, 0.85, m));
		vec3 shc = mix(lane_col * 0.62, moss_a * 0.75, 0.45 + 0.3 * L2);
		// -- the margins: broad moss mats over black, wet peat --
		float near = 1.0 - smoothstep(1.25, 2.3, vpe);
		float mg = max(smoothstep(0.35, 0.85, m), near);
		float MZ = nzl(p * 0.16 + vec2(9.1, 3.3), 3.0) * 0.75 + nzl(p * 0.45 + 1.7, 2.0) * 0.25;
		float maw = max(0.015, fwidth(MZ) * 1.5);
		float moss = smoothstep(0.5, 0.5 + maw * 2.0, MZ) * (1.0 - near * 0.6);
		vec3 mo = mix(moss_a * 0.9, moss_b * 0.8, smoothstep(0.35, 0.75, L2 * 0.6 + nzl(p * 0.6 + 4.0, 2.0) * 0.4));
		float mfoot = smoothstep(0.44, 0.5, MZ) * (1.0 - moss);   // a darker rim round each mat
		vec3 peat = lane_col * vec3(0.42, 0.4, 0.36);
		vec3 bog = mix(peat * (0.85 + 0.3 * L2), mo, moss);
		bog *= 1.0 - 0.3 * mfoot;
		float br = mix(0.28, 0.9, moss);
		// standing water in the low peat: a few broad, dark mirror puddles
		float pz = nzl(p * vec2(0.12, 0.17) + vec2(1.3, 8.7), 3.0);
		float paw = max(0.01, fwidth(pz) * 1.5);
		float pud = smoothstep(0.64, 0.64 + paw, pz) * smoothstep(0.55, 0.9, mg) * (1.0 - moss);
		float pwet = smoothstep(0.6, 0.64, pz) * (1.0 - pud) * smoothstep(0.55, 0.9, mg);
		bog *= 1.0 - 0.35 * pwet * (1.0 - moss);
		// wet and dark close to the pools (the banks under the pool decal match)
		float bank = 1.0 - smoothstep(1.02, 1.45, vpe);
		bog = mix(bog, peat * 0.7, bank * 0.8);
		br = mix(br, 0.2, max(bank, pwet * 0.6));
		// combine path -> shoulder -> margin
		vec3 lc = mix(earth, shc, sh);
		lc = mix(lc, bog, mg);
		float lr = mix(mix(er, 0.7, sh), br, mg);
		// the dusk sky in the puddles: darker than the old bright ones
		vec2 wq = p * 0.8 + vec2(TIME * 0.01, TIME * 0.007);
		vec2 wv = vec2(nz(wq + vec2(0.02, 0.0)) - nz(wq), nz(wq + vec2(0.0, 0.02)) - nz(wq)) * 0.5;
		vec3 rf = reflect(vd, normalize(vec3(-wv.x, 1.0, -wv.y)));
		float ry = max(rf.y, 0.0);
		float sunward = pow(max(dot(normalize(rf.xz + vec2(0.0, 1e-4)), normalize(sun_dir.xz)), 0.0), 3.0);
		vec3 skyc = mix(mix(mist, sky_hor, 0.7 + 0.3 * sunward) * vec3(1.0, 0.92, 0.82), sky_zen, smoothstep(0.35, 0.95, ry));
		float az2 = atan(rf.x, -rf.z);
		float trunks = smoothstep(0.54, 0.6, nz(vec2(az2 * 2.4, 0.37)));
		float canopy = smoothstep(0.24, 0.32, ry + (nz(vec2(az2 * 1.7, 0.9)) - 0.5) * 0.12);
		vec3 refl = mix(skyc, vec3(0.04, 0.05, 0.04), clamp(max(trunks * 0.9, canopy * 0.85), 0.0, 1.0));
		float cosv = clamp(dot(vec3(0.0, 1.0, 0.0), -vd), 0.0, 1.0);
		float fres = mix(0.25, 0.8, pow(1.0 - cosv, 3.0));
		lc = mix(lc, vec3(0.025, 0.03, 0.022), pud);
		lr = mix(lr, 0.05, pud);
		emis += refl * fres * 0.6 * pud * mid;
		// wet peat and damp hollows pick up a faint sheen of the sky
		float wetness = max(damp * (1.0 - mg) * 0.6, (1.0 - moss) * mg * 0.8) * (1.0 - pud);
		emis += skyc * pow(1.0 - cosv, 4.0) * 0.22 * wetness * mid;
		// relief: the path is smooth, moss mats a little lumpy
		vec2 mn = nm * mix(0.15, 0.5, moss * mg) * mid;
		mn *= 1.0 - pud;
		c = mix(c, lc, bogA);
		r = mix(r, lr, bogA);
		nm = mix(nm, mn, bogA);
		emis *= bogA;
	}
	if (shore_wet > 0.0 && island.x > 0.0) {
		float e = length((p - island_c) / island);
		float band = smoothstep(0.7, 0.93, e) * shore_wet;
		c *= mix(1.0, 0.62, band);
		r = mix(r, 0.12, band);
	}
	nm *= 1.0 - smoothstep(0.03, 0.12, pw) * 0.75;
	vec3 wn = normalize(wnrm);
	vec3 pn = normalize(wn + vec3(-nm.x * 0.25, 0.0, -nm.y * 0.25));
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = r;
	NORMAL = normalize((VIEW_MATRIX * vec4(pn, 0.0)).xyz);
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		vec4 g = glow_pts[i];
		float d = distance(lpos, g.xyz);
		float a = clamp(1.0 - d / g.w, 0.0, 1.0);
		glow += a * a;
	}
	EMISSION = emis + c * glow_col * glow * glow_energy;
}
