// Castle Courtyard floor (round 5). The kit floor shows only between the
// cobbles and beyond the edge of the pavement, so it paints two things: under
// the cobble field a near-black grout of packed dirt with moss and the odd
// green speck, a little paler and dustier down the worn fight lane; and
// outside the field packed earth turning to patchy grass. The two blend over a
// ragged band so the pavement no longer stops at a hard line. The field's
// outline here mirrors _cobble_ok() in castle.gd.
shader_type spatial;
#include "res://shaders/kit/kit_common.gdshaderinc"
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 grout : source_color = vec3(0.075, 0.062, 0.05);
uniform vec3 grout_moss : source_color = vec3(0.11, 0.15, 0.06);
uniform vec3 lane_dust : source_color = vec3(0.3, 0.27, 0.23);
uniform vec3 dirt : source_color = vec3(0.34, 0.27, 0.19);
uniform vec3 dirt2 : source_color = vec3(0.24, 0.19, 0.14);
uniform vec3 grass_a : source_color = vec3(0.2, 0.27, 0.1);
uniform vec3 grass_b : source_color = vec3(0.34, 0.4, 0.15);
varying vec3 wpos;
float nz(vec2 p) { return texture(noise_tex, p).r; }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
// signed distance (m) inside the cobble field's outline: + inside
float field_e(vec2 w) {
	if (w.y < -9.95) return 1.0;
	float hw = min(14.5, (8.6 - w.y) * 0.66 + 0.8);
	return min(hw - abs(w.x), 5.8 - w.y);
}
void fragment() {
	vec2 p = wpos.xz;
	float n1 = nz(p * 0.13), n2 = nz(p * 0.7), n3 = nz(p * 2.6), n4 = nz(p * 4.1 + 0.37);
	float e = field_e(p) + (n2 - 0.5) * 0.9 + (n3 - 0.5) * 0.3;
	float inside = smoothstep(-0.6, 0.5, e);
	float lane = (1.0 - smoothstep(1.2, 2.4, abs(p.y - 0.15))) * (1.0 - smoothstep(4.5, 7.0, abs(p.x)));
	// grout: dark packed dirt, mossy in patches, a dusty worn lane
	vec3 g = grout * (0.8 + 0.4 * n4);
	float gm = smoothstep(0.45, 0.7, n2 * 0.6 + n4 * 0.4) * (1.0 - lane);
	g = mix(g, grout_moss * (0.7 + 0.6 * n4), gm * 0.85);
	g = mix(g, lane_dust * (0.85 + 0.2 * n3), lane * 0.4);
	// outside: packed earth, then grass taking over further out
	vec3 d = mix(dirt2, dirt, smoothstep(0.3, 0.7, n2)) * (0.88 + 0.2 * n4);
	float gr = smoothstep(0.35, 0.65, n1 * 0.6 + n3 * 0.4 + smoothstep(0.0, -2.5, e) * 0.5);
	d = mix(d, mix(grass_a, grass_b, n4) * (0.8 + 0.3 * n3), gr * 0.9);
	// the ragged edge band: dirt with grass creeping in
	vec3 c = mix(d, g, inside);
	float rough = mix(0.95, 0.9, inside);
	vec3 nm = vec3(nz(p * 2.6 + vec2(0.02, 0.0)) - n3, nz(p * 2.6 + vec2(0.0, 0.02)) - n3, 0.0) * 2.5;
	ALBEDO = stage_light(c, wpos);
	ROUGHNESS = rough;
	NORMAL_MAP = normalize(vec3(-nm.x, -nm.y, 1.0)) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
}
