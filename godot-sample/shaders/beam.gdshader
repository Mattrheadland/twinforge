// Energy beam / orb: scrolling noise bands, hot white core, soft additive edge.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec3 col : source_color = vec3(1.0, 0.45, 0.1);
uniform float energy = 4.0;
uniform float alpha = 1.0;
uniform float speed = 3.0;
void fragment() {
	float n = texture(noise_tex, vec2(UV.x * 2.0, UV.y * 3.0 - TIME * speed)).r;
	float fres = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float core = pow(fres, 2.5);
	vec3 c = mix(col, vec3(1.0, 0.95, 0.8), core) * energy * (0.6 + 0.8 * n);
	ALBEDO = c * alpha * (0.25 + fres);
}
