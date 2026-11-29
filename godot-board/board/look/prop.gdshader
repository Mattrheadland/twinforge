// Board props (houses, blocks, crates, fences, castle): vertex-coloured toys that read crisp
// from the board camera. Painted edges catch the light, a little roughness variation keeps
// big faces from looking like flat plastic, and a soft rim separates them from the ground.
// Compatibility (WebGL2) safe: no textures, no screen reads.
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform float rough = 0.7;
uniform float rim_amt = 0.28;
uniform float edge_lift = 0.28;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
vec3 to_lin(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }

void fragment() {
	vec3 col = COLOR.rgb;
	vec3 n = normalize(wnrm);
	// edges and corners: where the normal turns fast, the paint is worn lighter and catches light
	float curv = clamp(length(fwidth(n)) * 5.0, 0.0, 1.0);
	col *= 1.0 + curv * edge_lift;
	// faint handling grime low down, and a touch of sun bleaching on top faces
	float low = 1.0 - smoothstep(-0.4, 0.5, wpos.y);
	col *= mix(1.0, 0.92, low * 0.5);
	col *= 1.0 + smoothstep(0.6, 1.0, n.y) * 0.05;
	float nz = vnoise(wpos * 3.5);
	ALBEDO = col;
	ROUGHNESS = clamp(rough + (nz - 0.5) * 0.22 - curv * 0.15, 0.08, 1.0);
	SPECULAR = 0.4;
	RIM = rim_amt;
	RIM_TINT = 0.4;
}
