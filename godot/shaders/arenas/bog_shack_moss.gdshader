// Bog Shack Spanish moss (round 5): soft, semi-translucent grey-green strands
// of stringy hair, layered in clumps, swaying from where they hang. UV.y = 0
// at the branch, 1 at the tip; UV.x across; UV2 = (strand tone, length m).
// All strands share one draw.
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform vec3 root_col : source_color = vec3(0.26, 0.30, 0.25);
uniform vec3 tip_col : source_color = vec3(0.50, 0.56, 0.50);
varying float vy;
varying vec3 wpos;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = UV.y * UV.y;
	VERTEX.x += sin(TIME * 0.9 + w.x * 0.7 + w.z * 0.4) * 0.1 * k;
	VERTEX.z += sin(TIME * 0.7 + w.x * 0.5) * 0.05 * k;
	vy = UV.y;
	wpos = w;
}
float h1(float p) { return fract(sin(p * 127.1) * 43758.5453); }
void fragment() {
	float len = UV2.y;
	float tone = UV2.x;
	// thin hairs down the strand, each wavering and ending at its own length
	float N = 9.0;
	float x = UV.x + sin(vy * len * 9.0 + tone * 20.0) * 0.035 + sin(vy * len * 23.0 + tone * 7.0) * 0.015;
	float col = floor(x * N);
	float hr = h1(col + tone * 37.0);
	float d = abs(fract(x * N) - 0.5);
	float fw = fwidth(x * N);
	float hair = 1.0 - smoothstep(0.18, 0.18 + fw * 1.5 + 0.06, d);
	hair *= step(vy, 0.45 + 0.55 * hr);
	// a soft body so the clump has volume between the hairs
	float env = 1.0 - abs(UV.x * 2.0 - 1.0);
	float body = smoothstep(0.0, 0.7, env) * (1.0 - smoothstep(0.55, 1.0, vy));
	// far away the hairs average out instead of shimmering
	float far = smoothstep(0.35, 0.9, fw);
	float a = mix(max(hair * 0.8, body * 0.32), body * 0.5 + 0.12 * env, far);
	a *= smoothstep(0.0, 0.05, vy) * (1.0 - smoothstep(0.85, 1.0, vy) * 0.6);
	if (a < 0.03) discard;
	vec3 c = mix(root_col, tip_col, smoothstep(0.0, 0.9, vy)) * (0.82 + 0.3 * hr) * (0.9 + 0.2 * tone);
	ALBEDO = stage_light(c, wpos);
	ALPHA = clamp(a, 0.0, 0.9);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	BACKLIGHT = c * 0.45;
}
