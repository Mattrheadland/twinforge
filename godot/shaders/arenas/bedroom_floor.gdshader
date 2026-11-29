// Bedroom: marks on the floorboards and rug (art pass, Nov 29): crayon
// scribbles, scuffs, dust, the rug's fibre and the warm/cool pools of lamp and
// nightlight. One transparent mesh lying on the floor; pulled toward the
// camera so it never fights the floor. UV2.x picks the mark:
// 0 crayon stroke (UV.y -1..1 across), 1 rug fibre, 2 soft blob (scuff/dust,
// UV = -1..1), 3 light pool (additive look via emission, UV = -1..1).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(normalize(cam - wpos) * 0.03, 0.0)).xyz;
}
void fragment() {
	float mode = UV2.x;
	vec2 p = wpos.xz;
	float n = texture(noise_tex, p * 2.3).r;
	float a = 0.0;
	vec3 c = COLOR.rgb;
	vec3 em = vec3(0.0);
	float rough = 0.9;
	if (mode < 0.5) {
		// waxy crayon: broken where the boards' grain skipped it
		float skip = texture(noise_tex, vec2(p.x * 9.0, p.y * 30.0)).r;
		a = (1.0 - smoothstep(0.5, 1.0, abs(UV.y))) * smoothstep(0.25, 0.45, skip) * COLOR.a;
		rough = 0.6;
	} else if (mode < 1.5) {
		// rug fibre: little light and dark tufts and a twisted pile direction
		float f1 = texture(noise_tex, p * vec2(14.0, 9.0)).r;
		float f2 = texture(noise_tex, p * vec2(31.0, 37.0) + 0.3).r;
		float lite = smoothstep(0.55, 0.85, f2);
		c = mix(vec3(0.0), vec3(1.0), lite);
		a = (abs(f1 - 0.5) * 0.5 + lite * 0.22) * COLOR.a;
		a *= 1.0 - smoothstep(0.85, 1.0, length(UV));
		rough = 1.0;
	} else if (mode < 2.5) {
		float r = length(UV);
		a = (1.0 - smoothstep(0.2, 1.0, r + (n - 0.5) * 0.4)) * COLOR.a;
	} else {
		float r = length(UV);
		float fall = 1.0 - smoothstep(0.0, 1.0, r);
		// blend_mix adds em * a and dims the floor by (1 - a); keep a small
		em = c * 2.2 * (0.85 + 0.3 * n);
		a = fall * fall * COLOR.a * 0.3;
	}
	ALBEDO = c;
	EMISSION = em;
	ROUGHNESS = rough;
	ALPHA = clamp(a, 0.0, 1.0);
}
