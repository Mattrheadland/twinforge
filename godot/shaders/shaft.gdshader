// Fake light shaft for renderers without volumetric fog: additive, fades
// toward the ends and the silhouette edges, with slow drifting dust bands.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.7, 0.4, 1.0);
uniform float alpha = 0.2;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float len = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y);
	float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	float e = max(edge, 0.0) * mix(1.0, side, 0.5);
	float bands = 0.75 + 0.25 * sin(wpos.y * 3.0 + TIME * 0.6 + wpos.x * 2.0);
	// premultiplied and fully additive (alpha 0), so the strength never depends
	// on how the renderer treats alpha for additive blending
	ALBEDO = col.rgb * clamp(alpha * len * e * bands, 0.0, 1.0);
	ALPHA = 0.0;
}
