// Night sky: deep blue gradient, big soft moon with halo, twinkling stars.
shader_type sky;
uniform vec3 zenith : source_color = vec3(0.02, 0.04, 0.16);
uniform vec3 horizon : source_color = vec3(0.10, 0.16, 0.42);
uniform vec3 moon_dir = vec3(-0.35, 0.42, -0.84);
uniform vec3 moon_col : source_color = vec3(1.0, 0.95, 0.82);
uniform float tint = 0.0;           // purple shift for the Haunted Forest special
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	float t = clamp(d.y * 1.6, 0.0, 1.0);
	vec3 col = mix(horizon, zenith, pow(t, 0.7));
	col = mix(col, col * vec3(1.4, 0.7, 1.6), tint);
	vec3 md = normalize(moon_dir);
	float a = dot(d, md);
	col += moon_col * smoothstep(0.9988, 0.9993, a) * 6.0;
	col += moon_col * pow(max(a, 0.0), 180.0) * 0.6 + vec3(0.3, 0.4, 0.8) * pow(max(a, 0.0), 12.0) * 0.12;
	vec2 g = vec2(atan(d.x, d.z) * 90.0, d.y * 140.0);
	vec2 cell = floor(g);
	float s = hash(cell);
	float star = step(0.985, s) * smoothstep(0.35, 0.0, length(fract(g) - 0.5));
	star *= 0.6 + 0.4 * sin(TIME * (2.0 + s * 4.0) + s * 40.0);
	col += vec3(0.9, 0.95, 1.0) * star * 2.0 * smoothstep(0.05, 0.3, d.y);
	COLOR = col;
}
