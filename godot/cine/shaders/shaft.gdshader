// Light spilling through a door (cine, own work). On the shaft's faces it fades edge-on and
// along its length (a cheap volume of light); with pool = 1 it is the patch of light on the
// floor, soft at the sides and fading away from the door. Additive, no lights.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.5, 0.8, 1.0);
uniform float amount = 1.0;
uniform float pool = 0.0;

void fragment() {
	float a;
	if (pool > 0.5) {
		float side = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x);
		a = side * (1.0 - UV.y) * (1.0 - UV.y) * 0.8;
	} else {
		a = pow(abs(dot(NORMAL, VIEW)), 1.5) * (1.0 - UV.y) * 0.3;
	}
	float n = texture(noise, UV * vec2(2.0, 1.0) + vec2(TIME * 0.03, -TIME * 0.05)).r;
	ALBEDO = color * amount * a * (0.7 + 0.6 * n);
}
