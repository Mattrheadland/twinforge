// Star Bridge haze curtain, standing just behind the back rail.
// Round 6: it darkens instead of lifting. A deep, cool navy band sits behind
// the fighters' bodies, so their gold rim-lit flanks separate from the sky and
// bridge, and fades out above (castle stays clear) and at both ends. Alpha
// blended, unshaded, one quad. UV.x across (0..1), UV.y down (0 top, 1 bottom).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 col : source_color = vec3(0.04, 0.04, 0.16);
uniform float strength = 0.6;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float band = smoothstep(0.08, 0.5, UV.y) * smoothstep(1.0, 0.82, UV.y);
	float ends = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	float drift = texture(noise_tex, vec2(wpos.x * 0.03 + TIME * 0.004, wpos.y * 0.06)).r;
	ALBEDO = col;
	ALPHA = clamp(band * ends * strength * (0.8 + 0.4 * drift), 0.0, 1.0);
}
