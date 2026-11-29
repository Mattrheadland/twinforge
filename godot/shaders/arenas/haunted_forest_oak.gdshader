// Haunted Forest hero oak (graphics thread, art-review pass). Dead weathered
// bark with deep vertical crevices (COLOR.g), moss on top-facing surfaces, and
// carved face pits (COLOR.r) that glow from inside like a lantern in a hollow,
// orange at the core and yellow-green at the lip, with a slow candle flicker
// and a warm spill on the bark around the face.
shader_type spatial;
uniform vec3 base : source_color = vec3(0.16, 0.14, 0.18);
uniform vec3 top : source_color = vec3(0.4, 0.38, 0.46);
uniform float y0 = 0.0;
uniform float y1 = 7.0;
uniform vec3 moss_col : source_color = vec3(0.16, 0.3, 0.22);
uniform float moss = 0.7;
uniform vec3 glow_core : source_color = vec3(1.0, 0.36, 0.04);
uniform vec3 glow_lip : source_color = vec3(0.85, 0.9, 0.18);
uniform float glow_energy = 3.2;
uniform vec3 face_c = vec3(0.0, 3.6, 1.0);
uniform vec3 spill_col : source_color = vec3(1.0, 0.5, 0.18);
uniform float spill = 0.6;
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float pit = COLOR.r;
	float crev = COLOR.g;
	float t = clamp((wpos.y - y0) / max(0.001, y1 - y0), 0.0, 1.0);
	// stretched grain along the trunk, broken by knots
	float g1 = kn(vec3(wpos.x * 9.0, wpos.y * 1.3, wpos.z * 9.0));
	float g2 = kn(wpos * 3.1 + 5.0);
	float knot = smoothstep(0.72, 0.8, kn(wpos * 1.7 + 11.0));
	vec3 c = mix(base, top, t) * (0.78 + 0.35 * g1) * (0.85 + 0.3 * g2);
	c *= 1.0 - knot * 0.35;
	c *= mix(1.0, 0.35, crev);
	// pale weathered ridges catch the moon
	c = mix(c, top * 1.25, smoothstep(0.75, 0.95, g1) * (1.0 - crev) * 0.35);
	float up = smoothstep(0.35, 0.85, wnrm.y);
	float mz = up * smoothstep(0.35, 0.65, kn(wpos * 2.2 + 3.0)) * moss;
	c = mix(c, moss_col * (0.7 + 0.6 * g2), mz);
	float foot = 1.0 - smoothstep(0.0, 0.8, wpos.y);
	c *= 1.0 - foot * 0.45;
	c *= mix(1.0, 0.2, smoothstep(0.05, 0.4, pit));
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = clamp(0.88 - mz * 0.1 + crev * 0.08, 0.0, 1.0);
	SPECULAR = 0.3;
	float flick = 0.88 + 0.08 * sin(TIME * 7.3) + 0.05 * sin(TIME * 17.1 + 1.3);
	vec3 gc = mix(glow_lip, glow_core, smoothstep(0.35, 0.9, pit));
	float inner = smoothstep(0.12, 0.6, pit);
	float d = length((wpos - face_c) * vec3(1.0, 0.8, 1.0));
	float sp = spill * (1.0 - smoothstep(0.3, 2.2, d)) * (1.0 - inner);
	EMISSION = gc * inner * glow_energy * flick + spill_col * (0.18 + c * 3.0) * sp * flick;
}
