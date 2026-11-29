shader_type spatial;
// soft contact darkening under props. Alpha-blended dark tint: a multiply
// blend reads the tonemapped white as grey and drew hard squares.
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float amount = 0.55;
uniform vec3 tint : source_color = vec3(0.08, 0.06, 0.05);
void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float r = length(d);
	float k = 1.0 - smoothstep(0.15, 1.0, r);
	k = k * k * (3.0 - 2.0 * k);
	ALBEDO = tint;
	ALPHA = k * amount;
}
