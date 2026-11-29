// Skull Cove: palm fronds swaying in the sea breeze (art pass, Nov 29).
// UV.x = distance along the frond from the crown (0..1); COLOR = leaf colour.
// One draw for every frond on the beach, shadows sway with them.
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float k = UV.x * UV.x;
	float ph = UV.y * 6.2831;
	VERTEX.y += sin(TIME * 1.6 + ph) * 0.22 * k;
	VERTEX.x += sin(TIME * 1.1 + ph * 0.7) * 0.12 * k;
	VERTEX.z += cos(TIME * 1.3 + ph) * 0.1 * k;
}
void fragment() {
	vec3 c = COLOR.rgb;
	ALBEDO = c * (0.85 + 0.25 * UV.x);
	ROUGHNESS = 0.6;
	SPECULAR = 0.45;
	BACKLIGHT = c * 0.5;
}
