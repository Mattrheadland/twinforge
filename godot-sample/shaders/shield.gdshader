// Battle Armor dome: hex cells, fresnel edge, a ripple when something hits it.
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;
uniform vec3 col : source_color = vec3(0.35, 0.75, 1.0);
uniform float alpha = 0.0;
uniform float ripple = 0.0;
uniform vec3 hit_dir = vec3(1.0, 0.0, 0.0);
varying vec3 lp;
void vertex() { lp = normalize(VERTEX); }
vec2 hexd(vec2 p) {
	p *= mat2(vec2(1.0, 0.0), vec2(0.5, 0.866));
	vec2 f = fract(p) - 0.5;
	return f;
}
void fragment() {
	vec2 uv = vec2(atan(lp.x, lp.z) * 4.0, lp.y * 7.0);
	vec2 q = uv * mat2(vec2(1.0, -0.577), vec2(0.0, 1.155));
	vec2 f = abs(fract(q) - 0.5);
	float edge = smoothstep(0.38, 0.48, max(f.x, f.y));
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float d = acos(clamp(dot(lp, normalize(hit_dir)), -1.0, 1.0));
	float rip = ripple * smoothstep(0.25, 0.0, abs(d - (1.0 - ripple) * 2.2)) * 3.0;
	float a = alpha * (0.15 + edge * 0.6 + fres * 1.2 + rip);
	ALBEDO = col * a * 2.5;
}
