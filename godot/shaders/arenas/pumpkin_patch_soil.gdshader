// Pumpkin Patch soil (round 4 art pass). Replaces the pink-mauve felt with its
// fine diagonal hatching: dark brown tilled earth broken into Voronoi clods
// (0.3 to 0.5 m) with darkened cracks between them, drier and lighter on the
// furrow ridges, damp and dark in the troughs, and a cool moonlit blue-grey
// sheen only where the surface faces up toward the sky. The furrow mounds get
// real normals from the same sine the vertex lift uses (the kit floor lifted
// them but lit them flat). The fight lane is packed, smoother and a little
// lighter so dark toys read. Broad 3 to 5 m colour drifts stop any tiling.
// Same vertex lift as ground_kit, so ArenaKit.ground_y() still matches.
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
// Voronoi clods: x = distance to the cell edge, y = cell id, z = distance to the centre
vec3 clods(vec2 p) {
	vec2 gi = floor(p); vec2 gf = fract(p);
	float md = 8.0; float md2 = 8.0; vec2 mid = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		vec2 pt = o + 0.1 + 0.8 * ps_h22(gi + o) - gf;
		float dd = dot(pt, pt);
		if (dd < md) { md2 = md; md = dd; mid = gi + o; } else if (dd < md2) { md2 = dd; }
	}
	return vec3(sqrt(md2) - sqrt(md), ps_h(mid), sqrt(md));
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
	// clods 0.3 to 0.5 m across (warped so they never tile), crumbs inside,
	// soft dark seams between them that fade out with distance
	vec2 wp = p + (vec2(nb(p * 0.6 + 3.3, 2.0), nb(p * 0.6 + 8.1, 2.0)) - 0.5) * 0.35;
	vec3 vc = clods(wp / 0.36 + vec2(0.0, fs * 0.15));
	float crack = 1.0 - smoothstep(0.03, 0.16, vc.x);
	float dome = 1.0 - smoothstep(0.1, 0.65, vc.z);
	float cl = (1.0 - lnm * 0.8);
	c *= mix(1.0, 0.86 + 0.26 * vc.y, mid * cl);
	c *= mix(1.0, 0.93 + 0.14 * dome, mid * cl);
	c *= 1.0 - 0.1 * crack * fine * cl;
	vec3 vc2 = clods(p / 0.12 + 7.0);
	c *= 1.0 - 0.1 * (1.0 - smoothstep(0.03, 0.12, vc2.x)) * fine * cl;
	// the packed lane: lighter, smoother, a few scuffs
	float lane = (1.0 - smoothstep(0.9 + n1 * 0.6, 2.3 + n1 * 0.8, abs(p.y - 0.2))) * (1.0 - smoothstep(4.6, 7.4, abs(p.x) + n1 * 1.6));
	lane *= lane_amt;
	c = mix(c, lane_col * (0.88 + 0.24 * n2), lane);
	// weeds creeping in on the far hills
	c = mix(c, c3 * (0.8 + 0.4 * n2), smoothstep(0.55, 0.8, n1 * 0.6 + m1 * 0.4) * ring * 0.7);
	// moonlit sheen on up-facing surfaces only: ridge tops and clod crowns
	vec3 wn = normalize(wnrm);
	float up = smoothstep(0.93, 0.995, wn.y);
	float sheen = up * (0.35 + 0.65 * ridge) * mix(0.6, 0.6 + 0.4 * dome, mid);
	c = mix(c, c * 0.6 + moon_col * 0.16, sheen * 0.45 * (1.0 - lane * 0.5));
	// gentle normal: clod domes and cracks near the camera only
	vec2 nm = vec2(0.0);
	nm += (vec2(nb(p * 0.3 + vec2(0.01, 0.0) + 4.4, 3.0), nb(p * 0.3 + vec2(0.0, 0.01) + 4.4, 3.0)) - n2) * 2.0 * mid;
	float r = mix(0.95, 0.85, lane);
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = r;
	SPECULAR = 0.3;
	NORMAL_MAP = normalize(vec3(-nm.x, -nm.y, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		vec4 g = glow_pts[i];
		float gd = distance(lpos, g.xyz);
		float a = clamp(1.0 - gd / g.w, 0.0, 1.0);
		glow += a * a;
	}
	EMISSION = c * glow_col * glow * glow_energy;
}
