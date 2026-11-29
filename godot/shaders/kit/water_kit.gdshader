// Arena water (graphics thread): opaque, two scrolling ripple layers, fresnel
// toward the sky colour, sun glints, and foam where it meets the island edge.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.03, 0.2, 0.32);
uniform vec3 shallow : source_color = vec3(0.1, 0.55, 0.6);
uniform vec3 sky : source_color = vec3(0.7, 0.85, 1.0);
uniform vec3 foam_col : source_color = vec3(0.95, 0.98, 1.0);
uniform vec2 island = vec2(0.0);   // ellipse radii of the land (0 = none)
uniform vec2 island_c = vec2(0.0, 0.0);
uniform float foam = 1.0;
uniform float speed = 1.0;
uniform float murk = 0.0;
uniform float ripple = 1.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float tt = TIME * 0.02 * speed;
	vec2 p = wpos.xz;
	float a = texture(noise_tex, p * 0.045 + vec2(tt, tt * 0.6)).r;
	float b = texture(noise_tex, p * 0.16 - vec2(tt * 1.3, -tt * 0.4)).r;
	float ax = texture(noise_tex, p * 0.045 + vec2(tt, tt * 0.6) + vec2(0.01, 0.0)).r - a;
	float az = texture(noise_tex, p * 0.045 + vec2(tt, tt * 0.6) + vec2(0.0, 0.01)).r - a;
	float bx = texture(noise_tex, p * 0.16 - vec2(tt * 1.3, -tt * 0.4) + vec2(0.01, 0.0)).r - b;
	float bz = texture(noise_tex, p * 0.16 - vec2(tt * 1.3, -tt * 0.4) + vec2(0.0, 0.01)).r - b;
	NORMAL_MAP = normalize(vec3(-(ax + bx * 0.6) * 7.0 * ripple, -(az + bz * 0.6) * 7.0 * ripple, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	float shore = 99.0;
	if (island.x > 0.0) {
		vec2 q = (p - island_c) / island;
		shore = (length(q) - 1.0) * min(island.x, island.y);
	}
	float depth = smoothstep(0.0, 6.0, shore + (a - 0.5) * 2.0);
	vec3 c = mix(shallow, deep, depth);
	c = mix(c, c * vec3(0.7, 0.85, 0.55), murk);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	c = mix(c, sky, fres * 0.6);
	float f = (1.0 - smoothstep(0.0, 0.9, shore + (b - 0.5) * 0.8)) * step(0.0, shore + 0.3);
	f *= smoothstep(0.35, 0.6, b + 0.25 * sin(shore * 6.0 - TIME * 1.5));
	c = mix(c, foam_col, f * foam);
	ALBEDO = c;
	ROUGHNESS = mix(0.14, 0.6, f * foam + murk * 0.5);
	SPECULAR = 0.6;
}
