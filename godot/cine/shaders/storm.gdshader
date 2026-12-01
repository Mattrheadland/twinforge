// Gloom storm (cine previews): a swirling cloud of purple-black gloom. Drawn on a
// disc (the vortex seen from below or the side) and on billboard puffs. Unshaded, one
// noise texture, no lights: cheap on the web renderer.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.06, 0.02, 0.12);
uniform vec3 mid : source_color = vec3(0.30, 0.10, 0.50);
uniform vec3 edge : source_color = vec3(0.85, 0.35, 1.0);
uniform float swirl = 1.0;       // turns per 10 s at the rim
uniform float alpha = 1.0;       // overall fade
uniform float flash = 0.0;       // lightning inside the cloud
uniform float puff = 0.0;        // 1: a round puff (billboard) instead of the vortex disc
uniform float seed = 0.0;
uniform bool billboard = false;

void vertex() {
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1));
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME * 0.1 + seed;
	// polar swirl: inner parts turn faster, like a storm eye
	float turn = t * swirl * (1.6 - r) * 6.2832;
	vec2 q = vec2(cos(a + turn), sin(a + turn)) * r;
	float n1 = texture(noise, q * 0.55 + vec2(t * 0.3, seed)).r;
	float n2 = texture(noise, q * 1.3 - vec2(seed, t * 0.5)).r;
	float n = n1 * 0.65 + n2 * 0.35;
	float shape = 1.0 - smoothstep(0.55, 1.0, r + (n - 0.5) * 0.55);
	if (puff > 0.5) {
		shape = 1.0 - smoothstep(0.35, 1.0, r + (n - 0.5) * 0.7);
	}
	float lit = smoothstep(0.35, 0.85, n);
	vec3 col = mix(deep, mid, lit);
	// bright violet edges where the cloud curls
	col += edge * pow(smoothstep(0.55, 0.9, n), 3.0) * 0.8;
	col += vec3(0.9, 0.8, 1.0) * flash * (0.4 + lit) * 2.5;
	ALBEDO = col;
	ALPHA = clamp(shape * alpha * (0.75 + n * 0.5), 0.0, 1.0);
}
