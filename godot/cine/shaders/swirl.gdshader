// A spinning world door (cine previews): a glowing swirl on a disc, additive.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.3, 0.9, 0.5);
uniform float energy = 1.6;
uniform float open = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME;
	float sp = a / 6.2832 + log(r + 0.05) * 0.6 - t * 0.6;
	float n = texture(noise, vec2(sp, r * 0.4 - t * 0.1)).r;
	float arms = 0.5 + 0.5 * sin((a + log(r + 0.05) * 4.0 - t * 4.0) * 3.0);
	float k = mix(arms, n, 0.5);
	float disc = 1.0 - smoothstep(0.8 * open, 0.98 * open, r);
	float core = 1.0 - smoothstep(0.0, 0.35, r);
	vec3 c = color * (0.35 + k * 1.2) + vec3(1.0) * core * 0.8;
	ALBEDO = c * energy * disc;
	ALPHA = disc;
}
