// Pumpkin Patch carved faces (art pass): every jack-o'-lantern's cut-out face
// and the pale flesh of its cut walls in one mesh, flickering like candles.
// COLOR.rgb = colour, COLOR.a = flicker phase, UV.x = glow energy.
// Round 3: the vine leaves share this mesh (it casts no shadow, so they cost
// no extra draw). Leaf vertices carry UV.y = 1, COLOR.rgb = linear albedo,
// COLOR.a = cavity, UV2 = (round-the-leaf angle 0..1, 0 at the stalk .. 1 at
// the rim). Leaves receive shadows, so the faces now do too (on their albedo
// only; the glow is emission).
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
float pp_h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float pp_n(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(pp_h(i), pp_h(i + vec2(1, 0)), f.x), mix(pp_h(i + vec2(0, 1)), pp_h(i + vec2(1, 1)), f.x), f.y);
}
float pp_aa(float q) { return 1.0 - smoothstep(0.18, 0.45, fwidth(q)); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (UV.y > 0.5) {
		// pumpkin leaf: five pale main veins out to the lobe tips, finer side
		// veins, a soft mottle, darker underside
		vec2 q = UV2;
		float dv = abs(fract(q.x * 5.0) - 0.5);
		float main_v = (1.0 - smoothstep(0.015, 0.035 + 0.025 * (1.0 - q.y), dv)) * smoothstep(0.04, 0.12, q.y) * (1.0 - smoothstep(0.8, 0.98, q.y));
		float sq = q.y * 5.0 - dv * 3.0;
		float side_v = (1.0 - smoothstep(0.03, 0.1, abs(fract(sq) - 0.5))) * smoothstep(0.2, 0.35, q.y) * (1.0 - smoothstep(0.85, 0.98, q.y)) * pp_aa(sq) * 0.55;
		vec3 alb = COLOR.rgb;
		alb *= 0.9 + 0.18 * pp_n(q * vec2(30.0, 8.0)) * pp_aa(q.x * 30.0);
		alb = mix(alb, alb * vec3(1.5, 1.55, 1.05) + vec3(0.015, 0.025, 0.0), clamp(main_v + side_v, 0.0, 1.0) * 0.85);
		alb *= mix(0.5, 1.0, COLOR.a);
		// round 7: the underside is paler and silvery where a lobe curls over,
		// and the veins stand proud: a lit ridge with a thin shade beside it
		float vs = fract(q.x * 5.0) - 0.5;
		float ridge_sh = smoothstep(0.03, 0.05, vs) * (1.0 - smoothstep(0.05, 0.085, vs)) * smoothstep(0.08, 0.2, q.y) * (1.0 - smoothstep(0.8, 0.97, q.y));
		alb *= 1.0 - 0.28 * ridge_sh * pp_aa(q.x * 5.0);
		if (!FRONT_FACING) {
			float lum = dot(alb, vec3(0.3, 0.55, 0.15));
			alb = mix(alb, vec3(lum) * vec3(0.95, 1.12, 0.85) * 1.45 + vec3(0.02, 0.03, 0.015), 0.6);
		}
		ALBEDO = stage_light(alb, wpos);
		ROUGHNESS = 0.66;
		SPECULAR = 0.35;
		BACKLIGHT = alb * 0.45;
	} else {
		float ph = COLOR.a * 40.0;
		float f = 0.82 + 0.1 * sin(TIME * 9.0 + ph) + 0.06 * sin(TIME * 23.0 + ph * 1.7) + 0.05 * sin(TIME * 3.1 + ph * 0.3);
		ALBEDO = COLOR.rgb * 0.35;
		ROUGHNESS = 0.8;
		EMISSION = COLOR.rgb * UV.x * f;
	}
}
