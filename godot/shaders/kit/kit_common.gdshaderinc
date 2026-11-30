// Shared by the arena kit shaders (graphics thread).
// Stage light: the fight floor sits in the key light and everything further
// out falls off into shade, so each arena reads as lit, not evenly bright.
uniform vec3 stage_c = vec3(0.0, 0.0, -1.0);
uniform vec2 stage_r = vec2(8.0, 24.0);
uniform float stage_dark = 0.0;
uniform vec3 stage_tint : source_color = vec3(1.0);
// Weathering on props: dirt at the base, drip stains, worn pale edges.
uniform float grime = 0.0;
uniform vec3 grime_col : source_color = vec3(0.25, 0.2, 0.15);
// A calmer band of set behind the fight lane at fighter height: lower contrast
// and a touch darker, so both toys sit on a quieter background.
uniform float calm_band = 0.22;
vec3 stage_light(vec3 c, vec3 w) {
	float d = length((w.xz - stage_c.xz) * vec2(1.0, 1.35));
	float f = smoothstep(stage_r.x, stage_r.y, d);
	c = c * mix(vec3(1.0), stage_tint * (1.0 - stage_dark), f);
	if (calm_band > 0.0) {
		float bz = smoothstep(-1.5, -3.0, w.z) * (1.0 - smoothstep(-9.5, -13.0, w.z));
		float bx = 1.0 - smoothstep(5.0, 9.0, abs(w.x));
		float by = smoothstep(0.15, 0.6, w.y) * (1.0 - smoothstep(3.6, 5.5, w.y));
		float k = bz * bx * by * calm_band;
		float l = dot(c, vec3(0.299, 0.587, 0.114));
		c = mix(c, mix(vec3(l), c, 0.6) * 0.86, k);
	}
	return c;
}
float kh(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
// Perf (gpu pass): value noise from a 256x256 lattice texture made once in
// ArenaKit (R = lattice value, G = the same lattice shifted by (37, 17), so the
// next z slice comes from the same fetch). One bilinear fetch on smoothstepped
// coordinates replaces eight sin() hashes; same cell size, same smoothstep
// fade and value range as before, so the mottling reads the same.
uniform sampler2D kit_hash : repeat_enable, filter_linear;
float kn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	vec2 uv = mod(i.xy + vec2(37.0, 17.0) * i.z, 256.0) + f.xy;
	vec2 rg = textureLod(kit_hash, (uv + 0.5) * 0.00390625, 0.0).rg;
	return mix(rg.x, rg.y, f.z);
}
// 2D value noise on the same lattice
float kn2(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return textureLod(kit_hash, (mod(i, 256.0) + f + 0.5) * 0.00390625, 0.0).r;
}
// lattice hashes for integer cell ids (one texelFetch instead of sin() hashes)
vec2 kh22(vec2 i) { return texelFetch(kit_hash, ivec2(mod(i, 256.0)), 0).rg; }
float kh21(vec2 i) { return texelFetch(kit_hash, ivec2(mod(i + vec2(101.0, 53.0), 256.0)), 0).r; }
// edge: how far the flat facet normal turns from the smooth one (0 flat, 1 sharp)
vec3 weather(vec3 c, vec3 w, float edge, inout float rgh) {
	if (grime <= 0.0) return c;
	float foot = 1.0 - smoothstep(0.0, 0.9, w.y);
	float drip = kn(vec3(w.x * 7.0, w.y * 0.6, w.z * 7.0)) * kn(w * 1.3 + 4.0);
	float blot = smoothstep(0.55, 0.75, kn(w * 0.9 + 9.0));
	float dirt = clamp(foot * 0.8 + smoothstep(0.35, 0.6, drip) * 0.45 + blot * 0.3, 0.0, 1.0) * grime;
	c = mix(c, c * grime_col * 2.2, dirt * 0.75);
	float chip = smoothstep(0.08, 0.3, edge) * smoothstep(0.4, 0.7, kn(w * 11.0)) * grime;
	c = mix(c, c * 1.25 + vec3(0.04), chip * 0.6);
	rgh = clamp(rgh + dirt * 0.15, 0.05, 1.0);
	return c;
}

// Fuller wear for props (round 3): weather() plus a dusty top, rain streaks
// down the sides, patchy grime, worn pale edges, a darker damp foot and
// roughness that varies with all of it. wn is the world normal. Fine noise
// fades out where a pixel covers a lot of surface, so it stays calm on phones.
vec3 weather2(vec3 c, vec3 w, float edge, vec3 wn, inout float rgh) {
	if (grime <= 0.0) return c;
	float fw = length(fwidth(w));
	float fine = 1.0 - smoothstep(0.03, 0.12, fw * 6.0);
	c = weather(c, w, edge * fine, rgh);
	float g = clamp(grime, 0.0, 1.0);
	// a damp darker foot, strongest in the first 30 cm
	float foot = 1.0 - smoothstep(0.0, 0.32, w.y);
	c *= 1.0 - foot * 0.28 * g;
	rgh = mix(rgh, max(0.25, rgh - 0.25), foot * g);
	// patchy grime at a larger scale so big surfaces aren't evenly clean
	float patch = smoothstep(0.45, 0.8, kn(w * 0.35 + 2.0) * 0.65 + kn(w * 1.6) * 0.35);
	c = mix(c, c * grime_col * 2.0, patch * 0.35 * g);
	// rain streaks down vertical faces
	float side = 1.0 - smoothstep(0.35, 0.65, abs(wn.y));
	float st = smoothstep(0.55, 0.85, kn(vec3(w.x * 6.0 + w.z * 6.0, w.y * 0.35, w.z * 1.0)));
	st *= smoothstep(0.3, 0.7, kn(w * 0.7 + 5.0)) * fine;
	c = mix(c, c * grime_col * 1.9, st * side * 0.4 * g);
	rgh = clamp(rgh + st * side * 0.1 * g, 0.05, 1.0);
	// dust settles on up-facing surfaces
	float up = smoothstep(0.55, 0.95, wn.y) * smoothstep(0.3, 0.75, kn(w * 2.2 + 7.0) * 0.7 + 0.3 * fine * kn(w * 9.0));
	vec3 dust = mix(vec3(0.62, 0.58, 0.52), grime_col * 2.6, 0.35);
	c = mix(c, mix(c, dust, 0.55), up * 0.45 * g);
	rgh = mix(rgh, 0.95, up * 0.5 * g);
	// worn pale edges where the bevel turns
	float wear = smoothstep(0.12, 0.45, edge) * (0.5 + 0.5 * kn(w * 4.0));
	c = mix(c, c * 1.18 + vec3(0.035), wear * 0.5 * g);
	return c;
}
