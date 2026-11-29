// Soft glowing floor ring for an evolved or armored toy: a bright band with a
// faint inner fill, added on top of the floor so it reads as light, gently
// pulsing. Drawn on a flat quad; energy above 1 feeds the bloom.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.79, 0.08);
uniform float strength = 0.6;     // halo amount from the evolution look (0..1)
uniform float energy = 1.6;
uniform float inner = 0.70;       // band, as a share of the quad's half-size
uniform float outer = 0.92;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float mid = (inner + outer) * 0.5;
	float half_w = (outer - inner) * 0.5;
	float band = 1.0 - smoothstep(half_w * 0.35, half_w, abs(r - mid));
	float fill = (1.0 - smoothstep(0.0, inner, r)) * 0.18;
	// a few brighter arcs chase around the ring
	float a = atan(p.y, p.x);
	float chase = 0.75 + 0.25 * sin(a * 3.0 - TIME * 2.4);
	float pulse = 0.8 + 0.2 * sin(TIME * 3.8);
	float k = (band * chase + fill) * strength * pulse;
	ALBEDO = color * energy * k;
	ALPHA = clamp(k, 0.0, 1.0);
}
