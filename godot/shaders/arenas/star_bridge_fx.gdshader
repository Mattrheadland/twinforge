// Star Bridge moving pieces (art pass), all in one mesh: floating crystals
// that bob and spin, and banners that ripple. COLOR = colour; UV = pivot xz;
// UV2 = (pivot y, phase). phase < 0: a static cut crystal (rim clusters);
// phase < 1.5: a spinning crystal (COLOR.a = spin speed); otherwise a banner.
// Round 5: crystals are flat-shaded cut gems.
// Round 8 (review: "sharp facets but still no inner glow"): every crystal now
// carries its own core line (CUSTOM0 = foot of the core + radius, CUSTOM1 =
// core axis) and per-facet barycentrics (CUSTOM2, quad diagonals hidden).
// - Inner light: the view ray is bent into the gem and its closest pass to the
//   core line lights a soft glowing core, so the light sits *inside* and
//   slides with parallax as the gem turns, brightest mid-height.
// - Colour shift: deep magenta-violet at the foot to pale cyan at the tip.
// - Depth: the body is a dark, saturated glass; side facets go deep.
// - Facet highlights: a thin bright line along every real facet edge, a hard
//   fresnel rim, and a sharp per-facet glint from the key light.
shader_type spatial;
render_mode cull_disabled;
varying vec3 wpos;
varying float kind;
varying vec3 core_a;
varying vec3 core_d;
varying float core_r;
varying vec3 bary;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void vertex() {
	vec3 piv = vec3(UV.x, UV2.x, UV.y);
	float ph = UV2.y;
	kind = ph < 0.0 ? 2.0 : step(1.5, ph);
	core_a = CUSTOM0.xyz;
	core_r = CUSTOM0.w;
	core_d = CUSTOM1.xyz;
	bary = CUSTOM2.xyz;
	if (ph >= 0.0 && ph < 1.5) {
		// crystal: spin about its own axis and bob
		float spd = COLOR.a * 2.0;
		float a = TIME * spd + ph * 6.28;
		vec3 lp = VERTEX - piv;
		lp = vec3(lp.x * cos(a) - lp.z * sin(a), lp.y, lp.x * sin(a) + lp.z * cos(a));
		vec3 bob = vec3(0.0, sin(TIME * 0.9 + ph * 6.28) * 0.22 * step(0.01, spd), 0.0);
		VERTEX = piv + lp + bob;
		NORMAL = vec3(NORMAL.x * cos(a) - NORMAL.z * sin(a), NORMAL.y, NORMAL.x * sin(a) + NORMAL.z * cos(a));
		// the core sits on the spin axis, so it only bobs
		vec3 ca = core_a - piv;
		core_a = piv + vec3(ca.x * cos(a) - ca.z * sin(a), ca.y, ca.x * sin(a) + ca.z * cos(a)) + bob;
	} else if (ph >= 1.5) {
		// banner: hangs from the pole at pivot y, ripples more toward the tail
		float hang = clamp((piv.y - VERTEX.y) / 6.0, 0.0, 1.0);
		VERTEX.z += sin(VERTEX.y * 1.4 - TIME * 2.2 + ph) * 0.25 * hang;
		VERTEX.x += sin(VERTEX.y * 0.9 - TIME * 1.7 + ph) * 0.18 * hang;
	}
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	core_a = (MODEL_MATRIX * vec4(core_a, 1.0)).xyz;
	core_d = (MODEL_MATRIX * vec4(core_d, 0.0)).xyz;
}
void fragment() {
	float facing = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fres = pow(1.0 - facing, 2.0);
	if (kind < 0.5 || kind > 1.5) {
		vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 v = normalize(wpos - CAMERA_POSITION_WORLD);
		if (dot(wn, v) > 0.0) { wn = -wn; }
		// one random value per facet (flat normals: constant across the facet)
		float fh = h3(floor(wn * 9.0 + 0.5) + floor(wpos * 0.5));
		// ---- the inner core: closest pass of the bent view ray to the core line
		vec3 rd = refract(v, wn, 0.66);
		if (dot(rd, rd) < 0.01) { rd = v; }
		vec3 w0 = wpos - core_a;
		float aa = dot(rd, rd);
		float bb = dot(rd, core_d);
		float cc = dot(core_d, core_d);
		float dd = dot(rd, w0);
		float ee = dot(core_d, w0);
		float den = max(aa * cc - bb * bb, 1e-6);
		float s = clamp((bb * ee - cc * dd) / den, 0.0, 4.0 * core_r + 2.0);
		float u = clamp((aa * ee - bb * dd) / den, 0.0, 1.0);
		// re-solve u for the clamped s, then the distance between the two points
		u = clamp(dot(wpos + rd * s - core_a, core_d) / max(cc, 1e-6), 0.0, 1.0);
		float dist = length(wpos + rd * s - (core_a + core_d * u));
		float rr = max(core_r, 0.01);
		float core = exp(-pow(dist / (rr * 0.3), 2.0));
		float halo = exp(-pow(dist / (rr * 0.85), 2.0));
		float prof = smoothstep(0.0, 0.3, u) * (1.0 - 0.7 * smoothstep(0.62, 1.0, u));
		// a brighter heart a little below the middle, gently pulsing
		float heart = exp(-pow((u - 0.42) / 0.16, 2.0)) * (0.85 + 0.15 * sin(TIME * 1.3 + core_a.x * 3.0 + core_a.z));
		// ---- colour: magenta-violet foot, pale cyan tip ----
		vec3 foot = COLOR.rgb * vec3(1.15, 0.6, 1.1) + vec3(0.12, 0.0, 0.1);
		vec3 tipc = mix(COLOR.rgb, vec3(0.65, 1.0, 1.0), 0.4);
		vec3 tint = mix(foot, tipc, smoothstep(0.1, 0.95, u));
		vec3 hot = mix(tint, vec3(1.0, 0.98, 1.0), 0.3);
		vec3 deep = tint * vec3(0.22, 0.2, 0.3);
		// ---- facet edges (quad diagonals are hidden in the data) ----
		vec3 bw = fwidth(bary) * 1.3 + 1e-4;
		vec3 be = smoothstep(vec3(0.0), bw, bary);
		float edge = 1.0 - min(be.x, min(be.y, be.z));
		// ---- a sharp glint per facet from the key light ----
		vec3 L = normalize(vec3(-0.45, 0.75, 0.5));
		float glint = pow(max(dot(reflect(v, wn), L), 0.0), 60.0) * (0.4 + 1.2 * fh);
		float base = kind > 1.5 ? 0.75 : 0.9;
		ALBEDO = deep * 0.25;
		ROUGHNESS = 0.08;
		SPECULAR = 0.35;
		EMISSION = deep * (0.18 + 0.5 * fh) * base
			+ hot * core * (prof * 1.7 + heart * 1.1) * base
			+ tint * halo * prof * 0.22 * base
			+ tipc * pow(1.0 - facing, 4.0) * 0.5
			+ mix(tint, vec3(1.0), 0.45) * edge * (0.16 + 0.3 * prof) * base
			+ vec3(1.0, 0.97, 0.92) * glint * 1.1;
	} else {
		ALBEDO = COLOR.rgb;
		ROUGHNESS = 0.7;
		EMISSION = COLOR.rgb * 0.35;
	}
}
