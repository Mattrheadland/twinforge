// Per-move effects (graphics thread): a ribbon that sweeps along its length.
// UV.x runs along the ribbon, UV.y across it. `head` moves 0 -> 1 + tail.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec3 col : source_color = vec3(1.0, 0.5, 0.2);
uniform float energy = 4.0;
uniform float head = 0.0;
uniform float tail = 0.6;
uniform float alpha = 1.0;
void fragment() {
	float behind = head - UV.x;
	float m = step(0.0, behind) * (1.0 - clamp(behind / tail, 0.0, 1.0));
	m *= smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.9, UV.x);
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float core = pow(across, 4.0);
	float n = texture(noise_tex, vec2(UV.x * 3.0 - TIME * 2.5, UV.y * 1.5)).r;
	vec3 c = mix(col, vec3(1.0, 0.97, 0.9), core * m);
	ALBEDO = c * energy * m * smoothstep(0.0, 0.5, across) * alpha * (0.55 + 0.8 * n);
}
