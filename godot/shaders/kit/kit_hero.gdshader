// Kit material for hero props (graphics thread); never merged, so it keeps
// its own carving, moss and wet base.
// Arena kit surface (graphics thread). Sculpted props: soft facets, a two-tone
// gradient by height, fine mottling so big shapes don't read as flat plastic,
// contact darkening near the floor and optional glow. Compatibility-safe.
shader_type spatial;
uniform vec3 base : source_color = vec3(0.5);
uniform vec3 top : source_color = vec3(0.7);
uniform float y0 = 0.0;
uniform float y1 = 3.0;
uniform float rough = 0.7;
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_energy = 0.0;
uniform float facet = 0.3;
uniform float grain = 0.1;
#include "res://shaders/kit/kit_common.gdshaderinc"
// Hero props: carved cracks, moss on top-facing surfaces, a wet dark base.
uniform float crack = 0.0;
uniform float crack_scale = 1.2;
uniform float moss = 0.0;
uniform vec3 moss_col : source_color = vec3(0.25, 0.4, 0.15);
uniform float wet_y = -100.0;
uniform float strata = 0.0;
varying vec3 wpos;
vec2 hh22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
float vedge(vec2 q) {
	vec2 i = floor(q); vec2 f = fract(q);
	float d1 = 8.0, d2 = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + hh22(i + g) - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return 1.0 - smoothstep(0.0, 0.06, d2 - d1);
}
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = 1.0 - abs(dot(normalize(NORMAL), fn));
	NORMAL = normalize(mix(NORMAL, fn, facet));
	float t = clamp((wpos.y - y0) / max(0.001, y1 - y0), 0.0, 1.0);
	float m = vn(wpos * 2.3) * 0.6 + vn(wpos * 9.0) * 0.4;
	float occ = mix(0.62, 1.0, smoothstep(-0.05, 0.55, wpos.y));
	float rr = clamp(rough + (m - 0.5) * 0.15, 0.05, 1.0);
	vec3 alb = mix(base, top, t) * (1.0 + (m - 0.5) * grain * 2.0) * occ;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	alb = weather2(alb, wpos, edge, wn, rr);
	if (crack > 0.0) {
		vec3 an = abs(wn);
		vec2 q = an.y > max(an.x, an.z) ? wpos.xz : (an.x > an.z ? wpos.zy : wpos.xy);
		q += vec2(kn(wpos * 0.8), kn(wpos * 0.8 + 3.0)) * 0.8;
		float e = vedge(q * crack_scale) * smoothstep(0.3, 0.6, kn(wpos * 0.5 + 1.0)) + vedge(q * crack_scale * 3.1) * 0.35;
		alb = mix(alb, alb * 0.22, clamp(e, 0.0, 1.0) * crack);
		rr = mix(rr, 1.0, e * crack * 0.5);
	}
	if (strata > 0.0) {
		float b = sin(wpos.y * 3.2 + kn(wpos * 0.6) * 4.0);
		alb *= 1.0 - strata * 0.18 * smoothstep(0.6, 1.0, b);
	}
	if (moss > 0.0) {
		float mz = smoothstep(0.25, 0.75, wn.y + (kn(wpos * 1.9) - 0.5) * 0.7) * moss;
		alb = mix(alb, moss_col * (0.75 + 0.5 * kn(wpos * 6.0)), mz);
		rr = mix(rr, 0.95, mz);
	}
	float wb = 1.0 - smoothstep(wet_y, wet_y + 0.7, wpos.y);
	alb *= mix(1.0, 0.5, wb);
	rr = mix(rr, 0.15, wb);
	ALBEDO = stage_light(alb, wpos);
	ROUGHNESS = rr;
	SPECULAR = mix(0.45, 0.7, wb);
	EMISSION = glow * glow_energy;
}
