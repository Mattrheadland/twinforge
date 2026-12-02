// The cold rim that goes with silhouette.gdshader (cine, own work): additive edge light.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

uniform float amount = 1.0;
uniform vec3 color : source_color = vec3(0.45, 0.85, 1.0);
uniform float power = 2.6;

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power);
	ALBEDO = color * f * amount * 1.8;
}
