// Guard bubble: bright at the edges, clear in the middle (fresnel), with soft
// bands drifting up so it reads as energy, added on top as light.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform vec3 color : source_color = vec3(0.31, 0.66, 0.87);
uniform float energy = 1.4;
uniform float alpha = 1.0;

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bands = 0.85 + 0.15 * sin(wp.y * 14.0 - TIME * 4.0);
	float k = (f * bands + 0.04) * alpha;
	ALBEDO = color * energy * k;
	ALPHA = clamp(k, 0.0, 1.0);
}
