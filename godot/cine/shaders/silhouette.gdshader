// Backlit silhouette (cine, own work): laid over a toy as its overlay, it darkens the body to a
// deep navy (multiply) at `amount`; its next pass adds a cold rim where the edges catch the
// light behind. Tween amount to 0 as the toy steps into the light.
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_back, shadows_disabled;

uniform float amount = 1.0;
uniform vec3 shade : source_color = vec3(0.07, 0.08, 0.16);

void fragment() {
	ALBEDO = mix(vec3(1.0), shade, amount);
}
