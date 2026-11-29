// Haunted Forest sculpted props (round 3 art pass): the mossy stones and the
// glowing mushrooms in one vertex-coloured mesh. COLOR.rgb = linear albedo
// (moss, strata, wet foot baked per vertex), COLOR.a = cavity (0 crevice .. 1
// exposed). UV.x = material: 0 stone, 1 mushroom cap, 2 gills, 3 stem.
// UV.y = per-mushroom seed (+ 10 for the violet ones). UV2 = cap coordinates
// (x = round-the-cap angle 0..1, y = 0 at the stem .. 1 at the crown) or, on
// stone, a crack mask in x. Fine patterns fade by screen derivative.
shader_type spatial;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform vec3 glow_a : source_color = vec3(0.25, 0.92, 1.0);
uniform vec3 glow_b : source_color = vec3(0.75, 0.45, 1.0);
uniform float gill_e = 3.2;
uniform float cap_e = 0.35;
varying vec3 wpos;
float hf_h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float hf_n(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hf_h(i), hf_h(i + vec3(1,0,0)), f.x), mix(hf_h(i + vec3(0,1,0)), hf_h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hf_h(i + vec3(0,0,1)), hf_h(i + vec3(1,0,1)), f.x), mix(hf_h(i + vec3(0,1,1)), hf_h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float hf_aa(float q) { return 1.0 - smoothstep(0.18, 0.45, fwidth(q)); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 alb = COLOR.rgb;
	float cav = COLOR.a;
	float id = floor(UV.x + 0.001);
	float seed = mod(UV.y, 10.0);
	vec3 gc = UV.y >= 10.0 ? glow_b : glow_a;
	vec2 q = UV2;
	float rough = 0.85;
	float spec = 0.4;
	vec3 em = vec3(0.0);
	float m = hf_n(wpos * 2.7) * 0.6 + hf_n(wpos * 7.9) * 0.4;
	if (id < 0.5) {
		// stone: broad mottle, thin strata lines that fade with distance,
		// pale lichen rosettes, dark crack lines baked into q.x
		alb *= 1.0 + 0.4 * m;
		float sl = wpos.y * 9.0 + hf_n(wpos * 1.3) * 3.0;
		alb *= 1.0 - 0.32 * smoothstep(0.6, 1.0, sin(sl * 3.14159)) * hf_aa(sl);
		alb *= 1.0 + 0.18 * smoothstep(0.6, 1.0, sin(sl * 3.14159 + 1.6)) * hf_aa(sl);
		float lich = smoothstep(0.7, 0.78, hf_n(wpos * 6.5 + 3.0)) * cav * hf_aa(wpos.x * 6.5);
		alb = mix(alb, vec3(0.42, 0.48, 0.42), lich * 0.5);
		alb *= mix(0.4, 1.0, cav);
		alb *= 1.0 - 0.75 * q.x;
		rough = mix(0.9, 0.55, 1.0 - cav);
		// faint cool moonlit edge so the sculpting reads in the dark
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		em = vec3(0.22, 0.28, 0.55) * (fr * 0.4 + 0.03) * cav;
	} else if (id < 1.5) {
		// cap: soft spots, a darker band toward the rim, a glowing rim lip
		vec2 g = vec2(q.x * 9.0, q.y * 3.4) + seed * 3.1;
		vec2 gi = floor(g);
		vec2 o = vec2(hf_h(vec3(gi, seed)), hf_h(vec3(gi, seed + 4.0))) * 0.5 + 0.25;
		float d = length((fract(g) - o) * vec2(1.0, 1.6));
		float keep = step(0.35, hf_h(vec3(gi, seed + 9.0))) * smoothstep(0.15, 0.4, q.y) * (1.0 - smoothstep(0.88, 0.98, q.y));
		float spot = (1.0 - smoothstep(0.12 + 0.06 * hf_h(vec3(gi, seed + 2.0)), 0.2 + 0.06 * hf_h(vec3(gi, seed + 2.0)), d)) * keep * hf_aa(g.x);
		alb *= mix(0.65, 1.05, smoothstep(0.0, 0.7, q.y));
		alb = mix(alb, vec3(0.86, 0.94, 0.98), spot);
		float rim = 1.0 - smoothstep(0.0, 0.08, q.y);
		alb *= mix(0.6, 1.0, cav);
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		em = gc * (cap_e * (0.4 + 0.6 * fr) + rim * 1.8) + vec3(0.75, 0.92, 1.0) * spot * 0.45;
		rough = 0.42;
		spec = 0.55;
	} else if (id < 2.5) {
		// gills: fine radial ribs glowing from inside, brightest at the rim
		float rq = q.x * 64.0;
		float rib = smoothstep(0.2, 0.9, abs(sin(rq * 3.14159)));
		float aa = hf_aa(rq);
		float lum = mix(0.65, 0.65 + 0.45 * rib, aa);
		alb = mix(alb, gc * 0.5, 0.5) * lum;
		em = gc * gill_e * lum * mix(0.35, 1.0, q.y);
		rough = 0.6;
	} else {
		// stem: soft vertical fibres, a faint glow wicking up from the gills
		float fq = q.x * 24.0;
		alb *= 0.9 + 0.12 * hf_n(vec3(fq, q.y * 3.0, seed)) * hf_aa(fq);
		alb *= mix(0.55, 1.0, cav);
		em = gc * 0.28 * smoothstep(0.4, 1.0, q.y);
		rough = 0.6;
	}
	// wear: soil and damp creeping up from the floor
	float foot = 1.0 - smoothstep(-0.05, 0.35, wpos.y);
	float dirt = clamp(foot * 0.8 + (1.0 - cav) * 0.3, 0.0, 1.0) * grime;
	alb = mix(alb, alb * grime_col * 2.2, dirt * 0.75);
	rough = clamp(rough + dirt * 0.1, 0.05, 1.0);
	ALBEDO = stage_light(alb, wpos);
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = em;
}
