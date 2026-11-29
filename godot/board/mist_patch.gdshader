// Flat drifting mist patch lying on the water (bog). Soft radial edge, noise breakup.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec4 col : source_color = vec4(0.9, 0.96, 0.9, 1.0);
uniform float strength = 0.32;
uniform float seed = 0.0;
void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float edge = 1.0 - smoothstep(0.35, 1.0, r);
	vec2 drift = vec2(TIME * 0.012, TIME * 0.007) + seed;
	float n = texture(noise_tex, UV * 1.3 + drift).r * 0.65 + texture(noise_tex, UV * 2.7 - drift * 1.6).r * 0.35;
	ALBEDO = col.rgb;
	ALPHA = clamp(edge * smoothstep(0.3, 0.75, n) * strength, 0.0, 1.0);
}
