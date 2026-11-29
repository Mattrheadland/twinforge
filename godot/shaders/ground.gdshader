// Forest floor: rolling noise height outside the fight ring, packed dirt, moss
// patches, scattered pebbles, all procedural.
shader_type spatial;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D detail_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 dirt : source_color = vec3(0.30, 0.20, 0.22);
uniform vec3 dirt2 : source_color = vec3(0.42, 0.28, 0.27);
uniform vec3 moss : source_color = vec3(0.10, 0.32, 0.33);
uniform float hill = 2.2;
// web renderer: glow pools from the glowing mushrooms (xyz = light point, w = range)
uniform vec4 glow_pts[12];
uniform int glow_count = 0;
uniform float glow_energy = 1.2;
uniform vec3 glow_col : source_color = vec3(0.3, 0.95, 1.0);
varying vec3 lpos;
varying vec3 wpos;
varying float ring;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// the camera side (+z) stays flat longer so close shots never sit inside a hill
	float d = length(vec2(w.x * 0.55, w.z > 0.0 ? w.z * 0.42 : w.z));
	ring = smoothstep(4.5, 9.0, d);
	float n = texture(noise_tex, w.xz * 0.035).r;
	VERTEX.y += (n - 0.35) * hill * ring + ring * ring * 1.2;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
}
void fragment() {
	float n1 = texture(noise_tex, wpos.xz * 0.11).r;
	float n2 = texture(detail_tex, wpos.xz * 0.9).r;
	vec3 c = mix(dirt, dirt2, smoothstep(0.35, 0.7, n2));
	float m = smoothstep(0.55, 0.75, n1) * (0.4 + 0.6 * ring);
	c = mix(c, moss, m);
	float pebble = smoothstep(0.82, 0.86, texture(detail_tex, wpos.xz * 2.7).r);
	c = mix(c, vec3(0.55, 0.45, 0.6), pebble * 0.7);
	ALBEDO = c;
	ROUGHNESS = 0.9 - pebble * 0.3;
	vec3 dn = vec3(texture(detail_tex, wpos.xz * 0.9 + vec2(0.01, 0.0)).r - n2, 0.02, texture(detail_tex, wpos.xz * 0.9 + vec2(0.0, 0.01)).r - n2);
	NORMAL_MAP = normalize(vec3(-dn.x * 6.0, -dn.z * 6.0, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 0.8;
	vec3 glow = vec3(0.0);
	for (int i = 0; i < glow_count; i++) {
		vec4 g = glow_pts[i];
		float d = distance(lpos, g.xyz);
		float a = clamp(1.0 - d / g.w, 0.0, 1.0);
		glow += a * a * (g.w / 2.5);
	}
	EMISSION = c * glow_col * glow * glow_energy * 0.9;
}
