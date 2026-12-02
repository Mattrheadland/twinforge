// The Star Bridge's lamp glows (cine, own work): one MultiMesh of camera-facing additive quads,
// each lamp's brightness in its instance custom data (r), so the whole string of lamps can
// flicker and die one by one in a single draw call.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.82, 0.45);
uniform float energy = 1.0;

varying float lit;

void vertex() {
	lit = INSTANCE_CUSTOM.r;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0, 0, 0), vec4(0, length(MODEL_MATRIX[1].xyz), 0, 0), vec4(0, 0, length(MODEL_MATRIX[2].xyz), 0), vec4(0, 0, 0, 1));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float g = pow(max(0.0, 1.0 - r), 2.4) + pow(max(0.0, 1.0 - r * 4.0), 2.0) * 1.5;
	float a = atan(p.y, p.x);
	float ray = pow(abs(cos(a * 2.0)), 50.0) * (1.0 - smoothstep(0.0, 1.0, r)) * 0.5;
	ALBEDO = color * energy * lit * (g + ray);
}
