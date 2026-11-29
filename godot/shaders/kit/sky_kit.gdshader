// Arena sky (graphics thread): gradient, sun or moon disc with halo, soft
// drifting clouds from a noise texture, optional stars and nebula for night/space.
shader_type sky;
uniform vec3 zenith : source_color = vec3(0.25, 0.5, 0.9);
uniform vec3 horizon : source_color = vec3(0.75, 0.88, 1.0);
uniform vec3 below : source_color = vec3(0.6, 0.7, 0.8);
uniform vec3 sun_dir = vec3(0.3, 0.5, -0.8);
uniform vec3 sun_col : source_color = vec3(1.0, 0.95, 0.8);
uniform float sun_size = 0.9994;
uniform float halo = 0.5;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float clouds = 0.5;
uniform vec3 cloud_col : source_color = vec3(1.0);
uniform vec3 cloud_shade : source_color = vec3(0.75, 0.8, 0.9);
uniform float stars = 0.0;
uniform float nebula = 0.0;
uniform vec3 neb_a : source_color = vec3(0.6, 0.2, 0.8);
uniform vec3 neb_b : source_color = vec3(0.1, 0.5, 0.9);
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void sky() {
	vec3 d = EYEDIR;
	float t = clamp(d.y * 1.5, 0.0, 1.0);
	vec3 col = mix(horizon, zenith, pow(t, 0.6));
	col = mix(col, below, smoothstep(0.0, -0.15, d.y));
	vec3 sd = normalize(sun_dir);
	float a = max(dot(d, sd), 0.0);
	col += sun_col * smoothstep(sun_size, sun_size + 0.0004, a) * 8.0;
	col += sun_col * (pow(a, 64.0) * 0.5 + pow(a, 6.0) * 0.18) * halo;
	if (clouds > 0.0 && d.y > 0.0) {
		vec2 uv = d.xz / (d.y + 0.18) * 0.22 + vec2(TIME * 0.004, 0.0);
		float n = texture(noise_tex, uv).r * 0.65 + texture(noise_tex, uv * 2.7 + 0.3).r * 0.35;
		float c = smoothstep(1.0 - clouds * 0.9, 1.05 - clouds * 0.5, n) * smoothstep(0.0, 0.18, d.y);
		vec3 cc = mix(cloud_shade, cloud_col, smoothstep(0.4, 0.9, n)) + sun_col * pow(a, 8.0) * 0.4;
		col = mix(col, cc, c * 0.92);
	}
	if (nebula > 0.0) {
		vec2 uv = vec2(atan(d.x, d.z) * 0.35, d.y * 0.6);
		float n = texture(noise_tex, uv * 1.3).r;
		float n2 = texture(noise_tex, uv * 3.1 + 0.5).r;
		col += mix(neb_a, neb_b, n2) * smoothstep(0.45, 0.9, n) * nebula * (1.0 - abs(d.y) * 0.6);
	}
	if (stars > 0.0) {
		vec2 g = vec2(atan(d.x, d.z) * 110.0, d.y * 170.0);
		vec2 cell = floor(g);
		float s = hash(cell);
		float star = step(0.982, s) * smoothstep(0.38, 0.0, length(fract(g) - 0.5));
		star *= 0.6 + 0.4 * sin(TIME * (1.5 + s * 4.0) + s * 40.0);
		col += vec3(0.95, 0.97, 1.0) * star * 2.4 * stars * smoothstep(-0.05, 0.25, d.y);
	}
	COLOR = col;
}
