// Grandma's Woods leaf cards (graphics thread, art-review pass). Alpha-scissor
// cards cut from a generated leaf-cluster mask, tinted per instance, swaying in
// a slow breeze, glowing gold where the low sun shines through from behind.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float wind = 1.0;
uniform vec3 crown_c = vec3(0.0);
uniform vec3 back_col : source_color = vec3(0.9, 0.75, 0.3);
#include "res://shaders/kit/kit_common.gdshaderinc"
varying vec3 wpos;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = w.x * 0.6 + w.z * 0.4;
	VERTEX.x += sin(TIME * 1.4 + ph) * 0.05 * wind * (UV.y < 0.5 ? 1.0 : 0.3);
	VERTEX.z += cos(TIME * 1.1 + ph * 1.3) * 0.04 * wind;
	wpos = w;
}
void fragment() {
	vec4 t = texture(leaf_tex, UV);
	float shade = 0.75 + 0.35 * COLOR.a;
	vec3 c = t.rgb * COLOR.rgb * shade;
	ALBEDO = stage_light(c, wpos);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.7;
	SPECULAR = 0.3;
	BACKLIGHT = back_col * c * 1.6;
}
