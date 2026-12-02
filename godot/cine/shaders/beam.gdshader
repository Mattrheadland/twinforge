// A beam of light (cine, own work): the Hunter's ship beaming him down onto the Star Bridge.
// Additive, on an open cylinder: bright where it faces you, streaks running down it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.4, 0.85, 1.0);
uniform float amount = 1.0;

void fragment() {
	float core = pow(abs(dot(NORMAL, VIEW)), 2.0);
	float streak = texture(noise, vec2(UV.x * 3.0, UV.y * 0.6 - TIME * 0.9)).r;
	float ends = smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = color * amount * core * (0.5 + streak * 1.3) * ends;
}
