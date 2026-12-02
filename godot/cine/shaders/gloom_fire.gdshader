// The Gloom Forge's mouth (cine/sets/gloom.gd): a deep red fire behind the iron arch, the one
// red glow on Mount Gloom. Flames lick upward; `lit` scales it (it breathes slowly).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 hot : source_color = vec3(1.0, 0.42, 0.18);
uniform vec3 red : source_color = vec3(0.85, 0.07, 0.03);
uniform vec3 dark : source_color = vec3(0.12, 0.0, 0.0);
uniform float lit = 1.0;

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float n1 = texture(noise, vec2(uv.x * 1.6, uv.y * 1.2 + t * 0.35)).r;
	float n2 = texture(noise, vec2(uv.x * 3.4 + 0.3, uv.y * 2.6 + t * 0.8)).r;
	float h = 1.0 - uv.y;                         // 0 at the top of the arch, 1 at its floor
	float flame = smoothstep(0.15, 0.9, h + (n1 - 0.5) * 0.7 + (n2 - 0.5) * 0.35);
	float core = smoothstep(0.55, 1.0, h + (n2 - 0.5) * 0.3) * (1.0 - abs(uv.x - 0.5) * 1.4);
	vec3 c = mix(dark, red, flame);
	c = mix(c, hot, clamp(core, 0.0, 1.0) * 0.8);
	ALBEDO = c * lit * 2.2;
}
