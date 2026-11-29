// All clouds in one mesh. UV.x = the cloud's own centre x, UV.y = its speed factor,
// so each cloud drifts and wraps as a whole.
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
uniform float span = 230.0;
uniform float night = 0.0;
void vertex() {
	float cx = UV.x;
	float nx = mod(cx + 40.0 + TIME * (0.35 + UV.y * 0.3), span) - 40.0;
	VERTEX.x += nx - cx;
}
void fragment() { ALBEDO = mix(vec3(1.0), vec3(0.32, 0.3, 0.48), night); ROUGHNESS = 1.0; }
