// Fishing Pier lighthouse beam (art pass): an additive cone that fades along
// its length and toward its silhouette edges. Round 5 adds the lamp's glow:
// a camera-facing quad (UV2 = its corner, zero on the cones) with a soft
// radial bloom and a faint four-point sparkle, drawn just in front of the lamp.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.9, 0.6);
uniform float alpha = 0.35;
uniform float len_m = 34.0;
uniform float halo_r = 4.2;
uniform float halo_a = 0.9;
varying float along_v;
varying vec2 halo_uv;
varying float halo_v;
void vertex() {
	along_v = clamp(abs(VERTEX.x) / len_m, 0.0, 1.0);
	halo_uv = UV2;
	halo_v = step(0.5, abs(UV2.x) + abs(UV2.y));
	if (halo_v > 0.5) {
		vec4 c = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
		c.xy += UV2 * halo_r;
		c.xyz += normalize(-c.xyz) * 2.2;
		POSITION = PROJECTION_MATRIX * c;
	}
}
void fragment() {
	if (halo_v > 0.5) {
		float r = length(halo_uv);
		float core = exp(-r * r * 22.0);
		float bloom = exp(-r * r * 4.5) * 0.45 + exp(-r * 3.2) * 0.12;
		float spark = (exp(-abs(halo_uv.x) * 40.0) + exp(-abs(halo_uv.y) * 40.0)) * exp(-r * 3.0) * 0.18;
		float fade = 1.0 - smoothstep(0.75, 1.0, r);
		ALBEDO = mix(col, vec3(1.0, 0.98, 0.92), core) * (core * 1.2 + bloom + spark) * halo_a * fade;
	} else {
		float along = along_v;
		float len = smoothstep(0.0, 0.08, 1.0 - along) * pow(1.0 - along, 0.5) * smoothstep(1.0, 0.85, 1.0 - along + 0.15);
		float edge = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
		ALBEDO = col * alpha * edge * pow(1.0 - along, 1.2);
	}
}
