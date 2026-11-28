// Web version of the shockwave ring: same expanding band, drawn as a bright
// additive ring with a soft inner haze instead of bending the screen behind it
// (reading the screen back costs a full-frame copy every frame on phones).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform float alpha = 1.0;
uniform vec3 tint : source_color = vec3(1.0, 0.7, 0.4);
void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float band = smoothstep(0.55, 0.85, r) * smoothstep(1.0, 0.85, r);
	float edge = smoothstep(0.8, 0.88, r) * smoothstep(0.96, 0.88, r);
	float haze = smoothstep(0.85, 0.2, r) * 0.12;
	ALBEDO = tint * (band * 0.55 + edge * 0.6 + haze);
	ALPHA = alpha;
}
