// Bedroom: soft additive pools of light from the desk lamp and the nightlight
// on floor and wall (art pass, Nov 29). UV -1..1 across each pool; COLOR is the
// light colour, COLOR.a its strength.
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam = INV_VIEW_MATRIX[3].xyz;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(normalize(cam - wpos) * 0.04, 0.0)).xyz;
}
void fragment() {
	float r = length(UV);
	float fall = 1.0 - smoothstep(0.0, 1.0, r);
	float n = texture(noise_tex, wpos.xz * 1.3 + wpos.y).r;
	ALBEDO = COLOR.rgb * fall * (0.4 + 0.6 * fall) * COLOR.a * 0.55 * (0.9 + 0.2 * n);
}
