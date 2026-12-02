// An engine plume (cine, own work): additive on an open cone, a white-hot core fading to the
// colour, shock rings, and a flicker. `power` 0 off .. 1 cruise .. 2.5 full burn.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.25, 0.6, 1.0);
uniform float power = 1.0;

void fragment() {
	float face = pow(abs(dot(NORMAL, VIEW)), 1.6);
	float along = UV.y;                           // 0 at the nozzle .. 1 at the tip
	float n = texture(noise, vec2(UV.x * 2.0, along * 1.5 - TIME * 3.1)).r;
	float flick = 0.85 + 0.15 * sin(TIME * 47.0) * sin(TIME * 31.0 + 1.0);
	float fade = pow(1.0 - along, 1.4 + 1.2 / max(power, 0.2));
	float rings = 0.75 + 0.25 * smoothstep(0.6, 1.0, sin(along * 34.0 - TIME * 30.0)) * (1.0 - along);
	vec3 hot = mix(color, vec3(1.0, 0.97, 0.9), smoothstep(0.35, 0.0, along) * face);
	ALBEDO = hot * face * fade * rings * (0.55 + n * 0.9) * flick * power * 1.6;
}
