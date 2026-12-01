// Soft vignette and colour grade over the whole picture (cine previews).
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.05, 0.02, 0.12, 1.0);
uniform float amount = 0.55;
uniform float softness = 0.6;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.x *= 1.25;
	float r = length(p) * 0.72;
	float v = smoothstep(1.0 - softness, 1.15, r) * amount;
	COLOR = vec4(tint.rgb, v);
}
