// Waving pennants (vertex colour, UV.x = distance from the pole).
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float w = UV.x;
	VERTEX.z += sin(TIME * 4.0 + VERTEX.x * 3.0 + VERTEX.y * 2.5) * 0.14 * w;
	VERTEX.y += sin(TIME * 3.0 + VERTEX.x * 2.0) * 0.04 * w;
	VERTEX.x += sin(TIME * 2.2 + VERTEX.y * 1.7) * 0.05 * w;
}
void fragment() { ALBEDO = pow(COLOR.rgb, vec3(2.2)); ROUGHNESS = 0.8; }
