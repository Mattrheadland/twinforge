// Star iris wipe (cine preview B, the party style): black outside a star that shrinks
// to nothing and pops back open. `open` 1 = clear, 0 = closed.
shader_type canvas_item;
uniform float open = 1.0;
uniform vec2 center = vec2(0.5, 0.5);
uniform float aspect = 1.7778;

float star(vec2 p, float r) {
	float a = atan(p.x, p.y);
	float k = 6.2832 / 5.0;
	float m = mod(a + k * 0.5, k) - k * 0.5;
	// distance to a soft five-point star outline
	float rr = r * mix(0.52, 1.0, pow(abs(cos(m * 2.5)), 1.2));
	return length(p) - rr;
}

void fragment() {
	vec2 p = (UV - center) * vec2(aspect, 1.0);
	float r = open * 1.6;
	float d = star(p, r);
	float a = smoothstep(-0.004, 0.004, d);
	// a gold rim on the star edge
	float rim = (1.0 - smoothstep(0.0, 0.018, abs(d))) * step(0.01, open) * step(open, 0.98);
	COLOR = mix(vec4(0.03, 0.02, 0.08, a), vec4(1.0, 0.8, 0.25, 1.0), rim);
}
