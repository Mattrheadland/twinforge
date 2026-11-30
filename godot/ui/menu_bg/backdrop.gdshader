shader_type canvas_item;
#include "res://ui/menu_bg/menu_bg.gdshaderinc"
uniform sampler2D bg : source_color, filter_linear, repeat_disable;

void fragment() {
	vec3 c = texture(bg, menu_bg_uv(SCREEN_UV, SCREEN_PIXEL_SIZE, TIME)).rgb;
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.85;                                   // vignette
	c *= mix(0.7, 1.0, smoothstep(0.0, 0.3, SCREEN_UV.y));        // darker top for titles
	c = mix(c, c * vec3(0.92, 0.82, 1.12), 0.35);                 // toy-box purple grade
	COLOR = vec4(c, 1.0);
}
