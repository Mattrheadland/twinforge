// The shadow the giant hand throws over the toys: a soft dark hand shape on the floor. The
// quad lies flat; +V points toward the fingertips. spread opens the fingers.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
uniform float amount = 0.0;
uniform float spread = 0.6;
uniform float soft = 0.06;
float seg(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.75)) * vec2(2.0, -2.0);   // palm near the bottom, fingers up (+y)
	float d = length(p * vec2(1.0, 1.25)) - 0.36;
	for (int i = 0; i < 4; i++) {
		float a = (float(i) - 1.5) * 0.2 * (0.5 + spread);
		vec2 dir = vec2(sin(a), cos(a));
		float len = 0.95 - abs(float(i) - 1.4) * 0.12;
		vec2 base = vec2((float(i) - 1.5) * 0.17, 0.22);
		d = min(d, seg(p, base, base + dir * len, 0.075));
	}
	vec2 tb = vec2(0.3, -0.05);
	d = min(d, seg(p, tb, tb + vec2(0.45 + 0.2 * spread, 0.3), 0.08));
	d = min(d, seg(p, vec2(0.0, -0.2), vec2(0.0, -1.2), 0.24));   // the arm's shadow back toward the rip
	float a = smoothstep(soft, -soft, d);
	float edge = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x) * smoothstep(0.0, 0.05, UV.y) * smoothstep(1.0, 0.92, UV.y);
	ALBEDO = vec3(0.0);
	ALPHA = a * amount * edge * 0.72;
}
