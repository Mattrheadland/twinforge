// Pumpkin Patch hand-built props (round 3 art pass): the hay bales and the
// scarecrow's burlap head in one vertex-coloured mesh.
// COLOR.rgb = linear albedo, COLOR.a = cavity. UV.x = material: 0 straw bale,
// 1 loose straw, 2 burlap. On bales UV.y = position along the bale (m) and
// UV2 = position across it (m), so strands run lengthwise and the twine bands
// sit at fixed spots; the cut ends get bristly stubble instead.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform vec3 twine_col : source_color = vec3(0.42, 0.27, 0.16);
uniform float half_len = 0.9;
varying vec3 wpos;
float pp_h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float pp_n(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(pp_h(i), pp_h(i + vec3(1,0,0)), f.x), mix(pp_h(i + vec3(0,1,0)), pp_h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(pp_h(i + vec3(0,0,1)), pp_h(i + vec3(1,0,1)), f.x), mix(pp_h(i + vec3(0,1,1)), pp_h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float pp_aa(float q) { return 1.0 - smoothstep(0.18, 0.45, fwidth(q)); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 alb = COLOR.rgb;
	float cav = COLOR.a;
	float id = floor(UV.x + 0.001);
	float rough = 0.9;
	float spec = 0.3;
	if (id < 0.5) {
		float lx = UV.y;
		vec2 c = UV2;
		float endf = smoothstep(half_len - 0.06, half_len - 0.01, abs(lx));
		// strands: stretched noise along the bale, two scales, faded by distance
		float sa = pp_n(vec3(lx * 1.5, c.x * 22.0, c.y * 22.0));
		float sb = pp_n(vec3(lx * 3.0, c.x * 55.0, c.y * 55.0));
		float fa = pp_aa(c.x * 22.0 + c.y * 22.0);
		float fb = pp_aa(c.x * 55.0 + c.y * 55.0);
		float strand = mix(0.5, sa, fa) * 0.6 + mix(0.5, sb, fb) * 0.4;
		// cut ends: short stubble pointing out of the bale
		float stub = pp_n(vec3(c.x * 30.0, c.y * 30.0, lx));
		strand = mix(strand, mix(0.5, stub, pp_aa(c.x * 30.0)), endf);
		alb *= 0.62 + 0.7 * strand;
		// a few darker gaps between straw bundles
		float gap = pp_n(vec3(lx * 0.8, c.x * 9.0, c.y * 9.0));
		alb *= 1.0 - 0.22 * smoothstep(0.6, 0.85, gap) * pp_aa(c.x * 9.0 + c.y * 9.0) * (1.0 - endf);
		alb = mix(alb, alb * vec3(0.85, 0.9, 0.7), smoothstep(0.6, 0.8, pp_n(wpos * 1.6)) * 0.5);
		// twine bands round the bale at +-0.45 m, a twist pattern along them
		float tb = 0.0;
		for (int k = 0; k < 2; k++) {
			float x0 = k == 0 ? -0.45 : 0.45;
			tb = max(tb, 1.0 - smoothstep(0.022, 0.032, abs(lx - x0)));
		}
		float twist = 0.75 + 0.25 * sin((c.x + c.y) * 90.0 + lx * 200.0) * pp_aa((c.x + c.y) * 90.0);
		alb = mix(alb, twine_col * twist, tb);
		alb *= mix(0.45, 1.0, cav);
		rough = mix(0.95, 0.7, tb);
	} else if (id < 1.5) {
		// thin wisps: light them from the bale face they stick out of, both sides
		if (!FRONT_FACING) NORMAL = -NORMAL;
		alb *= mix(0.6, 1.0, cav);
		rough = 0.85;
	} else {
		// burlap: a coarse even weave, darker in the folds
		vec3 p = wpos * 34.0;
		float aa = pp_aa(p.x + p.y + p.z);
		float wv = (sin(p.x + p.z) * sin(p.y * 1.0)) * 0.5 + 0.5;
		alb *= mix(1.0, 0.85 + 0.25 * wv, aa);
		alb *= 0.9 + 0.2 * pp_n(wpos * 6.0);
		alb *= mix(0.5, 1.0, cav);
		rough = 0.97;
	}
	float foot = 1.0 - smoothstep(-0.05, 0.4, wpos.y);
	float blot = smoothstep(0.55, 0.8, pp_n(wpos * 1.8 + 7.0));
	float dirt = clamp(foot * 0.85 + blot * 0.3 + (1.0 - cav) * 0.25, 0.0, 1.0) * grime;
	alb = mix(alb, alb * grime_col * 2.2, dirt * 0.75);
	ALBEDO = stage_light(alb, wpos);
	ROUGHNESS = clamp(rough + dirt * 0.08, 0.05, 1.0);
	SPECULAR = spec;
}
