// Star Bridge moving pieces (art pass), all in one mesh: floating crystals
// that bob and spin, and banners that ripple. COLOR = colour; UV = pivot xz;
// UV2 = (pivot y, phase); CUSTOM via vertex data: banners use pivot y < -500.
shader_type spatial;
render_mode cull_disabled;
varying vec3 wpos;
varying float kind;
void vertex() {
	vec3 piv = vec3(UV.x, UV2.x, UV.y);
	float ph = UV2.y;
	kind = step(1.5, ph);
	if (ph < 1.5) {
		// crystal: spin about its own axis and bob
		float spd = COLOR.a * 2.0;
		float a = TIME * spd + ph * 6.28;
		vec3 lp = VERTEX - piv;
		lp = vec3(lp.x * cos(a) - lp.z * sin(a), lp.y, lp.x * sin(a) + lp.z * cos(a));
		VERTEX = piv + lp + vec3(0.0, sin(TIME * 0.9 + ph * 6.28) * 0.22 * step(0.01, spd), 0.0);
	} else {
		// banner: hangs from the pole at pivot y, ripples more toward the tail
		float hang = clamp((piv.y - VERTEX.y) / 6.0, 0.0, 1.0);
		VERTEX.z += sin(VERTEX.y * 1.4 - TIME * 2.2 + ph) * 0.25 * hang;
		VERTEX.x += sin(VERTEX.y * 0.9 - TIME * 1.7 + ph) * 0.18 * hang;
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	if (kind < 0.5) {
		ALBEDO = COLOR.rgb * 0.3;
		ROUGHNESS = 0.15;
		SPECULAR = 0.8;
		EMISSION = COLOR.rgb * (0.9 + 1.8 * fres);
	} else {
		ALBEDO = COLOR.rgb;
		ROUGHNESS = 0.7;
		EMISSION = COLOR.rgb * 0.35;
	}
}
