// The arena kit look for props merged into one mesh on the web build.
// UV.xy + UV2.x = albedo (linear), UV2.y = roughness, COLOR.rgb * COLOR.a * 8 = glow.
shader_type spatial;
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
varying vec3 gpos;
void vertex() { wpos = VERTEX; gpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float edge = 1.0 - abs(dot(normalize(NORMAL), fn));
	NORMAL = normalize(mix(NORMAL, fn, facet));
	float m = vn(wpos * 2.3) * 0.6 + vn(wpos * 9.0) * 0.4;
	float occ = mix(0.62, 1.0, smoothstep(-0.05, 0.55, wpos.y));
	float rr = clamp(UV2.y + (m - 0.5) * 0.15, 0.05, 1.0);
	vec3 alb = vec3(UV.x, UV.y, UV2.x) * (1.0 + (m - 0.5) * grain * 2.0) * occ;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	alb = weather2(alb, gpos, edge, wn, rr);
	ALBEDO = stage_light(alb, gpos);
	ROUGHNESS = rr;
	SPECULAR = 0.45;
	EMISSION = COLOR.rgb * COLOR.a * 8.0;
}
