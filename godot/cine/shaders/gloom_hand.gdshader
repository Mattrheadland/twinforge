// Czernobog's shadow hand: glossy, near black, no colour of its own. A cold grey sheen round
// its edges, a warm gold glint on the side facing the Forge Star (the starlight that makes it
// steam), and it vanishes behind the rip's plane (it is reaching out of the Gloom).
shader_type spatial;
render_mode cull_back;
uniform vec4 clip_plane = vec4(0.0, 0.0, 1.0, -1000.0);   // xyz normal (points out of the rip), w offset
uniform vec3 star_pos = vec3(0.0);
uniform float star_k = 1.0;
uniform float dissolve = 0.0;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float side = dot(clip_plane.xyz, wpos) + clip_plane.w;
	float n = texture(noise, wpos.xy * 0.6 + wpos.z * 0.3 + vec2(TIME * 0.05, 0.0)).r;
	if (side < -0.02 + (n - 0.5) * 0.12) discard;
	if (dissolve > 0.0 && n < dissolve) discard;
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 to_star = normalize(star_pos - wpos);
	float face = clamp(dot(wn, to_star), 0.0, 1.0);
	float d = distance(star_pos, wpos);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = vec3(0.018, 0.018, 0.022);
	ROUGHNESS = 0.14;
	SPECULAR = 0.9;
	EMISSION = vec3(0.55, 0.57, 0.62) * fres * 0.9 + vec3(1.0, 0.72, 0.3) * pow(face, 3.0) * star_k * 1.6 / (1.0 + d * d * 0.15) * (0.6 + 0.4 * n);
}
