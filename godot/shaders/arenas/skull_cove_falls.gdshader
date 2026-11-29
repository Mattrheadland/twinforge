// Skull Cove: the waterfall pouring out of the skull's eye (art pass, Nov 29).
// UV.x across the sheet, UV.y down it. Streaks scroll downward, the edges
// fray, white water at the lip and the foot.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 uv = UV;
	float s1 = texture(noise_tex, vec2(uv.x * 0.9, uv.y * 0.35 - TIME * 0.9)).r;
	float s2 = texture(noise_tex, vec2(uv.x * 2.3 + 0.4, uv.y * 0.6 - TIME * 1.4)).r;
	float streak = smoothstep(0.35, 0.75, s1 * 0.6 + s2 * 0.5);
	float edge = abs(uv.x - 0.5) * 2.0;
	float white = clamp(streak * 0.7 + smoothstep(0.85, 1.0, uv.y) + (1.0 - smoothstep(0.0, 0.12, uv.y)) * 0.6, 0.0, 1.0);
	vec3 c = mix(vec3(0.35, 0.75, 0.82), vec3(0.95, 1.0, 1.0), white);
	ALBEDO = c;
	EMISSION = c * 0.25;
	ROUGHNESS = 0.2;
	ALPHA = (0.55 + 0.45 * white) * (1.0 - smoothstep(0.65 + s2 * 0.3, 1.0, edge));
}
