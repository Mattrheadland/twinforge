// Sky dome that follows the camera. Colours are set per world by board_world.gd.
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;
uniform vec3 top : source_color = vec3(0.32, 0.6, 0.98);
uniform vec3 horizon : source_color = vec3(0.86, 0.94, 1.0);
uniform vec3 sun_col : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 sun_dir = vec3(-0.4, 0.5, -0.75);
uniform float night = 0.0;
varying vec3 dir;
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void vertex() { dir = VERTEX; }
void fragment() {
	vec3 d = normalize(dir);
	float t = clamp(d.y * 1.6 + 0.08, 0.0, 1.0);
	vec3 c = mix(horizon, top, pow(t, 0.8));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	c += sun_col * (pow(s, 400.0) * 2.0 + pow(s, 12.0) * 0.25) * (1.0 - night * 0.4);
	// stars at night
	vec3 g = floor(d * 160.0);
	float st = step(0.996, hash(g)) * smoothstep(0.05, 0.3, d.y) * night;
	c += vec3(st) * (0.6 + 0.4 * sin(TIME * 3.0 + hash(g) * 30.0));
	ALBEDO = c;
}
