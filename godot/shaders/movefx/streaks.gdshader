// Several swoosh ribbons in one mesh, each starting a little later (its delay
// in UV2.x), so a gust of streaks is one draw call. Same look as swoosh.gdshader
// with the sweep timing done here: `t` is seconds since the gust began.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec3 col : source_color = vec3(1.0, 0.5, 0.2);
uniform float energy = 4.0;
uniform float tail = 0.6;
uniform float t = 0.0;
uniform float dur = 0.25;
uniform float hold = 0.02;
uniform float fade = 0.2;
void fragment() {
	float lt = t - UV2.x;
	float p = clamp(lt / dur, 0.0, 1.0);
	float head = (1.0 - (1.0 - p) * (1.0 - p)) * (1.0 + tail);   // quad ease out
	float alpha = 1.0 - clamp((lt - dur - hold) / fade, 0.0, 1.0);
	float behind = head - UV.x;
	float m = step(0.0, lt) * step(0.0, behind) * (1.0 - clamp(behind / tail, 0.0, 1.0));
	m *= smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.9, UV.x);
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float core = pow(across, 4.0);
	float n = texture(noise_tex, vec2(UV.x * 3.0 - TIME * 2.5, UV.y * 1.5)).r;
	vec3 c = mix(col, vec3(1.0, 0.97, 0.9), core * m);
	ALBEDO = c * energy * m * smoothstep(0.0, 0.5, across) * alpha * (0.55 + 0.8 * n);
}
