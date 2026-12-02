// Gilded trim: warm gold with darker worn hollows and a bright sheen toward the edges (faked:
// the web renderer has no sky to reflect, so real metal would read black).
shader_type spatial;
uniform vec3 gold : source_color = vec3(0.78, 0.58, 0.24);
uniform vec3 gold_hi : source_color = vec3(1.0, 0.82, 0.45);
uniform float sheen = 0.35;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float n = texture(noise, wpos.xz * 0.9 + wpos.y * 0.7).r;
	float n2 = texture(noise, wpos.xy * 4.1 + wpos.z * 3.3).r;
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 col = gold * (0.72 + 0.42 * n) * (0.92 + 0.16 * n2);
	ALBEDO = mix(col, gold_hi, fr * 0.55);
	ROUGHNESS = 0.28 + 0.2 * n2;
	SPECULAR = 0.85;
	EMISSION = gold_hi * fr * sheen + gold * 0.04;
	RIM = 0.5;
	RIM_TINT = 0.9;
}
