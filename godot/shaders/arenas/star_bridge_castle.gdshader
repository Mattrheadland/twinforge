// Star Bridge castle stone (art pass): cut stone blocks, a deep blue body that
// darkens upward, a glow at the base that fades into the sky, a magenta rim.
// COLOR.rgb = part tint; COLOR.a = 1 for stone blocks, 0 for smooth roofs.
shader_type spatial;
uniform float base_y = 0.0;
uniform float top_y = 16.0;
uniform vec3 base_glow : source_color = vec3(0.45, 0.4, 1.0);
uniform vec3 rim_col : source_color = vec3(0.9, 0.4, 1.0);
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = clamp((wpos.y - base_y) / (top_y - base_y), 0.0, 1.0);
	vec3 c = COLOR.rgb * mix(1.15, 0.55, t);
	vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float row = floor(wpos.y / 0.7);
	float u = (wpos.x + wpos.z * 0.7) / 1.3 + hash(vec2(row, 1.0)) * 3.0;
	float fy = fract(wpos.y / 0.7); float fu = fract(u);
	float mortar = (1.0 - smoothstep(0.0, 0.06, fy) * smoothstep(1.0, 0.94, fy)) + (1.0 - smoothstep(0.0, 0.04, fu) * smoothstep(1.0, 0.96, fu));
	mortar = clamp(mortar, 0.0, 1.0) * COLOR.a * (1.0 - smoothstep(0.7, 0.95, abs(wn.y)));
	float blk = hash(vec2(row, floor(u)));
	c *= mix(1.0, 0.82 + 0.3 * blk, COLOR.a);
	c = mix(c, c * 0.35, mortar);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = c;
	ROUGHNESS = mix(0.75, 0.4, 1.0 - COLOR.a);
	EMISSION = base_glow * pow(1.0 - t, 3.0) * 0.55 + rim_col * fres * 0.35 * (1.0 - t * 0.5);
}
