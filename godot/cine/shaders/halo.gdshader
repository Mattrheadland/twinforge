// Soft light halo (cine previews): an additive radial glow on a camera-facing quad.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.8, 0.35);
uniform float energy = 1.0;
uniform float rays = 0.0;      // star rays across the glow
uniform bool ztest = true;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float g = pow(max(0.0, 1.0 - r), 2.2);
	float a = atan(p.y, p.x);
	float ray = pow(abs(cos(a * 2.0 + TIME * 0.3)), 40.0) * (1.0 - smoothstep(0.0, 1.0, r)) * rays;
	ray += pow(abs(cos(a * 2.0 + 0.785 - TIME * 0.2)), 60.0) * (1.0 - smoothstep(0.0, 0.7, r)) * rays * 0.6;
	ALBEDO = color * energy * (g + ray);
	ALPHA = 1.0;
}
