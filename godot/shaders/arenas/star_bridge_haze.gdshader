// Star Bridge (round 3): a soft lavender haze curtain standing just behind the
// back rail. It lifts the dark sky and bridge directly behind the fighters to
// a lighter, lower-contrast value so dark fighters (Spooky Tree) separate, and
// pushes the castle and its bridge back into atmosphere. Additive, unshaded,
// one quad. UV.x across (0..1), UV.y down (0 top, 1 bottom).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 col : source_color = vec3(0.42, 0.33, 0.6);
uniform float strength = 0.75;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float up = smoothstep(0.05, 0.78, UV.y);
	float ends = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
	float drift = texture(noise_tex, vec2(wpos.x * 0.03 + TIME * 0.004, wpos.y * 0.06)).r;
	ALBEDO = col * up * ends * strength * (0.75 + 0.5 * drift);
}
