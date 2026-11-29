// Bedroom: painted toy surfaces from vertex colour (art pass, Nov 29): the
// alphabet block panels and raised letters, the quilt patches and the rug
// fringe all share this one material, so they cost a single draw.
// COLOR.a: 1 = painted block panel (paint chips at the edges show the wood),
//          0.6 = raised letter (glossier), 0.3 = fabric (soft, fuzzy).
// UV: -1..1 across a panel, used to find its edges.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 wood : source_color = vec3(0.78, 0.6, 0.38);
uniform vec3 moon : source_color = vec3(0.55, 0.65, 1.0);
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float kind = COLOR.a;
	vec3 c = COLOR.rgb;
	float n = texture(noise_tex, wpos.xz * 1.7 + wpos.y * 0.9).r;
	float n2 = texture(noise_tex, (wpos.xy + wpos.zy) * 3.3).r;
	float rough = 0.55;
	float spec = 0.4;
	if (kind > 0.8) {
		// paint: worn and chipped near the panel edges, faint brush streaks
		float edge = max(abs(UV.x), abs(UV.y));
		float chip = smoothstep(0.86, 0.9, edge + (n2 - 0.5) * 0.35);
		chip = max(chip, smoothstep(0.83, 0.86, n2) * 0.8);
		c *= 0.9 + 0.18 * n;
		c = mix(c, wood * (0.85 + 0.3 * n), chip);
		rough = mix(0.42, 0.8, chip);
	} else if (kind > 0.45) {
		c *= 0.95 + 0.1 * n;
		rough = 0.32;
		spec = 0.55;
	} else {
		// fabric
		float f = texture(noise_tex, wpos.xz * 11.0 + wpos.y * 7.0).r;
		c *= 0.82 + 0.3 * f;
		rough = 0.95;
		spec = 0.2;
	}
	// faint cool moonlight catching surfaces that face up, strongest by the window
	float up = smoothstep(0.6, 0.95, wn.y);
	float side = smoothstep(-3.0, 6.0, wpos.x);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
	EMISSION = moon * up * side * 0.07 * (kind > 0.45 ? 1.0 : 0.4);
}
