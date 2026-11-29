// The carved prop look, for forest pieces merged into one mesh on the web build.
// Each vertex carries its own finished colour, so hundreds of props draw at once:
// UV.xy + UV2.x = albedo (linear), UV2.y = roughness, COLOR.rgb * COLOR.a * 8 = glow.
shader_type spatial;
varying vec3 wpos;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 fn = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = fn;
	float n = h(floor(wpos * 5.0)) * 0.12 - 0.06;
	ALBEDO = vec3(UV.x, UV.y, UV2.x) * (1.0 + n);
	ROUGHNESS = UV2.y;
	EMISSION = COLOR.rgb * COLOR.a * 8.0;
}
