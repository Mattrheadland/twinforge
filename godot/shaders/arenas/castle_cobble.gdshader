// Castle Courtyard cobbles (graphics thread, art-review pass). Real raised
// stones drawn as one MultiMesh: per-stone tint in COLOR.rgb, polish in COLOR.a
// (worn smooth and pale in the fight lane), dark cavity at the base where dirt
// and moss collect between the stones, dusty tops.
shader_type spatial;
uniform vec3 moss_col : source_color = vec3(0.24, 0.32, 0.16);
uniform vec3 dirt_col : source_color = vec3(0.22, 0.19, 0.15);
uniform vec4 glow_pts[8];          // world xyz + radius: torch pools (web build)
uniform int glow_count = 0;
uniform vec3 glow_col : source_color = vec3(1.0, 0.6, 0.3);
uniform float glow_energy = 1.4;
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
varying vec3 lp;
void vertex() {
	lp = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float polish = COLOR.a;
	float m1 = kn(wpos * 6.0); float m2 = kn(wpos * 19.0 + 3.0);
	vec3 c = COLOR.rgb * (0.82 + 0.3 * m1) * (0.92 + 0.16 * m2);
	float h = clamp(lp.y, 0.0, 1.0);      // mesh is 1 tall: 0 at the base, 1 at the crown
	float cav = smoothstep(0.05, 0.55, h);
	float mz = (1.0 - smoothstep(0.0, 0.35, h)) * smoothstep(0.45, 0.7, kn(wpos * 2.3 + 7.0)) * (1.0 - polish);
	c = mix(dirt_col * (0.8 + 0.4 * m1), c, mix(0.35, 1.0, cav));
	c = mix(c, moss_col * (0.8 + 0.4 * m2), mz * 0.8);
	c *= 1.0 + 0.12 * smoothstep(0.7, 1.0, h) * (0.5 + polish);
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = clamp(mix(0.92, 0.5, polish * h) + (m2 - 0.5) * 0.1, 0.0, 1.0);
	SPECULAR = 0.4;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		float a = clamp(1.0 - distance(wpos.xz, glow_pts[i].xz) / glow_pts[i].w, 0.0, 1.0);
		glow += vec3(a * a);
	}
	EMISSION = c * glow_col * glow * glow_energy;
}
