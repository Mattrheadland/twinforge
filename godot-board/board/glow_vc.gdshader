// Glowing bits baked into one mesh: vertex colour is the glow colour.
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float energy = 2.2;
uniform float pulse = 0.18;
void fragment() {
	float p = 1.0 + pulse * sin(TIME * 2.2 + VERTEX.x * 0.7);
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c;
	EMISSION = c * energy * p;
}
