// Frosted glass: a blurred copy of the backdrop behind the panel, lifted and
// tinted, with a bright top edge and a soft sheen. Rounded by its own SDF.
shader_type canvas_item;
#include "res://ui/menu_bg/menu_bg.gdshaderinc"
uniform sampler2D frost : source_color, filter_linear, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.12);
uniform vec2 rect_size = vec2(200.0, 200.0);
uniform float radius = 26.0;
uniform float lift = 0.08;
uniform float edge = 0.65;

float rbox(vec2 p, vec2 b, float r) {
	vec2 d = abs(p) - b + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

void fragment() {
	vec3 c = texture(frost, menu_bg_uv(SCREEN_UV, SCREEN_PIXEL_SIZE, TIME)).rgb;
	c = mix(c, tint.rgb, tint.a) + lift;
	c += (1.0 - smoothstep(0.0, 0.55, UV.y)) * 0.09;              // sheen
	vec2 p = (UV - 0.5) * rect_size;
	float d = rbox(p, rect_size * 0.5, radius);
	float a = clamp(0.5 - d, 0.0, 1.0);
	float rim = smoothstep(-3.5, -1.0, d);
	c = mix(c, vec3(1.0), rim * edge * mix(1.0, 0.35, UV.y));     // bright top edge
	COLOR = vec4(c, a);
}
