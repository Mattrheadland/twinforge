// Heat-shimmer shockwave ring that bends the picture behind it.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.04;
uniform float alpha = 1.0;
uniform vec3 tint : source_color = vec3(1.0, 0.7, 0.4);
void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float band = smoothstep(0.55, 0.85, r) * smoothstep(1.0, 0.85, r);
	vec2 off = normalize(c + 1e-5) * band * strength * alpha;
	vec3 s = textureLod(screen_tex, SCREEN_UV - off, 0.0).rgb;
	ALBEDO = s + tint * band * alpha * 0.6;
	ALPHA = band * alpha;
}
