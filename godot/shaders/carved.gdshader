// Faceted "carved" look for props: flat facets from screen derivatives,
// a two-tone gradient by height, light noise breakup and optional glow.
shader_type spatial;
uniform vec3 base : source_color = vec3(0.5, 0.25, 0.55);
uniform vec3 top : source_color = vec3(0.65, 0.35, 0.7);
uniform float y0 = 0.0;
uniform float y1 = 3.0;
uniform float rough = 0.75;
uniform float facet = 1.0;
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_energy = 0.0;
uniform float wobble = 0.0;
varying vec3 wpos;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * wobble * (h(floor(w * 3.0)) - 0.5);
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = normalize(mix(NORMAL, fn, facet));
	float t = clamp((wpos.y - y0) / max(0.001, y1 - y0), 0.0, 1.0);
	float n = h(floor(wpos * 5.0)) * 0.12 - 0.06;
	ALBEDO = mix(base, top, t) * (1.0 + n);
	ROUGHNESS = rough;
	EMISSION = glow * glow_energy;
}
