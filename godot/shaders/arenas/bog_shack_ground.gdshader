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
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
varying vec3 lpos;
varying vec3 wnrm;
varying float ring;
float bg_h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec2 bg_h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float nz(vec2 p) { return texture(noise_tex, p).r; }
float nzl(vec2 p, float l) { return textureLod(noise_tex, p, l).r; }
float lift(vec2 w) {
	float d = length(vec2(w.x * 0.55, w.y > 0.0 ? w.y * 0.42 : w.y));
	float rg = smoothstep(4.5, 9.0, d);
	float n = textureLod(noise_tex, w * 0.035, 0.0).r;
	float y = (n - 0.35) * hill * rg + rg * rg * 1.2 * sign(hill);
	if (island.x > 0.0) {
		float e = length((w - island_c) / island);
		y -= smoothstep(0.92, 1.12, e) * island_sink;
	}
	return y;
}
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(vec2(w.x * 0.55, w.z > 0.0 ? w.z * 0.42 : w.z));
	ring = smoothstep(4.5, 9.0, d);
	VERTEX.y += lift(w.xz);
	float e = 0.15;
	float hx = lift(w.xz + vec2(e, 0.0)) - lift(w.xz - vec2(e, 0.0));
	float hz = lift(w.xz + vec2(0.0, e)) - lift(w.xz - vec2(0.0, e));
	wnrm = normalize(vec3(-hx, 2.0 * e, -hz));
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
}
void fragment() {
	vec2 p = wpos.xz;
	float pw = length(fwidth(p));
	float fine = 1.0 - smoothstep(0.015, 0.07, pw);
	float mid = 1.0 - smoothstep(0.04, 0.16, pw);
	float n1 = nz(p * 0.11); float n2 = nz(p * 0.6); float n3 = nz(p * 2.4);
	// ---- off the lane: the kit's grass and earth ----
	float n4 = nz(p * 7.7);
	vec3 c = mix(c1, c2, smoothstep(0.3, 0.75, n2));
	c = mix(c, c1 * 0.7, smoothstep(0.55, 0.8, nz(p * 0.23 + 0.4)) * 0.6);
	float bare = smoothstep(0.62, 0.8, n1 + (n3 - 0.5) * 0.35) * (1.0 - ring * 0.5);
	c = mix(c, c3 * (0.8 + 0.4 * n4), bare);
	float fleck = smoothstep(0.82, 0.86, nz(p * 5.3));
	c = mix(c, c4, fleck * (1.0 - bare) * 0.8);
	c *= 0.72 + 0.4 * n3 * (0.7 + 0.6 * n4);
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
	// ---- the lane: wet trampled bog ----
	float lane0 = (1.0 - smoothstep(1.0 + n2 * 0.5, 2.5 + n2 * 0.7, abs(p.y - 0.2))) * (1.0 - smoothstep(4.8, 7.8, abs(p.x) + n1 * 1.5));
	float lane = lane0 * clamp(lane_amt * 1.3, 0.0, 1.0);
	vec3 emis = vec3(0.0);
	vec3 vd = normalize(wpos - CAMERA_POSITION_WORLD);
	if (lane0 > 0.002) {
		float lz = p.y - 0.2;
		float az = abs(lz);
		// 0 in the fighters' band, 1 out at the edges
		float edge = smoothstep(0.35, 1.25, az + (n2 - 0.5) * 0.3);
		float k = mix(0.4, 1.0, edge);
		// mud: brown, smeared, with drier crusted humps and dark wet hollows
		float sm = nzl(vec2(p.x * 0.12, p.y * 0.35) + 2.0, 2.0);
		float hump = smoothstep(0.5, 0.64, nzl(p * 0.2 + 7.3, 3.0) + (n3 - 0.5) * 0.08);
		vec3 mc = lane_col * (0.82 + 0.3 * sm);
		mc = mix(mc, mc * vec3(1.32, 1.25, 1.1) + vec3(0.02, 0.018, 0.01), hump * 0.55 * k);
		float damp = smoothstep(0.5, 0.62, nzl(p * vec2(0.08, 0.16) + vec2(5.1, 2.7), 3.0) + (n2 - 0.5) * 0.06);
		mc *= mix(1.0, 0.6, damp * k);
		// a dark, glossy wet-mud bank along the ragged lane edge
		float bank = smoothstep(0.08, 0.45, lane0) * (1.0 - smoothstep(0.6, 0.95, lane0));
		bank *= 0.75 + 0.5 * nzl(p * 0.3 + 4.0, 1.0);
		mc = mix(mc, mc * vec3(0.55, 0.5, 0.45), clamp(bank, 0.0, 1.0));
		damp = max(damp, bank * 0.8);
		// a fine smeared grain in the mud, pressed along the lane
		mc *= 1.0 - 0.1 * smoothstep(0.4, 0.75, nz(vec2(p.x * 1.4, p.y * 5.0) + 3.0)) * fine;
		float mr = mix(mix(0.62, 0.86, hump), 0.3, damp);
		vec2 mn = nm * 0.6 * mid;
		// moss cushions: patchy, lit crowns and dark feet, fewer in the middle
		float mz = nzl(p * 0.16 + vec2(9.1, 3.3), 3.0) * 0.8 + nzl(p * 0.8 + 1.7, 1.5) * 0.2;
		float mth = mix(0.68, 0.565, edge);
		float maw = max(0.02, fwidth(mz) * 1.5);
		float moss = smoothstep(mth, mth + maw, mz) * (1.0 - damp * 0.7);
		float cush = nz(p * 9.0 + 4.0) * 0.6 + nz(p * 3.2 + 2.0) * 0.4;
		vec3 mo = mix(moss_a, moss_b, smoothstep(0.35, 0.8, cush)) * (0.8 + 0.3 * smoothstep(mth, mth + 0.08, mz));
		mo *= mix(1.0, 0.85 + 0.3 * smoothstep(0.4, 0.7, nz(p * 22.0)), fine);
		float mfoot = smoothstep(mth - 0.025, mth, mz) * (1.0 - moss);
		mc *= 1.0 - 0.35 * mfoot * k;
		mc = mix(mc, mo, moss);
		mr = mix(mr, 0.92, moss);
		mn += (vec2(nz(p * 9.0 + 4.02) - nz(p * 9.0 + 4.0), nz(p * 9.0 + vec2(4.0, 4.02)) - nz(p * 9.0 + 4.0)) * 9.0) * moss * fine;
		// squelched boot prints holding water, along the walking lines
		float pr = 0.0;
		{
			vec2 cs = vec2(0.5, 0.34);
			vec2 g = vec2(p.x, lz) / cs;
			vec2 gi = floor(g);
			float hid = bg_h(gi + 13.0);
			if (hid < 0.3 && az < 1.6) {
				vec2 hc = bg_h22(gi + 3.0);
				vec2 ctr = (gi + 0.5 + (hc - 0.5) * 0.3) * cs;
				float ang = (fract(hid * 11.3) < 0.5 ? 0.0 : 3.14159) + (hc.y - 0.5) * 0.5;
				vec2 dq = vec2(p.x, lz) - ctr;
				vec2 q = vec2(cos(ang) * dq.x + sin(ang) * dq.y, -sin(ang) * dq.x + cos(ang) * dq.y);
				float e = min(length((q - vec2(0.045, 0.0)) / vec2(0.055, 0.038)), length((q - vec2(-0.062, 0.0)) / vec2(0.036, 0.032)));
				pr = (1.0 - smoothstep(0.75, 1.0, e)) * k * mid;
				float rim = smoothstep(1.0, 1.1, e) * (1.0 - smoothstep(1.1, 1.4, e));
				mc *= 1.0 - pr * 0.4 * (1.0 - moss);
				mc = mix(mc, mc * 1.15, rim * k * 0.5 * (1.0 - moss));
			}
		}
		// puddles: standing water that mirrors the dusk glow. Big ones out at
		// the edges, only small ones in the fighters' band.
		float pz = nzl(p * vec2(0.075, 0.1) + vec2(1.3, 8.7), 3.0) + (nzl(p * 0.7 + 3.0, 2.0) - 0.5) * 0.03;
		float pth = mix(0.72, 0.6, edge);
		float paw = max(0.012, fwidth(pz) * 1.5);
		float pud = smoothstep(pth, pth + paw, pz) * (1.0 - moss);
		float pwet = smoothstep(pth - 0.05, pth, pz) * (1.0 - pud);   // dark wet ring round each puddle
		float men = smoothstep(pth, pth + paw, pz) * (1.0 - smoothstep(pth + paw, pth + paw * 2.5, pz)) * (1.0 - moss);
		pud = max(pud, pr * 0.8 * (1.0 - moss));
		mc *= 1.0 - 0.5 * pwet * (1.0 - moss);
		mr = mix(mr, 0.22, pwet);
		// the mirror: warm misty horizon toward the low sun, teal overhead,
		// a dark band of reflected treeline; ripples only wobble it a little
		vec2 wq = p * 0.8 + vec2(TIME * 0.01, TIME * 0.007);
		vec2 wv = vec2(nz(wq + vec2(0.02, 0.0)) - nz(wq), nz(wq + vec2(0.0, 0.02)) - nz(wq)) * 0.6;
		vec3 rf = reflect(vd, normalize(vec3(-wv.x, 1.0, -wv.y)));
		float ry = max(rf.y, 0.0);
		float sunward = pow(max(dot(normalize(rf.xz + vec2(0.0, 1e-4)), normalize(sun_dir.xz)), 0.0), 3.0);
		vec3 skyc = mix(mix(mist, sky_hor, 0.78 + 0.22 * sunward) * vec3(1.05, 0.95, 0.85), sky_zen, smoothstep(0.35, 0.95, ry));
		// mirrored cypress: trunk columns over misty gaps, canopy higher up
		float az2 = atan(rf.x, -rf.z);
		float tcol = nz(vec2(az2 * 2.4, 0.37)) + sin(ry * 30.0 + az2 * 4.0) * 0.012;
		float trunks = smoothstep(0.54, 0.6, tcol) * (0.8 + 0.2 * smoothstep(0.1, 0.4, ry));
		float canopy = smoothstep(0.24, 0.32, ry + (nz(vec2(az2 * 1.7, 0.9)) - 0.5) * 0.12);
		float trees = clamp(max(trunks * 0.9, canopy * 0.8), 0.0, 1.0);
		vec3 refl = mix(skyc, vec3(0.05, 0.07, 0.05) + sky_hor * 0.04, trees * 0.85);
		// darker toward the near edge of each puddle (less sky, more depth)
		refl *= 0.75 + 0.25 * smoothstep(pth, pth + 0.06, pz);
		float cosv = clamp(dot(vec3(0.0, 1.0, 0.0), -vd), 0.0, 1.0);
		float fres = mix(0.35, 1.0, pow(1.0 - cosv, 3.0));
		float glint = pow(max(dot(rf, normalize(sun_dir)), 0.0), 160.0) * 2.0;
		mc = mix(mc, vec3(0.03, 0.035, 0.025), pud);
		mr = mix(mr, 0.05, pud);
		emis += (refl * fres * mix(0.9, 1.35, edge) + sky_hor * glint) * pud * mid;
		emis += skyc * men * 0.45 * mid;
		// wet mud and the bank pick up a faint sheen of the dusk sky
		emis += skyc * pow(1.0 - cosv, 4.0) * 0.35 * damp * (1.0 - moss) * (1.0 - pud) * mid;
		mn *= 1.0 - pud;
		c = mix(c, mc, lane);
		r = mix(r, mr, lane);
		nm = mix(nm, mn, lane);
		emis *= lane;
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
