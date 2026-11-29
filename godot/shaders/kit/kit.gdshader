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
varying vec3 wpos;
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
	ALBEDO = stage_light(alb, wpos);
	ROUGHNESS = rr;
	SPECULAR = 0.45;
	EMISSION = glow * glow_energy;
}
