// Skull Cove: the X dug into the sand (round 5). A small heightfield patch laid
// over the beach: two crossing trenches with damp dark floors, spoil lips of
// fresh sand thrown up along both sides, and a spoil mound by the shovel.
// COLOR.rgb = albedo (sRGB-linear), COLOR.a = fade into the beach at the
// patch's edge; UV.x = damp (trench floor and walls).
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
float dh(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float dn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(dh(i), dh(i + vec3(1,0,0)), f.x), mix(dh(i + vec3(0,1,0)), dh(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(dh(i + vec3(0,0,1)), dh(i + vec3(1,0,1)), f.x), mix(dh(i + vec3(0,1,1)), dh(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float damp = UV.x;
	float fw = length(fwidth(wpos));
	float fine = 1.0 - smoothstep(0.004, 0.02, fw);
	vec3 c = COLOR.rgb;
	// grains and little clods of thrown sand
	float g = dn(wpos * 60.0) * fine;
	float clod = smoothstep(0.62, 0.8, dn(wpos * 14.0 + 3.0));
	c *= 0.9 + 0.16 * g;
	c *= 1.0 - 0.12 * clod * (1.0 - damp);
	// damp patches darker and blotchy in the trench
	c *= 1.0 - 0.18 * damp * dn(wpos * 6.0 + 9.0);
	// the trench walls are in their own shade: darkest where floor meets wall
	c *= 1.0 - 0.35 * UV.y;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float e = 0.02;
	vec3 p1 = wpos * 18.0;
	float n0 = dn(p1);
	vec3 gr = vec3(dn(p1 + vec3(e, 0, 0)) - n0, 0.0, dn(p1 + vec3(0, 0, e)) - n0) / e * 18.0;
	vec3 pn = normalize(wn - gr * 0.012 * fine);
	NORMAL = normalize((VIEW_MATRIX * vec4(pn, 0.0)).xyz);
	ALBEDO = stage_light(c, wpos);
	ALPHA = COLOR.a;
	ROUGHNESS = mix(0.95, 0.6, damp);
	SPECULAR = mix(0.25, 0.4, damp);
}
