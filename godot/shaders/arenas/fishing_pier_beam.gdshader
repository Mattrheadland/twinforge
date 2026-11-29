// Fishing Pier lighthouse beam (art pass): an additive cone that fades along
// its length and toward its silhouette edges.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.9, 0.6);
uniform float alpha = 0.35;
uniform float len_m = 34.0;
varying float along_v;
void vertex() { along_v = clamp(abs(VERTEX.x) / len_m, 0.0, 1.0); }
void fragment() {
	float along = along_v;
	float len = smoothstep(0.0, 0.08, 1.0 - along) * pow(1.0 - along, 0.5) * smoothstep(1.0, 0.85, 1.0 - along + 0.15);
	float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	ALBEDO = col * alpha * edge * pow(1.0 - along, 1.2);
}
