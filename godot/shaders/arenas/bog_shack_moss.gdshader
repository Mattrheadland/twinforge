// Bog Shack: Spanish moss strands hanging from the cypress canopy, swaying
// gently from where they hang (art pass, Nov 29). UV.y = 0 at the branch,
// 1 at the tip; UV.x across the strand. All strands share one draw.
shader_type spatial;
render_mode cull_disabled;
uniform vec3 root_col : source_color = vec3(0.30, 0.34, 0.24);
uniform vec3 tip_col : source_color = vec3(0.62, 0.66, 0.50);
varying float vy;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = UV.y * UV.y;
	VERTEX.x += sin(TIME * 0.9 + w.x * 0.7 + w.z * 0.4) * 0.12 * k;
	VERTEX.z += sin(TIME * 0.7 + w.x * 0.5) * 0.06 * k;
	vy = UV.y;
}
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	// stringy: thin lighter fibres down the strand, ragged edge
	float fib = h(vec2(floor(UV.x * 7.0), 3.0));
	float edge = abs(UV.x - 0.5) * 2.0;
	if (edge > 0.6 + 0.4 * h(vec2(floor(UV.y * 40.0), floor(UV.x * 5.0)))) discard;
	vec3 c = mix(root_col, tip_col, smoothstep(0.0, 1.0, vy)) * (0.8 + 0.35 * fib);
	ALBEDO = c;
	ROUGHNESS = 0.95;
}
