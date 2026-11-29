// MapFx path arrows: little chevrons printed on the path dots. A wave of light runs
// along each edge in the travel direction, nudging the chevrons forward as it passes.
// Per instance (INSTANCE_CUSTOM): x = distance along the edge, y = night (0 or 1).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;

uniform vec3 day_col : source_color = vec3(1.0, 0.52, 0.1);
uniform vec3 night_col : source_color = vec3(1.0, 0.78, 0.3);
uniform float speed = 1.1;
uniform float spacing = 0.42;

varying float v_wave;
varying float v_night;

void vertex() {
	vec4 cu = INSTANCE_CUSTOM;
	float w = fract(cu.x * spacing - TIME * speed);
	// bright head in front (larger w is further along), soft tail behind
	float h = smoothstep(0.0, 0.42, w) * smoothstep(0.56, 0.44, w);
	VERTEX.xz *= 1.0 + 0.25 * h;
	VERTEX.z += h * 0.04;
	VERTEX.y += h * 0.02;
	v_wave = h;
	v_night = cu.y;
}

void fragment() {
	vec3 c = mix(day_col, night_col, v_night);
	// the passing wave runs the chevron up to white-hot (and blooms at night)
	ALBEDO = mix(c, vec3(1.0, 0.92, 0.35), v_wave * 0.8) * (1.0 + v_wave * mix(0.2, 1.4, v_night));
	ALPHA = mix(0.85, 1.0, v_wave);
}
