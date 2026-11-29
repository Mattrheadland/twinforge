// Star Bridge moving pieces (art pass), all in one mesh: floating crystals
// that bob and spin, and banners that ripple. COLOR = colour; UV = pivot xz;
// UV2 = (pivot y, phase). phase < 0: a static cut crystal (rim clusters) whose
// COLOR.a is its height fraction; phase < 1.5: a spinning crystal (COLOR.a =
// spin speed); otherwise a banner.
// Round 5: crystals are flat-shaded cut gems. Each facet gets its own tint,
// the facets facing the camera show a bright inner core (strongest mid-height,
// cyan-white), the edges a hard fresnel line, and a glossy specular glint.
shader_type spatial;
render_mode cull_disabled;
varying vec3 wpos;
varying float kind;
varying float hgt;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void vertex() {
	vec3 piv = vec3(UV.x, UV2.x, UV.y);
	float ph = UV2.y;
	kind = ph < 0.0 ? 2.0 : step(1.5, ph);
	hgt = ph < 0.0 ? COLOR.a : 0.5;
	if (ph >= 0.0 && ph < 1.5) {
		// crystal: spin about its own axis and bob
		float spd = COLOR.a * 2.0;
		float a = TIME * spd + ph * 6.28;
		vec3 lp = VERTEX - piv;
		lp = vec3(lp.x * cos(a) - lp.z * sin(a), lp.y, lp.x * sin(a) + lp.z * cos(a));
		VERTEX = piv + lp + vec3(0.0, sin(TIME * 0.9 + ph * 6.28) * 0.22 * step(0.01, spd), 0.0);
		NORMAL = vec3(NORMAL.x * cos(a) - NORMAL.z * sin(a), NORMAL.y, NORMAL.x * sin(a) + NORMAL.z * cos(a));
	} else if (ph >= 1.5) {
		// banner: hangs from the pole at pivot y, ripples more toward the tail
		float hang = clamp((piv.y - VERTEX.y) / 6.0, 0.0, 1.0);
		VERTEX.z += sin(VERTEX.y * 1.4 - TIME * 2.2 + ph) * 0.25 * hang;
		VERTEX.x += sin(VERTEX.y * 0.9 - TIME * 1.7 + ph) * 0.18 * hang;
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - facing, 2.0);
	if (kind < 0.5 || kind > 1.5) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		// one random value per facet (flat normals: constant across the facet)
		float fh = h3(floor(wn * 9.0 + 0.5) + floor(wpos * 0.5));
		vec3 deep = COLOR.rgb * vec3(0.32, 0.3, 0.42);
		vec3 hot = mix(COLOR.rgb, vec3(0.8, 0.95, 1.0), 0.22);
		float core = smoothstep(0.0, 0.4, hgt) * (1.0 - 0.65 * smoothstep(0.7, 1.0, hgt));
		// the core is seen through the facets that face us; side facets go dark
		float inner = pow(facing, 4.0) * core * (0.6 + 1.0 * fh);
		float base = kind > 1.5 ? 0.6 : 0.8;
		ALBEDO = deep * 0.4;
		ROUGHNESS = 0.1;
		SPECULAR = 0.4;
		EMISSION = deep * (0.12 + 0.6 * fh) * base
			+ hot * inner * 1.7
			+ mix(COLOR.rgb, vec3(1.0), 0.2) * pow(1.0 - facing, 5.0) * 1.1
			+ COLOR.rgb * fres * 0.6 * base;
	} else {
		ALBEDO = COLOR.rgb;
		ROUGHNESS = 0.7;
		EMISSION = COLOR.rgb * 0.35;
	}
}
