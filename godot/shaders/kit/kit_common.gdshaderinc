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
vec3 stage_light(vec3 c, vec3 w) {
	float d = length((w.xz - stage_c.xz) * vec2(1.0, 1.35));
	float f = smoothstep(stage_r.x, stage_r.y, d);
	return c * mix(vec3(1.0), stage_tint * (1.0 - stage_dark), f);
}
float kh(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float kn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(kh(i), kh(i + vec3(1,0,0)), f.x), mix(kh(i + vec3(0,1,0)), kh(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(kh(i + vec3(0,0,1)), kh(i + vec3(1,0,1)), f.x), mix(kh(i + vec3(0,1,1)), kh(i + vec3(1,1,1)), f.x), f.y), f.z);
}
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
