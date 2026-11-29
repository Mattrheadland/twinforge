// Per-move effects: glowing ground cracks that spread out from the impact.
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec3 col : source_color = vec3(1.0, 0.5, 0.2);
uniform float grow = 0.0;
uniform float alpha = 1.0;
vec2 h22(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	vec2 q = p * 4.0 + (texture(noise_tex, UV * 0.7).rg - 0.5) * 1.2;
	vec2 i = floor(q); vec2 f = fract(q);
	float d1 = 8.0, d2 = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = h22(i + g);
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	float edge = 1.0 - smoothstep(0.0, 0.07, d2 - d1);
	float reach = 1.0 - smoothstep(grow - 0.15, grow, r);
	float fade = 1.0 - smoothstep(0.75, 1.0, r);
	float a = edge * reach * fade * alpha;
	float hot = edge * smoothstep(grow - 0.4, grow, r) * reach;
	ALBEDO = mix(vec3(0.05, 0.03, 0.03), col * 3.0, clamp(hot * 1.5 + 0.25, 0.0, 1.0));
	ALPHA = clamp(a, 0.0, 1.0);
}
