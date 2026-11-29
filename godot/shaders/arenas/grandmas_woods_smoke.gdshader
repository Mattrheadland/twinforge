// Grandma's Woods chimney smoke (round 5): a chain of soft camera-facing puffs
// in one mesh, one draw. Each puff (UV = its corner, UV2 = phase, seed) is
// born small at the chimney pot, drifts off to the right on the breeze while
// rising, grows, turns and thins out, then starts again, so the plume is
// always whole. A noisy cauliflower edge, brighter on the sunny upper side.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float life = 7.0;
uniform vec3 drift = vec3(3.6, 0.55, -0.3);
uniform float rise_curve = 0.6;
uniform float size0 = 0.32;
uniform float size1 = 1.6;
uniform vec3 shade_col : source_color = vec3(0.40, 0.40, 0.44);
uniform vec3 lit_col : source_color = vec3(0.80, 0.78, 0.76);
uniform float opacity = 0.88;
varying vec2 quv;
varying float age;
varying float seed;
void vertex() {
	seed = UV2.y;
	age = fract(TIME / life + UV2.x);
	float t = age;
	// the breeze carries it sideways at once; it rises a little, then more
	vec3 off = vec3(drift.x * t, drift.y * mix(t, t * t, rise_curve) + 0.25 * t, drift.z * t);
	off.y += 0.18 * t;
	off += vec3(sin(t * 7.0 + seed * 20.0), sin(t * 5.3 + seed * 13.0), 0.0) * 0.12 * t;
	float sz = mix(size0, size1, sqrt(t)) * (0.85 + 0.3 * seed);
	float a = seed * 6.283 + t * (seed - 0.5) * 2.0;
	vec2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * UV;
	vec4 c = MODELVIEW_MATRIX * vec4(off, 1.0);
	c.xy += r * sz;
	POSITION = PROJECTION_MATRIX * c;
	quv = UV;
}
void fragment() {
	float d = length(quv);
	vec2 p = quv * 0.32 + vec2(seed * 7.0, seed * 3.0) + age * 0.08;
	float n = texture(noise_tex, p).r * 0.6 + texture(noise_tex, p * 2.7 + 0.3).r * 0.4;
	float blob = 1.0 - smoothstep(0.35, 1.0, d + (n - 0.5) * 0.7);
	float a = smoothstep(0.0, 0.06, age) * (1.0 - smoothstep(0.45, 1.0, age));
	float lit = clamp(0.5 + 0.5 * quv.y - 0.3 * (n - 0.5) + 0.15 * quv.x, 0.0, 1.0);
	ALBEDO = mix(shade_col, lit_col, lit);
	ALPHA = blob * a * opacity * mix(1.0, 0.8, age);
}
