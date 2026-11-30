// Option B: a soft shaft of sun or moonlight (two crossed cards, additive).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.95, 0.8, 1.0);
uniform float strength = 0.18;
void fragment() {
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	side = side * side;
	float fade = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y);
	// UV2.x = the shaft's own x (all cards share one mesh, so NODE_POSITION_WORLD is not it)
	float shimmer = 0.75 + 0.25 * sin(TIME * 0.6 + UV.x * 9.0 + UV2.x);
	// fade cards seen edge-on so they never read as flat slabs
	float face = abs(dot(NORMAL, VIEW));
	// fade out with distance so far-away shafts never show as solid pillars
	face *= 1.0 - smoothstep(22.0, 40.0, length(VERTEX));
	ALBEDO = col.rgb * side * fade * shimmer * strength * smoothstep(0.15, 0.6, face);
}
