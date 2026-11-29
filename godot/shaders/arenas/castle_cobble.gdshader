// Castle Courtyard cobbles (graphics thread, art-review pass). Real raised
// stones drawn as one MultiMesh: per-stone tint in COLOR.rgb, polish in COLOR.a
// (worn smooth and pale in the fight lane), dark cavity at the base where dirt
// and moss collect between the stones, dusty tops.
// Round 3: smaller stones on a cheap 18-triangle mesh whose normals are bent
// into a pillow, moss and dirt creeping up out of the joints, and every bit of
// contrast eased off with distance and screen footprint so the floor stays calm
// behind the fighters.
shader_type spatial;
render_mode skip_vertex_transform;
uniform vec3 moss_col : source_color = vec3(0.24, 0.32, 0.16);
uniform vec3 dirt_col : source_color = vec3(0.2, 0.17, 0.13);
uniform vec3 calm_col : source_color = vec3(0.47, 0.44, 0.4);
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
	// pillow: the shoulder and crown take a domed normal, the sides stay upright.
	// Each stone is squashed flat by its instance scale, so the normal goes
	// through the inverse transpose to stay true to the real (shallow) shape.
	float up = smoothstep(0.35, 0.75, VERTEX.y);
	vec3 nl = normalize(mix(NORMAL, normalize(vec3(VERTEX.x * 1.2, 0.5, VERTEX.z * 1.2)), up));
	vec3 nw = normalize(transpose(inverse(mat3(MODEL_MATRIX))) * nl);
	VERTEX = (VIEW_MATRIX * vec4(wpos, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
void fragment() {
	float polish = COLOR.a;
	float fp = fwidth(wpos.x) + fwidth(wpos.z);
	float fine = 1.0 - smoothstep(0.012, 0.04, fp);
	float far = smoothstep(7.0, 17.0, length(wpos - CAMERA_POSITION_WORLD));
	float m1 = kn(wpos * 5.0); float m2 = kn(wpos * 17.0 + 3.0);
	float macro = kn(wpos * 0.35 + 11.0);
	vec3 c = COLOR.rgb * (0.86 + 0.24 * m1) * (1.0 + 0.14 * (m2 - 0.5) * fine);
	c *= 0.9 + 0.2 * macro;
	float h = clamp(lp.y, 0.0, 1.0);      // mesh is 1 tall: 0 at the base, 1 at the crown
	// dirt packed in the joints, moss creeping up the sides away from the lane
	float cav = smoothstep(0.08, 0.6, h);
	float mossy = smoothstep(0.42, 0.68, kn(wpos * 1.6 + 7.0) * 0.7 + macro * 0.5) * (1.0 - polish);
	float mz = (1.0 - smoothstep(0.0, 0.55, h + (m1 - 0.5) * 0.25)) * mossy;
	c = mix(dirt_col * (0.8 + 0.4 * m1), c, mix(mix(0.3, 0.7, far), 1.0, cav));
	c = mix(c, moss_col * (0.8 + 0.4 * m2), mz * mix(0.85, 0.5, far));
	// a few moss caps on the edge stones, sun-dusted crowns
	c = mix(c, moss_col * 1.1, smoothstep(0.78, 0.92, kn(wpos * 3.1 + 2.0)) * smoothstep(0.6, 1.0, h) * (1.0 - polish) * 0.55);
	c *= 1.0 + 0.1 * smoothstep(0.7, 1.0, h) * (0.5 + polish);
	// calm with distance: stone-to-stone contrast drops toward one soft average
	c = mix(c, mix(c, calm_col * (0.85 + 0.3 * macro), 0.55), far);
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = clamp(mix(0.92, 0.5, polish * h) + (m2 - 0.5) * 0.1 * fine, 0.0, 1.0);
	SPECULAR = 0.4;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		float a = clamp(1.0 - distance(wpos.xz, glow_pts[i].xz) / glow_pts[i].w, 0.0, 1.0);
		glow += vec3(a * a);
	}
	EMISSION = c * glow_col * glow * glow_energy;
}
